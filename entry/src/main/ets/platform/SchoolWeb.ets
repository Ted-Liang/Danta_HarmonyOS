import { webview } from '@kit.ArkWeb'
import { url } from '@kit.ArkTS'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { Student } from 'core'
import { isCampusService } from 'identity'
import { LoadNotice, Palette } from 'design'

export interface Article {
  title: string
  link: string
}

export function campusPage(address: string): boolean {
  if (!address.startsWith('https://')) {
    return false
  }
  return isCampusService(url.URL.parseURL(address))
}

@ComponentV2
export struct SchoolWeb {
  @Require @Param article: Article
  @Require @Param account: Student
  @Event browse: (link: string) => void
  @Local private failed: boolean = false
  private readonly controller = new webview.WebviewController()

  build() {
    HdsNavDestination() {
      if (this.failed) {
        LoadNotice({ text: $r('app.string.entry_page_unavailable'),
          action: $r('app.string.entry_retry'), onPress: () => this.failed = false })
      } else {
        Web({ src: 'about:blank', controller: this.controller, incognitoMode: true })
          .fileAccess(false).domStorageAccess(true).javaScriptAccess(true)
          .onControllerAttached(() => this.open())
          .onOverrideUrlLoading((request: WebResourceRequest) => {
            const target = request.getRequestUrl()
            if (target === 'about:blank' || campusPage(target)) {
              return false
            }
            if (request.isMainFrame() && request.isRequestGesture()) {
              this.browse(target)
            }
            return true
          })
          .onDownloadStart((event) => this.browse(event.url))
          .onErrorReceive((event) => {
            if (event.request.isMainFrame()) {
              this.failed = true
            }
          })
      }
    }.backgroundColor(Palette.background)
    .titleBar({ content: { title: { mainTitle: this.article.title } }, avoidLayoutSafeArea: true, enableComponentSafeArea: true })
    .onBackPressed(() => {
      if (!this.failed && this.controller.accessBackward()) {
        this.controller.backward()
        return true
      }
      return false
    })
  }

  private async open(): Promise<void> {
    try {
      await this.account.prepareWeb(this.article.link)
      this.controller.loadUrl(this.article.link)
    } catch {
      this.failed = true
    }
  }
}
