import { phrase } from 'core'
import { url } from '@kit.ArkTS'
import { ActionButton, menuIcon, menuOptions, menuStyle, Palette, SettingsGroup, SettingsRow } from 'design'
import { BoardEditor } from './BoardEditor'
import { cardStyle, cardTitle } from './CardContent'
import { Card, Service, shortcut } from './CardOrder'

@ComponentV2
export struct TileTools {
  @Require @Param editor: BoardEditor
  @Require @Param card: Card
  @Event edit: () => void

  @Computed
  get index(): number {
    return this.editor.cards.findIndex((item: Card) => item.key === this.card.key)
  }

  build() {
    Row({ space: 4 }) {
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.minus_circle_fill')).fontColor([Palette.negative]).fontSize(20)
      }.backgroundColor(Color.Transparent).width(20).height(20)
        .responseRegion({ x: -10, y: -10, width: 40, height: 40 })
        .accessibilityText($r('app.string.campus_remove_card', cardTitle(this.card))).onClick(() => this.remove())
      Text(cardTitle(this.card)).fontSize(15).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
        .layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.dot_grid_2x2')).fontColor([Palette.secondary]).fontSize(18)
      }.backgroundColor(Color.Transparent).width(20).height(20)
        .responseRegion({ x: -10, y: -10, width: 40, height: 40 })
        .accessibilityText($r('app.string.campus_move_card', cardTitle(this.card))).bindMenu(this.menu, menuOptions)
    }.width('100%').constraintSize({ minHeight: 26 }).margin({ bottom: 7 })
  }

  private move(to: number): void {
    this.getUIContext().animateTo({ duration: 190, curve: Curve.EaseOut }, () => this.editor.move(this.index, to))
  }

  private remove(): void {
    this.getUIContext().animateTo({ duration: 190, curve: Curve.EaseOut }, () => this.editor.remove(this.card))
  }

  @Builder
  private menu() {
    Menu() {
      if (this.index > 0) {
        MenuItem({ content: $r('app.string.campus_move_up'), symbolStartIcon: menuIcon($r('sys.symbol.arrow_up')) })
          .onClick(() => this.move(this.index - 1))
      }
      if (this.index < this.editor.cards.length - 1) {
        MenuItem({ content: $r('app.string.campus_move_down'), symbolStartIcon: menuIcon($r('sys.symbol.arrow_down')) })
          .onClick(() => this.move(this.index + 1))
      }
      if (this.index > 0) {
        MenuItem({ content: $r('app.string.campus_move_top'), symbolStartIcon: menuIcon($r('sys.symbol.arrow_up_to_line')) })
          .onClick(() => this.move(0))
      }
      if (this.card.service === Service.Shortcut) {
        MenuItem({ content: $r('app.string.campus_edit_link'), symbolStartIcon: menuIcon($r('sys.symbol.pencil_line')) })
          .onClick(() => this.edit())
      }
      MenuItemGroup() {
        MenuItem({ content: $r('app.string.campus_remove'),
          symbolStartIcon: menuIcon($r('sys.symbol.minus_circle'), Palette.negative) })
          .contentFontColor(Palette.negative).onClick(() => this.remove())
      }
    }.attributeModifier(menuStyle)
  }
}

@ComponentV2
export struct MoreCards {
  @Require @Param editor: BoardEditor
  @Event addShortcut: () => void

  build() {
    SettingsGroup({ label: $r('app.string.campus_more_cards') }) {
      ForEach(this.editor.more, (card: Card) => {
        SettingsRow({ label: cardTitle(card), icon: cardStyle(card.service).icon,
          suffixIcon: $r('sys.symbol.plus_circle'), onPress: () => this.editor.add(card) })
          .accessibilityText($r('app.string.campus_add_card', cardTitle(card)))
      }, (card: Card) => card.key)
      SettingsRow({ label: $r('app.string.campus_add_link'), icon: $r('sys.symbol.link'), onPress: this.addShortcut })
    }
  }
}

@ComponentV2
export struct ShortcutForm {
  @Param card: Card | undefined = undefined
  @Event save: (link: Card) => void
  @Local private name: string = this.card?.name ?? ''
  @Local private link: string = this.card?.link ?? ''
  @Local private problem: string = ''

  build() {
    Column({ space: 12 }) {
      TextInput({ text: this.name,
        placeholder: $r('app.string.campus_name') }).maxLength(24).onChange((text: string) => this.name = text)
      TextInput({ text: this.link, placeholder: $r('app.string.campus_address') }).type(InputType.URL)
        .onChange((text: string) => {
          this.link = text
          this.problem = ''
        })
      if (this.problem) {
        Text(this.problem).fontSize(14).fontColor(Palette.negative)
      }
      ActionButton({ label: $r('app.string.campus_done'),
        active: !!this.name.trim() && !!this.link.trim(), onPress: () => this.submit() })
    }.padding({ left: 16, right: 16, top: 8, bottom: 20 }).width('100%')
  }

  private submit(): void {
    const text = this.link.trim()
    try {
      const address = url.URL.parseURL(text.includes('://') ? text : 'https://' + text)
      if (address.protocol === 'https:' || address.protocol === 'http:') {
        this.save(shortcut(this.name.trim(), address.href, this.card?.key))
        return
      }
    } catch {
      this.problem = phrase($r('app.string.campus_invalid_url'))
      return
    }
    this.problem = phrase($r('app.string.campus_https'))
  }
}
