import { phrase } from './Strings'
import { BusinessError } from '@kit.BasicServicesKit'
import { rcp } from '@kit.RemoteCommunicationKit'
import { Network } from './Network'
import { FailureKind, ServiceFailure } from './ServiceFailure'

export interface CampusClient {
  query(action: string, request: rcp.Request, login?: string): Promise<rcp.Response>
}

export interface Student extends CampusClient {
  readonly studentId: string
  readonly name: string
  readonly graduate: boolean
  prepareWeb(address: string): Promise<void>
  logout(): Promise<void>
}

export interface AuthorizedClient {
  query<T>(action: string, path: string): Promise<T>
  commit(action: string, method: string, path: string, body?: object): Promise<void>
  submit<T>(action: string, method: string, path: string, body?: object): Promise<T>
}

export interface ForumService {
  readonly forum: AuthorizedClient
  getQuestions<T>(): Promise<T>
  submitAnswers(body: object): Promise<number[]>
  uploadImage(uri: string): Promise<string>
}

export class Connection {
  readonly network: Network
  private readonly session: rcp.Session

  constructor(network: Network, cookies?: rcp.CookieRepository) {
    this.network = network
    this.session = rcp.createSession({
      cookieRepository: cookies,
      requestConfiguration: { transfer: { timeout: { connectMs: 6000, transferMs: 16000 } } }
    })
  }

  send(action: string, request: rcp.Request): Promise<rcp.Response> {
    return this.network.send(action, request, () => this.direct(action, request))
  }

  private async direct(action: string, request: rcp.Request): Promise<rcp.Response> {
    const config: rcp.Configuration = request.configuration ?? {}
    config.proxy = this.network.server
    request.configuration = config
    const start = Date.now()
    let response: rcp.Response
    try {
      response = await this.session.fetch(request)
    } catch (error) {
      const code = (error as BusinessError).code
      const message = code === 1007900028 ? phrase($r('app.string.core_timeout')) : phrase($r('app.string.core_offline'))
      this.network.log.record(action, message, start)
      throw new ServiceFailure(FailureKind.Connection, message)
    }
    const status = response.statusCode
    this.network.log.record(action, status < 300 ? phrase($r('app.string.core_success')) : 'HTTP ' + status, start)
    return response
  }

  close(): void {
    this.session.close()
  }
}

export function jsonRequest(address: string, method: string, body?: object, bearer?: string): rcp.Request {
  const headers: rcp.RequestHeaders = { 'accept': 'application/json' }
  if (bearer) {
    headers.authorization = 'Bearer ' + bearer
  }
  if (body) {
    headers['content-type'] = 'application/json'
  }
  return new rcp.Request(address, method, headers, body ? JSON.stringify(body) : undefined)
}

interface Rejection {
  message?: string
}

// 有些写操作只返回状态码或一行确认文字。只有需要回执内容的调用才解析 JSON。
export function requireSuccess(response: rcp.Response): void {
  const status = response.statusCode
  if (status >= 200 && status < 300) {
    return
  }
  let reason: string | undefined
  if (response.toString()?.trimStart().startsWith('{')) {
    reason = (response.toJSON() as Rejection)?.message
  }
  const login = status === 401
  throw new ServiceFailure(login ? FailureKind.SignIn : FailureKind.Rejected,
    reason || (login ? phrase($r('app.string.core_sign_in')) : phrase($r('app.string.core_unavailable'))))
}

export function readJson<T>(response: rcp.Response): T {
  requireSuccess(response)
  const content = response.toString()
  if (!content) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.core_empty')))
  }
  try {
    return JSON.parse(content) as T
  } catch {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.core_invalid')))
  }
}
