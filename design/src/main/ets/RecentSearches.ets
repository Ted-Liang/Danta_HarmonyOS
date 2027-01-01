import { menuIcon, menuOptions, menuStyle } from './MenuStyle'
import { LengthMetrics } from '@kit.ArkUI'
import { Palette } from './DanXiTheme'
import { IconButton } from './PageHeader'

@ComponentV2
export struct RecentSearches {
  @Param @Require terms: string[]
  @Event search: (term: string) => void
  @Event remove: (term: string) => void
  @Event clear: () => void
  @Local private managing: boolean = false

  build() {
    Column({ space: 6 }) {
      Row() {
        Text($r('app.string.design_recent')).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink).layoutWeight(1)
        if (this.managing) {
          Button($r('app.string.design_clear'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.negative)
            .onClick(() => this.confirmClear())
          Button($r('app.string.design_done'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
            .onClick(() => this.managing = false)
        } else {
          IconButton({
            icon: $r('sys.symbol.trash'), label: $r('app.string.design_manage_history'), plain: true,
              onPress: () => this.managing = true
          })
        }
      }
      Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
        ForEach(this.terms, (word: string) => {
          SearchWord({ word, managing: this.managing, search: this.search, remove: this.remove })
        }, (word: string) => word)
      }
    }.alignItems(HorizontalAlign.Start).width('100%')
  }

  private confirmClear(): void {
    this.getUIContext().showAlertDialog({
      message: $r('app.string.design_clear_history'),
      primaryButton: { value: $r('app.string.design_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.design_clear'), fontColor: Palette.negative, action: () => this.clear() }
    })
  }
}

@ComponentV2
struct SearchWord {
  @Require @Param word: string
  @Require @Param managing: boolean
  @Event search: (term: string) => void
  @Event remove: (term: string) => void

  build() {
    Button({ type: ButtonType.Capsule }) {
      Row({ space: 6 }) {
        Text(this.word).fontSize(14).fontColor(Palette.ink).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .flexShrink(1)
        if (this.managing) {
          SymbolGlyph($r('sys.symbol.xmark')).fontColor([Palette.secondary]).fontSize(14)
        }
      }.padding({ left: 14, right: 14 })
    }
      .height(36).constraintSize({ maxWidth: '100%' }).backgroundColor(Palette.field)
      .accessibilityText(this.managing ? $r('app.string.design_remove_term', this.word) :
        $r('app.string.design_search_term', this.word))
      .onClick(() => this.managing ? this.remove(this.word) : this.search(this.word))
      .bindContextMenu(this.menu, ResponseType.LongPress, menuOptions)
  }

  @Builder
  private menu() {
    Menu() {
      MenuItem({ content: $r('app.string.design_delete'), symbolStartIcon: menuIcon($r('sys.symbol.trash'), Palette.negative) })
        .contentFontColor(Palette.negative).onClick(() => this.remove(this.word))
    }.attributeModifier(menuStyle)
  }
}
