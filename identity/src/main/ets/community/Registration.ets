import { common } from '@kit.AbilityKit'
import { Palette } from 'design'

@ComponentV2
export struct Registration {
  @Param accepted: boolean = false
  @Event agree: (value: boolean) => void

  build() {
    Column({ space: 12 }) {
      Button({ type: ButtonType.Normal }) {
        Row({ space: 10 }) {
          SymbolGlyph($r('sys.symbol.book_pages_fill')).fontSize(20).fontColor([Palette.accent])
          Text($r('app.string.identity_rules')).fontColor(Palette.ink).fontSize(16).layoutWeight(1)
          SymbolGlyph($r('sys.symbol.arrow_up_right')).fontSize(16).fontColor([Palette.secondary])
        }.padding(16).width('100%')
      }
      .backgroundColor(Palette.surface)
      .borderRadius(20)
      .onClick(() => openLink(this.getUIContext(), 'https://www.fduhole.com/doc'))
      Row({ space: 6 }) {
        Checkbox().select(this.accepted).selectedColor(Palette.accent).onChange(this.agree)
        Text($r('app.string.identity_agree')).fontSize(15).fontColor(Palette.ink)
          .onClick(() => this.agree(!this.accepted))
      }
    }.alignItems(HorizontalAlign.Start)
  }
}

export function openLink(ui: UIContext, uri: string): void {
  const context = ui.getHostContext() as common.UIAbilityContext
  context.startAbility({
    action: 'ohos.want.action.viewData',
    entities: ['entity.system.browsable'],
    uri
  }).catch(() => ui.getPromptAction().showToast({ message: $r('app.string.identity_open_browser', uri) }))
}
