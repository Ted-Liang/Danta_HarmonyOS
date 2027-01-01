import { url } from '@kit.ArkTS'
import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, Student, Connection, FailureKind, Network, ServiceFailure, VerificationRequired, webVpnLogin } from 'core'
import { Credentials, Identity } from '../Credentials'
import { ServiceCookies } from './ServiceCookies'
import { identityProvider, identityServer, isCampusService, SchoolAccount, serviceTicket } from './UnifiedSignIn'
import { Verify } from './Verification'

const hall = 'https://ehall.fudan.edu.cn/'
const hallSignIn = hall + 'manage/common/login/index?redirect=https%3A%2F%2Fehall.fudan.edu.cn'
const credentials = new Credentials<SchoolAccount>(Identity.School)

interface StudentInfo {
  name: string
}

interface ServicePage {
  response: rcp.Response
  browserEntry?: string
}

export class FudanSession implements Student {
  readonly graduate: boolean
  readonly studentId: string
  private readonly account: SchoolAccount
  private readonly showVerification: Verify
  private readonly authenticated = new Set<string>()
  private readonly cookies: ServiceCookies
  private readonly connection: Connection
  private readonly signingIn = new Map<string, Promise<void>>()

  private constructor(account: SchoolAccount, network: Network, verify: Verify) {
    this.showVerification = verify
    this.account = account
    this.studentId = account.studentId
    this.graduate = account.graduate
    this.cookies = new ServiceCookies(account.cookieStore)
    this.connection = new Connection(network, this.cookies.jar)
  }

  get name(): string {
    return this.account.name
  }

  static async signIn(studentId: string, password: string, graduate: boolean, network: Network,
    verify: Verify): Promise<FudanSession> {
    const account: SchoolAccount = { studentId, password, graduate, name: '' }
    const session = new FudanSession(account, network, verify)
    try {
      await session.authenticate(hallSignIn, url.URL.parseURL(hall).origin, undefined, true)
      const response = await session.query(phrase($r('app.string.identity_profile')), new rcp.Request(hall))
      account.name = studentName(response.toString() ?? '')
      await session.save()
      return session
    } catch (error) {
      await session.close()
      throw error as Error
    }
  }

  static async importAccount(account: SchoolAccount): Promise<void> {
    if (!await credentials.read()) {
      await credentials.save(account)
    }
  }

  static async restore(network: Network, verify: Verify): Promise<FudanSession | undefined> {
    const saved = await credentials.read()
    if (!saved) {
      return undefined
    }
    const session = new FudanSession(saved, network, verify)
    if (saved.cookieStore) {
      await session.cookies.restore()
    } else {
      await session.save()
    }
    return session
  }

  private async save(): Promise<void> {
    // 登录完成就把本次会话写入磁盘，随即关闭应用也能接着用。
    await this.cookies.jar.setCookies([])
    this.account.cookieStore = this.cookies.jar.identifier
    await credentials.save(this.account)
  }

  async prepareWeb(address: string): Promise<void> {
    await this.cookies.shareWithWeb(identityProvider)
    await this.cookies.shareWithWeb(address)
  }

  async logout(): Promise<void> {
    await this.close()
    await credentials.forget()
  }

  async query(action: string, request: rcp.Request, login?: string): Promise<rcp.Response> {
    const entry = login ?? request.url.href
    // WebVPN 的读请求会在会话过期时跳回登录页，先用已有会话取数据。
    const viaGateway = login === webVpnLogin && request.method === 'GET'
    if (login && !viaGateway && !this.authenticated.has(login)) {
      await this.authorize(login)
    }
    let page = await this.follow(action, request)
    if (needsSignIn(page.response)) {
      await this.authorize(entry, login ? undefined : page)
      page = await this.follow(action, request)
    }
    return serviceResponse(page.response)
  }

  private async authorize(address: string, page?: ServicePage): Promise<void> {
    const service = url.URL.parseURL(address).origin
    let current = this.signingIn.get(service)
    if (!current) {
      current = this.authenticate(address, service, page).finally(() => {
        this.signingIn.delete(service)
      })
      this.signingIn.set(service, current)
    }
    await current
    this.authenticated.add(address)
  }

  private async authenticate(entry: string, service: string, landing?: ServicePage, signingIn: boolean = false): Promise<void> {
    const page = landing ?? await this.follow(phrase($r('app.string.identity_campus_sign_in')), loginRequest(entry))
    if (page.response.request.url.origin !== identityServer) {
      serviceResponse(page.response)
      return
    }
    const ticket = await serviceTicket(this.connection, page.response, this.account)
    if (ticket) {
      const target = await this.follow(phrase($r('app.string.identity_campus_sign_in')), new rcp.Request(ticket))
      serviceResponse(target.response)
      return
    }

    // 网页从认证入口重新建立会话。带 #/ac/ 的页面只对应上面的网络请求。
    const address = page.browserEntry ?? entry
    const verify = async (): Promise<boolean> => {
      const success = await new Promise<boolean>((complete) => {
        this.showVerification({ address, service, cookies: this.cookies, complete })
      })
      if (success) {
        this.authenticated.add(entry)
      }
      return success
    }
    if (!signingIn) {
      throw new VerificationRequired(phrase($r('app.string.identity_verify_campus')), verify)
    }
    if (!await verify()) {
      throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.identity_cancelled')))
    }
  }

  private async follow(action: string, request: rcp.Request): Promise<ServicePage> {
    let current = request
    let browserEntry: string | undefined
    for (let hop = 0; hop < 12; hop++) {
      const address = current.url
      if (!isCampusService(address)) {
        throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.identity_bad_url')))
      }
      if (!browserEntry && address.origin === identityServer && !address.hash) {
        const returnTo = address.params.get('service')
        if (returnTo && url.URL.parseURL(returnTo, identityServer).origin === request.url.origin) {
          browserEntry = address.href
        }
      }
      current.configuration = { transfer: { autoRedirect: false } }
      const response = await this.connection.send(action, current)
      const location = response.headers.location
      if (response.statusCode < 300 || response.statusCode >= 400 || !location) {
        return { response, browserEntry }
      }
      current = new rcp.Request(url.URL.parseURL(location, address))
    }
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.identity_redirect')))
  }

  private async close(): Promise<void> {
    this.connection.close()
    await this.cookies.jar.deleteCookies()
  }
}

// WebVPN 的统一登录链接由网关登录页发起。
function loginRequest(entry: string): rcp.Request {
  if (entry === webVpnLogin) {
    return new rcp.Request(entry, 'GET', { 'Referer': 'https://webvpn.fudan.edu.cn/login' })
  }
  return new rcp.Request(entry)
}

// 网关已经转发的 HTTP 状态属于社区服务。比如 401 需要续期旦挞令牌。
function communityResponse(response: rcp.Response): boolean {
  const address = response.request.url
  return address.hostname === 'webvpn.fudan.edu.cn' && address.pathname.startsWith('/https/')
}

function needsSignIn(response: rcp.Response): boolean {
  const address = response.request.url
  return address.origin === identityServer || (response.statusCode === 401 && !communityResponse(response)) ||
    (address.hostname === 'webvpn.fudan.edu.cn' && address.pathname === '/login')
}

function serviceResponse(response: rcp.Response): rcp.Response {
  if (needsSignIn(response)) {
    throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.identity_sign_in_again')))
  }
  if (response.statusCode >= 400 && !communityResponse(response)) {
    throw new ServiceFailure(FailureKind.Rejected, phrase($r('app.string.identity_campus_unavailable')))
  }
  return response
}

function studentName(html: string): string {
  const match = html.match(/window\.userInfoDSL\s*=\s*(\{[\s\S]*?\})(?=\s*;?\s*(?:\n|$))/)
  if (!match) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.identity_no_profile')))
  }
  const student = JSON.parse(match[1]) as StudentInfo
  if (!student.name) {
    throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.identity_verify_campus')))
  }
  return student.name
}
