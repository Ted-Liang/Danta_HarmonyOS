import { textOf } from './Label'
import { Palette } from './DanXiTheme'

@ComponentV2
export struct ActionButton {
  @Require @Param label: ResourceStr
  @Param primary: boolean = true
  @Param active: boolean = true
  @Param pending: boolean = false
  @Event onPress: () => void

  build() {
    Button({ type: ButtonType.Capsule }) {
      if (this.pending) {
        LoadingProgress().width(24).height(24).color(this.primary ? Palette.onAccent : Palette.accent)
      } else {
        Text(this.label)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primary ? Palette.onAccent : Palette.accent)
          .textAlign(TextAlign.Center)
          .padding({ top: 10, bottom: 10 })
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 48 })
    .backgroundColor(this.primary ? Palette.accent : Palette.tint)
    .enabled(this.active && !this.pending)
    .accessibilityText(textOf(this.getUIContext(), this.label))
    .onClick(() => this.onPress())
  }
}
