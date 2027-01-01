import { HdsNavigation, HdsNavigationTitleMode } from '@kit.UIDesignKit'
import { pageTitle } from './PageHeader'
import { Palette } from './DanXiTheme'

// 系统手势区由窗口预留，这里的尺寸从可操作区域的底边算起。
export const tabHeight = 56
export const tabMargin = 8
export const tabContentEnd = tabHeight + tabMargin + 12

@ComponentV2
export struct TabPage {
  @Require @Param scrollers: Scroller[]
  @BuilderParam header: () => void
  @BuilderParam content: () => void
  @BuilderParam accessory: () => void = this.empty
  @Param accessoryHeight: number = 0

  @Builder
  private empty() {}

  build() {
    HdsNavigation() {
      this.content()
    }
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])
    .mode(NavigationMode.Stack)
    .titleMode(HdsNavigationTitleMode.MINI)
    .hideBackButton(true)
    .titleBar(pageTitle({
      stackBuilder: () => { this.header() },
      bottomBuilder: this.accessoryHeight ? {
        builder: () => { this.accessory() }, height: this.accessoryHeight
      } : undefined
    }))
    .bindToScrollable(this.scrollers)
    .backgroundColor(Palette.background)
  }
}
