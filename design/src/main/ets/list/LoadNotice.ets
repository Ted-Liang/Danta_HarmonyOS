import { Palette } from '../DanXiTheme'

class RefreshStyle implements AttributeModifier<RefreshAttribute> {
  applyNormalAttribute(view: RefreshAttribute): void {
    view.clip(false).refreshOffset(104)
  }
}

export const refreshStyle = new RefreshStyle()

@ComponentV2
export struct LoadNotice {
  @Param text: ResourceStr = ''
  @Param action: ResourceStr = ''
  @Param loading: boolean = false
  @Event onPress: () => void

  build() {
    Column({ space: 12 }) {
      if (this.loading) {
        LoadingProgress().color(Palette.accent).width(32).height(32)
      }
      if (this.text) {
        Text(this.text).fontSize(15).fontColor(Palette.secondary).textAlign(TextAlign.Center)
      }
      if (this.action && !this.loading) {
        Button(this.action, { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor(Palette.accent)
          .onClick(() => this.onPress())
      }
    }.width('100%').padding({ top: 30, bottom: 32, left: 20, right: 20 })
  }
}
