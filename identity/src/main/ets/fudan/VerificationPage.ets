import { webview } from '@kit.ArkWeb'
import { url } from '@kit.ArkTS'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { Palette } from 'design'
import { Verification } from './Verification'
import { identityProvider, identityServer, isCampusService } from './UnifiedSignIn'

@ComponentV2
export struct VerificationPage {
  @Param @Require challenge: Verification
  @Event finish: () => void
  @Local private problem: ResourceStr = ''
  @Local private pageScale: number = 1
  private readonly controller: webview.WebviewController = new webview.WebviewController()
  private completed: boolean = false
  private readonly dataCenter: boolean = this.challenge.service === 'https://my.fudan.edu.cn'

  build() {
    HdsNavDestination() {
      if (this.problem) {
        Text(this.problem).fontColor(Palette.secondary).fontSize(16).padding(20)
      } else {
        Stack({ alignContent: Alignment.TopStart }) {
          Web({ src: 'about:blank', controller: this.controller, incognitoMode: true })
            .javaScriptAccess(true)
            .domStorageAccess(true)
            .fileAccess(false)
            .metaViewport(true)
            .forceEnableZoom(this.dataCenter)
            .width(100 / this.pageScale + '%').height(100 / this.pageScale + '%')
            .scale({ x: this.pageScale, y: this.pageScale, centerX: 0, centerY: 0 })
            .onControllerAttached(() => this.open())
            .onOverrideUrlLoading((request) => !allowed(request.getRequestUrl()))
            .onPageEnd((event) => this.checkDestination(event.url))
            .onErrorReceive((event) => {
              if (event.request.isMainFrame()) {
                this.problem = $r('app.string.identity_auth_unavailable')
              }
            })
        }.width('100%').height('100%').onSizeChange((_, area) => {
          // 学校桌面认证表单宽 724，窄窗连同两侧的验证方式一并显示。
          this.pageScale = this.dataCenter ? Math.min(1, Number(area.width) / 744) : 1
        })
      }
    }
    .titleBar({
      content: { title: { mainTitle: this.challenge.service === 'https://webvpn.fudan.edu.cn' ?
        $r('app.string.identity_vpn') : $r('app.string.identity_auth') } },
      avoidLayoutSafeArea: true, enableComponentSafeArea: true
    })
    .backgroundColor(Palette.background)
    .onWillDisappear(() => {
      if (!this.completed) {
        this.challenge.complete(false)
      }
    })
  }

  private async open(): Promise<void> {
    try {
      await this.challenge.cookies.shareWithWeb(this.challenge.service)
      await this.challenge.cookies.shareWithWeb(identityProvider)
      // 数据中心的移动认证页缺少二次验证选项，使用同一站点的桌面布局。
      if (this.dataCenter) {
        const agent = webview.WebviewController.getDefaultUserAgent()
        this.controller.setCustomUserAgent(agent.replace(/\([^)]*\)/, '(HarmonyOS; Desktop)').replace('Mobile', ''))
      }
      this.controller.loadUrl(this.challenge.address)
    } catch {
      this.problem = $r('app.string.identity_auth_unavailable')
    }
  }

  private async checkDestination(address: string): Promise<void> {
    if (address === 'about:blank' || this.completed) {
      return
    }
    const destination = url.URL.parseURL(address)
    if (destination.origin !== this.challenge.service ||
      (destination.hostname === 'webvpn.fudan.edu.cn' && destination.pathname === '/login')) {
      return
    }
    this.completed = true
    try {
      await this.challenge.cookies.takeFromWeb(address, identityServer)
      this.challenge.complete(true)
      this.finish()
    } catch {
      this.completed = false
      this.problem = $r('app.string.identity_auth_save')
    }
  }
}

function allowed(address: string): boolean {
  if (address === 'about:blank') {
    return true
  }
  return isCampusService(url.URL.parseURL(address))
}
