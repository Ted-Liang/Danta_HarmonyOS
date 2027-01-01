import { TextOptions, HdsListItemCard, PrefixIcon, SuffixArrow, SuffixCustomBuilder, SuffixIcon, SuffixRadio,
  SuffixSwitch, SuffixText, SuffixTextAndArrow } from '@kit.UIDesignKit'
import { menuIcon } from './MenuStyle'
import { TextModifier } from '@kit.ArkUI'
import { Palette } from './DanXiTheme'

@ComponentV2
export struct SettingsRow {
  @Param @Require label: ResourceStr
  @Param icon: Resource | undefined = undefined
  @Param suffixIcon: Resource | undefined = undefined
  @Param chosen: boolean | undefined = undefined
  @Param swatch: boolean = false
  @Param description: ResourceStr = ''
  @Param valueText: ResourceStr = ''
  @Param negative: boolean = false
  @Param checked: boolean | undefined = undefined
  @Param arrow: boolean = true
  @Event onPress: () => void
  @Event change: (enabled: boolean) => void

  @Computed
  get arrowColor(): Resource {
    return Palette.contrast ? Palette.secondary : $r('sys.color.icon_fourth')
  }

  @Builder
  private color() {
    Row({ space: 8 }) {
      Ellipse().width(18).height(18).fill(Palette.accent)
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(18).fontColor([this.arrowColor])
    }
  }

  private suffix(): SuffixArrow | SuffixCustomBuilder | SuffixIcon | SuffixRadio | SuffixSwitch | SuffixText | SuffixTextAndArrow | undefined {
    if (this.chosen !== undefined) {
      return new SuffixRadio({ isCheck: this.chosen, selectColor: Palette.accent, onClick: this.onPress })
    }
    if (this.suffixIcon) {
      return new SuffixIcon({ iconValue: { symbol: menuIcon(this.suffixIcon, Palette.accent, 22) }, onClick: this.onPress })
    }
    if (this.swatch) {
      return new SuffixCustomBuilder(() => { this.color() })
    }
    if (this.checked !== undefined) {
      return new SuffixSwitch({ isCheck: this.checked, selectColor: Palette.accent, onChange: this.change })
    }
    if (this.valueText) {
      const text: TextOptions = { text: this.valueText, modifier: new TextModifier().fontColor(Palette.secondary) }
      return this.arrow ? new SuffixTextAndArrow(text, { color: this.arrowColor }) : new SuffixText(text)
    }
    return this.arrow && !this.negative ? new SuffixArrow({ color: this.arrowColor }) : undefined
  }

  build() {
    ListItem() {
      HdsListItemCard({
        prefixItem: this.icon ? new PrefixIcon({ iconValue: { symbol: menuIcon(this.icon, Palette.accent, 22) } }) : undefined,
        textItem: {
          primaryText: { text: this.label, modifier: new TextModifier().fontColor(this.negative ? Palette.negative : Palette.ink)
            .fontWeight(Palette.contrast ? FontWeight.Bold : FontWeight.Medium) },
          secondaryText: this.description ? { text: this.description } : undefined
        },
        suffixItem: this.suffix(),
        cardPrefixMargin: 4,
        cardSuffixMargin: 4,
        cardBorderRadius: 16,
        hoverBorderRadius: 16,
        cardBackgroundColor: Color.Transparent,
        onClick: this.checked !== undefined ? () => this.change(!this.checked) : this.onPress
      })
    }
  }
}

@ComponentV2
export struct SettingsGroup {
  @Param label: ResourceStr = ''
  @BuilderParam @Require content: () => void

  build() {
    Column({ space: 8 }) {
      if (this.label) {
        Text(this.label).fontSize(14).fontColor(Palette.secondary).margin({ left: 12, top: 12 })
      }
      List() {
        this.content()
      }.width('100%').padding({ top: 4, bottom: 4 }).borderRadius(20).clip(true).backgroundColor(Palette.surface)
      .scrollBar(BarState.Off).enableScrollInteraction(false)
      .divider({ strokeWidth: '1px', color: Palette.contrast ? Palette.separator : $r('sys.color.comp_divider'),
        startMargin: 12, endMargin: 12 })
    }.alignItems(HorizontalAlign.Start).width('100%')
  }
}
