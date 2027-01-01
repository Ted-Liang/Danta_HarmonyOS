import { url, util } from '@kit.ArkTS'
import { cryptoFramework } from '@kit.CryptoArchitectureKit'
import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, Connection, FailureKind, jsonRequest, readJson, ServiceFailure } from 'core'

export const identityServer = 'https://id.fudan.edu.cn'
export const identityProvider = identityServer + '/idp/'

export interface SchoolAccount {
  studentId: string
  password: string
  graduate: boolean
  name: string
  cookieStore?: string
}

export function isCampusService(address: url.URL): boolean {
  return address.protocol === 'https:' && (address.hostname === 'fudan.edu.cn' || address.hostname.endsWith('.fudan.edu.cn'))
}

interface LoginContext {
  lck: string
  entityId: string
}

interface Method {
  moduleCode: string
  authChainCode: string
}

interface Methods {
  second: boolean
  data: Method[]
}

interface PublicKey {
  data: string
}

interface PasswordParameters {
  loginName: string
  password: string
  verifyCode: string
}

interface PasswordSignIn extends LoginContext {
  authModuleCode: string
  authChainCode: string
  requestType: string
  authPara: PasswordParameters
}

interface LoginResponse {
  message?: string
  loginToken?: string
}

// 身份中心有两种成功响应。已登录时直接给出回跳表单，新会话先用 loginToken 换取表单。
export async function serviceTicket(connection: Connection, landing: rcp.Response,
  account: SchoolAccount): Promise<string | undefined> {
  const existing = ticketUrl(landing.toString() ?? '')
  if (existing) {
    return existing
  }

  const address = landing.request.url
  const query = url.URL.parseURL(address.hash.slice(1), identityServer).params
  const lck = query.get('lck')
  const entityId = query.get('entityId')
  if (!lck || !entityId) {
    return undefined
  }
  const context: LoginContext = { lck, entityId }
  const methods = readJson<Methods>(await connection.send(phrase($r('app.string.identity_methods')),
    jsonRequest(identityProvider + 'authn/queryAuthMethods', 'POST', context)))
  if (methods.second) {
    return undefined
  }
  const passwordMethod = methods.data?.find((method: Method) => method.moduleCode === 'userAndPwd')
  if (!passwordMethod) {
    return undefined
  }

  const key = readJson<PublicKey>(await connection.send(phrase($r('app.string.identity_public_key')),
    jsonRequest(identityProvider + 'authn/getJsPublicKey', 'POST')))
  const credentials: PasswordSignIn = {
    lck,
    entityId,
    authChainCode: passwordMethod.authChainCode,
    authModuleCode: 'userAndPwd',
    requestType: 'chain_type',
    authPara: {
      loginName: account.studentId,
      password: await encodePassword(account.password, key.data),
      verifyCode: ''
    }
  }
  const result = readJson<LoginResponse>(await connection.send(phrase($r('app.string.identity_auth')),
    jsonRequest(identityProvider + 'authn/authExecute', 'POST', credentials)))
  if (result.message?.includes('用户名或密码错误')) {
    throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.identity_invalid')))
  }
  if (!result.loginToken) {
    return undefined
  }
  const form = new rcp.Form({ loginToken: result.loginToken })
  const exchange = new rcp.Request(identityProvider + 'authCenter/authnEngine', 'POST',
    { 'content-type': 'application/x-www-form-urlencoded' }, form)
  const response = await connection.send(phrase($r('app.string.identity_ticket')), exchange)
  return ticketUrl(response.toString() ?? '')
}

export async function encodePassword(password: string, keyData: string): Promise<string> {
  const base64 = new util.Base64Helper()
  const key = await cryptoFramework.createAsyKeyGenerator('RSA3072').convertKey({ data: base64.decodeSync(keyData) }, null)
  const cipher = cryptoFramework.createCipher('RSA3072|PKCS1')
  await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key.pubKey, null)
  const result = await cipher.doFinal({ data: new util.TextEncoder().encodeInto(password) })
  return base64.encodeToStringSync(result.data)
}

export function ticketUrl(html: string): string | undefined {
  const form = html.match(/<form\b[^>]*\bid\s*=\s*["']logon["'][^>]*>/i)?.[0]
  const input = html.match(/<input\b[^>]*\bid\s*=\s*["']ticket["'][^>]*>/i)?.[0]
  const action = form?.match(/\baction\s*=\s*["']([^"']+)["']/i)?.[1]
  const ticket = input?.match(/\bvalue\s*=\s*["']([^"']+)["']/i)?.[1]
  if (!action || !ticket) {
    return undefined
  }
  const destination = url.URL.parseURL(action.replace(/&amp;/g, '&'))
  if (!isCampusService(destination)) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.identity_callback')))
  }
  destination.params.set('ticket', ticket)
  return destination.href
}
