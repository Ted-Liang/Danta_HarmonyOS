import { fileIo } from '@kit.CoreFileKit'
import { rcp } from '@kit.RemoteCommunicationKit'
import {
  phrase, AuthorizedClient, Connection, FailureKind, ForumService,
  jsonRequest, readJson, requireSuccess, Network, ServiceFailure
} from 'core'
import { Credentials, Identity } from '../Credentials'

const auth = 'https://auth.fduhole.com/api'

export interface Tokens {
  access: string
  refresh: string
}

interface CommunityAccount {
  email: string
  tokens: Tokens
}

interface UploadedImage {
  image: ImageUrl
}

interface ImageUrl {
  display_url: string
}

interface QuestionResult extends Partial<Tokens> {
  correct: boolean
  wrong_question_ids?: number[]
}

interface EmailStatus {
  registered?: boolean
  message?: string
}

// 已注册的邮箱也会返回 HTTP 400，注册状态由这个接口的 registered 字段表达。
export function isRegistered(response: rcp.Response): boolean {
  if (response.statusCode !== 400) {
    requireSuccess(response)
  }
  const status = response.toJSON() as EmailStatus | null
  if (typeof status?.registered !== 'boolean') {
    throw new ServiceFailure(FailureKind.Response, status?.message || phrase($r('app.string.identity_check_email_failed')))
  }
  return status.registered
}

export function campusEmail(id: string): string {
  return id ? id + (Number(id.slice(0, 2)) >= 21 ? '@m.fudan.edu.cn' : '@fudan.edu.cn') : ''
}

const credentials = new Credentials<CommunityAccount>(Identity.Community)

export class CommunitySession implements ForumService {
  readonly email: string
  readonly forum: AuthorizedClient
  readonly reviews: AuthorizedClient
  private readonly connection: Connection
  private tokens: Tokens
  private renewal?: Promise<void>
  private closed: boolean = false

  constructor(account: CommunityAccount, network: Network) {
    this.email = account.email
    this.tokens = account.tokens
    this.connection = new Connection(network)
    this.forum = new CommunityService(this, 'https://forum.fduhole.com/api')
    this.reviews = new CommunityService(this, 'https://danke.fduhole.com/api')
  }

  static async importAccount(tokens: Tokens): Promise<void> {
    if (!await credentials.read()) {
      await credentials.save({ email: '', tokens })
    }
  }

  get owner(): string {
    return this.email.toLowerCase() || 'previous'
  }

  static async restore(network: Network): Promise<CommunitySession | undefined> {
    const saved = await credentials.read()
    return saved ? new CommunitySession(saved, network) : undefined
  }

  close(): void {
    this.closed = true
    this.connection.close()
  }

  async logout(): Promise<void> {
    this.close()
    await credentials.forget()
  }

  getQuestions<T>(): Promise<T> {
    return this.request<T>(phrase($r('app.string.identity_quiz')), auth + '/register/questions', 'GET', readJson)
  }

  async submitAnswers(body: object): Promise<number[]> {
    const result = await this.request<QuestionResult>(phrase($r('app.string.identity_answers')), auth + '/register/questions/_answer', 'POST', readJson, body)
    if (result.correct) {
      // 发言资格在新令牌里，下一次发帖和回复都要使用它。
      await this.acceptTokens(readTokens(result))
      return []
    }
    if (!result.wrong_question_ids?.length) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.identity_quiz_results')))
    }
    return result.wrong_question_ids
  }

  async uploadImage(uri: string): Promise<string> {
    const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY)
    try {
      const info = await fileIo.stat(file.fd)
      const data = new ArrayBuffer(info.size)
      await fileIo.read(file.fd, data)
      const form = new rcp.MultipartForm({ source: {
        contentOrPath: { content: data }, remoteFileName: file.name
      } })
      const request = new rcp.Request('https://image.fduhole.com/json', 'POST',
        { 'authorization': 'Bearer ' + this.tokens.access }, form)
      const result = readJson<UploadedImage>(await this.connection.send(phrase($r('app.string.identity_upload')), request))
      return result.image.display_url
    } finally {
      await fileIo.close(file)
    }
  }

  async request<T>(action: string, address: string, method: string,
    decode: (response: rcp.Response) => T, body?: object): Promise<T> {
    const tokens = this.tokens
    const response = await this.connection.send(action, jsonRequest(address, method, body, tokens.access))
    if (response.statusCode !== 401) {
      return decode(response)
    }

    // 茶楼和评教共用一对令牌。晚到的旧请求直接沿用已经更新的身份。
    if (tokens === this.tokens) {
      this.renewal = this.renewal ?? this.refresh().finally(() => this.renewal = undefined)
      await this.renewal
    }
    if (method !== 'GET') {
      throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.identity_renewed')))
    }
    return decode(await this.connection.send(action, jsonRequest(address, 'GET', undefined, this.tokens.access)))
  }

  private async refresh(): Promise<void> {
    const response = await this.connection.send(phrase($r('app.string.identity_refresh')),
      jsonRequest(auth + '/refresh', 'POST', undefined, this.tokens.refresh))
    await this.acceptTokens(readTokens(readJson<Tokens>(response)))
  }

  private async acceptTokens(tokens: Tokens): Promise<void> {
    if (!this.closed) {
      await credentials.save({ email: this.email, tokens })
      this.tokens = tokens
    }
  }
}

class CommunityService implements AuthorizedClient {
  private readonly session: CommunitySession
  private readonly base: string

  constructor(session: CommunitySession, base: string) {
    this.session = session
    this.base = base
  }

  query<T>(action: string, path: string): Promise<T> {
    return this.session.request<T>(action, this.base + path, 'GET', readJson)
  }

  submit<T>(action: string, method: string, path: string, body?: object): Promise<T> {
    return this.session.request<T>(action, this.base + path, method, readJson, body)
  }

  commit(action: string, method: string, path: string, body?: object): Promise<void> {
    return this.session.request<void>(action, this.base + path, method, requireSuccess, body)
  }
}

export class CommunitySignIn {
  private readonly connection: Connection

  constructor(network: Network) {
    this.connection = new Connection(network)
  }

  async registered(email: string): Promise<boolean> {
    const url = auth + '/verify/email?check=true&email=' + encodeURIComponent(email)
    const response = await this.connection.send(phrase($r('app.string.identity_email_check')), jsonRequest(url, 'GET'))
    return isRegistered(response)
  }

  async sendCode(email: string): Promise<void> {
    const url = auth + '/verify/email?email=' + encodeURIComponent(email)
    const response = await this.connection.send(phrase($r('app.string.identity_send_code')), jsonRequest(url, 'GET'))
    requireSuccess(response)
  }

  async signIn(email: string, password: string, code?: string): Promise<CommunitySession> {
    const request = code === undefined ?
      jsonRequest(auth + '/login', 'POST', { email, password } as LoginBody) :
      jsonRequest(auth + '/register', 'POST', { email, password, verification: Number(code) } as RegisterBody)
    const response = await this.connection.send(code === undefined ?
      phrase($r('app.string.identity_account_sign_in')) : phrase($r('app.string.identity_create')), request)
    const account: CommunityAccount = { email, tokens: readTokens(readJson<Tokens>(response)) }
    await credentials.save(account)
    return new CommunitySession(account, this.connection.network)
  }

  close(): void {
    this.connection.close()
  }
}

interface LoginBody {
  email: string
  password: string
}

interface RegisterBody extends LoginBody {
  verification: number
}

function readTokens(tokens: Partial<Tokens>): Tokens {
  if (!tokens?.access || !tokens.refresh) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.identity_token_missing')))
  }
  return { access: tokens.access, refresh: tokens.refresh }
}
