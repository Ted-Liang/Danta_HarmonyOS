import { url, util } from '@kit.ArkTS'
import { webview } from '@kit.ArkWeb'
import { rcp } from '@kit.RemoteCommunicationKit'

// RCP 的仓库名只接受英文字母和下划线。标识和账号一起保存，退出时清空对应仓库。
function repositoryName(): string {
  return 'fudan_' + util.generateRandomUUID().replace(/-/g, '_')
    .replace(/[0-9]/g, (digit: string) => String.fromCharCode(65 + Number(digit)))
}

export function matchesHost(domain: string, host: string): boolean {
  return domain.startsWith('.') ? host === domain.slice(1) || host.endsWith(domain) : domain === host
}

export class ServiceCookies {
  readonly jar: rcp.CookieRepository

  constructor(name: string = repositoryName()) {
    this.jar = rcp.CookieRepository.create(name)
  }

  // 网关会以 HTTP 400 拒收含控制字符的 Cookie。只清理从磁盘读回的无效值。
  async restore(): Promise<void> {
    const cookies = await this.jar.getAllCookies()
    const invalid = cookies.filter((cookie: rcp.ResponseCookie) => /[^\x20-\x7e]/.test(cookie.value ?? ''))
    if (invalid.length) {
      await this.jar.deleteCookies(invalid)
    }
  }

  async shareWithWeb(address: string): Promise<void> {
    const cookies = await this.jar.getCookiesByUrl(url.URL.parseURL(address))
    for (const cookie of cookies) {
      const value = cookie.name + '=' + (cookie.value ?? '') + '; Path=' + (cookie.path ?? '/') + '; Secure' +
        (cookie.domain?.startsWith('.') ? '; Domain=' + cookie.domain : '') + (cookie.httpOnly ? '; HttpOnly' : '')
      await webview.WebCookieManager.configCookie(address, value, true, true)
    }
  }

  async takeFromWeb(service: string, identity: string): Promise<void> {
    const hosts = [url.URL.parseURL(service).hostname, url.URL.parseURL(identity).hostname]
    const cookies: rcp.ResponseCookie[] = []
    // 保留原域名和路径，同名的登录票据可能分别属于认证中心与业务系统。
    for (const item of await webview.WebCookieManager.fetchAllCookies(true)) {
      if (hosts.some((host: string) => matchesHost(item.domain, host))) {
        cookies.push({
          name: item.name, value: item.value, domain: item.domain, path: item.path,
          expires: item.isSessionCookie ? undefined : item.expiresDate,
          isSecure: true, httpOnly: item.isHttpOnly ? true : undefined
        })
      }
    }
    if (cookies.length) {
      await this.jar.setCookies(cookies)
    }
  }
}
