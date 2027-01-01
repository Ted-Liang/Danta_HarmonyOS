import { phrase } from './Strings'
import { connection } from '@kit.NetworkKit'
import { rcp } from '@kit.RemoteCommunicationKit'
import { AccountStore, Preference } from './AccountStore'
import type { CampusClient } from './AuthorizedClient'
import { RequestLog } from './RequestLog'
import { FailureKind, ServiceFailure } from './ServiceFailure'

export enum ProxyMethod {
  Direct = '直连',
  Http = 'HTTP',
  Socks = 'SOCKS5'
}

export interface ProxyAddress {
  method: ProxyMethod
  host: string
  port: number
}

export const direct: ProxyAddress = { method: ProxyMethod.Direct, host: '', port: 0 }

export function proxyAddress(method: ProxyMethod, host: string, port: string): ProxyAddress | undefined {
  if (method === ProxyMethod.Direct) {
    return direct
  }
  const address = host.trim()
  if (!/^(?:[a-zA-Z0-9.-]+|\[[a-fA-F0-9:]+\])$/.test(address) || !/^\d+$/.test(port) ||
    Number(port) < 1 || Number(port) > 65535) {
    return undefined
  }
  return { method, host: address, port: Number(port) }
}

// WebVPN 分配给各服务的固定路径，和客户端实际使用的服务域名一一对应。
const gateway = 'https://webvpn.fudan.edu.cn/'
export const webVpnLogin = gateway + 'login?cas_login=true'
const path: Record<string, string> = {
  '10.64.130.6': 'http/77726476706e69737468656265737421a1a70fca737e39032e46df',
  'forum.fduhole.com': 'https/77726476706e69737468656265737421f6f853892a7e6e546b0086a09d1b203a46',
  'danke.fduhole.com': 'https/77726476706e69737468656265737421f4f64f97227e6e546b0086a09d1b203a73',
  'auth.fduhole.com': 'https/77726476706e69737468656265737421f1e2559469366c45760785a9d6562c38',
  'image.fduhole.com': 'https/77726476706e69737468656265737421f9fa409b227e6e546b0086a09d1b203ab8'
}

export class Network {
  readonly log = new RequestLog()
  readonly proxy: Preference<ProxyAddress>
  readonly automatic: Preference<boolean>
  private readonly campus: () => CampusClient | undefined
  private netId?: number
  private reachable?: Promise<boolean>

  constructor(options: AccountStore, campus: () => CampusClient | undefined) {
    this.proxy = new Preference<ProxyAddress>(options, 'proxy', direct)
    this.automatic = new Preference<boolean>(options, 'webvpn', true)
    this.campus = campus
  }

  get server(): rcp.ProxyConfiguration {
    const address = this.proxy.value
    if (address.method === ProxyMethod.Direct) {
      return 'no-proxy'
    }
    const scheme = address.method === ProxyMethod.Socks ? 'socks5h://' : 'http://'
    return { url: scheme + address.host + ':' + address.port }
  }

  async setProxy(value: ProxyAddress): Promise<void> {
    await this.proxy.set(value)
    this.resetRoutes()
  }

  async useWebVPN(value: boolean): Promise<void> {
    await this.automatic.set(value)
    this.resetRoutes()
  }

  resetRoutes(): void {
    this.reachable = undefined
  }

  // 校外启动时，茶楼、评教和教室同时取数。同一网络只判断一次直连能力。
  async send(action: string, request: rcp.Request, direct: () => Promise<rcp.Response>): Promise<rcp.Response> {
    const url = request.url
    const entry = path[url.hostname]
    if (!entry || !this.automatic.value) {
      return direct()
    }
    const netId = connection.getDefaultNetSync().netId
    if (!this.reachable || netId !== this.netId) {
      this.netId = netId
      this.reachable = this.checkDirect()
    }
    const route = this.reachable
    if (await route) {
      try {
        return await direct()
      } catch (error) {
        if (!(error instanceof ServiceFailure) || error.kind !== FailureKind.Connection) {
          throw error as Error
        }
        if (this.reachable === route) {
          this.reachable = Promise.resolve(false)
        }
        // 已发给服务器的写操作可能已经成功，换路时只重发查询。
        if (request.method !== 'GET') {
          throw error
        }
      }
    }
    const campus = this.campus()
    if (!campus) {
      throw new ServiceFailure(FailureKind.CampusNetwork, phrase($r('app.string.core_campus')))
    }
    const address = gateway + entry + url.pathname + url.search
    const routed = new rcp.Request(address, request.method, request.headers, request.content)
    return campus.query(action, routed, webVpnLogin)
  }

  protected async checkDirect(): Promise<boolean> {
    const probe = rcp.createSession({
      requestConfiguration: { proxy: this.server, transfer: {
        timeout: { connectMs: 1000, transferMs: 1500 }, autoRedirect: false
      } }
    })
    try {
      await probe.get('https://forum.fduhole.com/')
      return true
    } catch {
      return false
    } finally {
      probe.close()
    }
  }
}
