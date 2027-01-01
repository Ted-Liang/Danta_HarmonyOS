import { LengthMetrics } from '@kit.ArkUI'
import { ActionButton, Palette } from 'design'

@ComponentV2
export struct SignInPage {
  @Require @Param mark: Resource
  @Param showAccounts: boolean = true
  @Param hasStudent: boolean = false
  @Param hasCommunity: boolean = false
  @Event openSchool: (graduate: boolean) => void
  @Event openCommunity: () => void
  @Event diagnose: () => void
  @Event proceed: () => void
  @Local private panelWidth: number = 390
  @Local private panelHeight: number = 0

  build() {
    Scroll() {
      Column() {
        Column({ space: 20 }) {
          this.brand()
          if (this.showAccounts) {
            this.account(true)
            this.account(false)
          }
        }.margin({ bottom: 28 })
        if (this.showAccounts) {
          Column({ space: 8 }) {
            Button($r('app.string.identity_diagnostics'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .fontSize(14)
              .fontColor(Palette.accent)
              .onClick(() => this.diagnose())
            ActionButton({
              label: $r('app.string.identity_continue'),
              active: this.hasStudent || this.hasCommunity,
              onPress: this.proceed
            })
          }
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .constraintSize({ minHeight: this.panelHeight, maxWidth: 520 })
      .padding({ top: 22, bottom: 28, left: this.panelWidth < 360 ? 14 : 20, right: this.panelWidth < 360 ? 14 : 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Palette.background)
    .scrollBar(BarState.Off)
    .onSizeChange((_, size) => {
      this.panelWidth = Number(size.width)
      this.panelHeight = Number(size.height)
    })
  }

  @Builder
  private brand() {
    Row({ space: 16 }) {
      Image(this.mark).width(68).height(68).borderRadius(21).accessibilityLevel('no')
      Text($r('app.string.identity_brand')).fontSize(28).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 22, bottom: 22 })
    .borderRadius(30)
    .linearGradient({ angle: 114, colors: [[Palette.tint, 0], [Palette.surface, 0.65], [Palette.field, 1]] })
    .border({ width: 0.5, color: Palette.separator })
  }

  @Builder
  private account(school: boolean) {
    Column() {
      Row({ space: 8 }) {
        SymbolGlyph(school ? $r('sys.symbol.building') : $r('sys.symbol.message_fill'))
          .fontSize(21).fontColor([Palette.accent])
        Text(school ? $r('app.string.identity_uis') : $r('app.string.identity_account'))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.ink)
      }
      if (school ? this.hasStudent : this.hasCommunity) {
        Row({ space: 4 }) {
          SymbolGlyph($r('sys.symbol.checkmark')).fontSize(16).fontColor([Palette.positive])
          Text($r('app.string.identity_signed')).fontSize(14).fontColor(Palette.positive)
        }.margin({ top: 12 })
      } else {
        Text(school ? $r('app.string.identity_services') : $r('app.string.identity_community'))
          .fontSize(14).fontColor(Palette.secondary).margin({ top: 12, bottom: 14 })
        if (school) {
          Flex({
            direction: this.panelWidth - 72 < this.getUIContext().px2vp(this.getUIContext().fp2px(214)) ?
              FlexDirection.Column : FlexDirection.Row,
            space: { main: LengthMetrics.vp(8) }
          }) {
            ActionButton({ label: $r('app.string.identity_undergraduate'),
              onPress: () => this.openSchool(false) }).flexShrink(1)
            ActionButton({ label: $r('app.string.identity_graduate'), primary: false,
              onPress: () => this.openSchool(true) }).flexShrink(1)
          }
        } else {
          ActionButton({ label: $r('app.string.identity_with_account'), primary: false, onPress: this.openCommunity })
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(this.panelWidth < 360 ? 15 : 20)
    .backgroundColor(Palette.surface)
    .borderRadius(22)
  }
}
