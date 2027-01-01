import { Palette, Pigment, pigments, SettingsGroup, SettingsRow } from 'design'
import { ThemeMode, themes, WindowAppearance } from '../platform/WindowAppearance'

@ComponentV2
export struct Appearance {
  @Param @Require appearance: WindowAppearance
  @Param colors: boolean = false

  build() {
    if (this.colors) {
      GridRow({ columns: 3, gutter: { y: 12 } }) {
        ForEach(pigments, (color: Pigment, index: number) => {
          GridCol() {
            Button({ type: ButtonType.Normal }) {
              Column({ space: 8 }) {
                Stack() {
                  Ellipse().width(44).height(44).fill(color.accent)
                  if (Palette.pigment === index) {
                    SymbolGlyph($r('sys.symbol.checkmark')).fontSize(22).fontColor([Palette.onAccent])
                  }
                }
                Text(color.name).fontSize(15).fontColor(Palette.ink)
              }.width('100%').padding({ top: 8, bottom: 8 })
            }.borderRadius(20).backgroundColor(Color.Transparent)
            .accessibilityText(color.name).accessibilitySelected(Palette.pigment === index)
            .onClick(() => this.save(this.appearance.setColor(index)))
          }
        })
      }.padding(16).borderRadius(20).backgroundColor(Palette.surface).width('100%')
    } else {
      SettingsGroup() {
        ForEach(themes, (theme: ThemeMode) => {
          SettingsRow({ label: theme.name, chosen: this.appearance.mode === theme.mode,
            onPress: () => this.save(this.appearance.setMode(theme.mode)) })
        })
      }
    }
  }

  private save(change: Promise<void>): void {
    change.catch(() => this.getUIContext().getPromptAction().showToast({ message: $r('app.string.entry_cant_save') }))
  }
}
