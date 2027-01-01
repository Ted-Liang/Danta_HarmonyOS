import { util } from '@kit.ArkTS'
import { Palette, SettingsGroup, SettingsRow } from 'design'

@ComponentV2
export struct LicensesPage {
  @Local private library: boolean = false
  @Local private paragraphs: string[] = []

  aboutToAppear(): void {
    this.read(false)
  }

  private read(library: boolean): void {
    this.library = library
    const file = library ? 'Apache-2.0.txt' : 'GPL-3.0.txt'
    const bytes = this.getUIContext().getHostContext()?.resourceManager.getRawFileContentSync(file)
    this.paragraphs = util.TextDecoder.create().decodeToString(bytes).trim()
      .split(/\r?\n\s*\r?\n/).map((part: string) => part.replace(/\s+/g, ' ').trim())
  }

  build() {
    List({ space: 12 }) {
      ListItem() {
        SettingsGroup() {
          SettingsRow({ label: 'DanXi', description: 'GNU GPL v3', chosen: !this.library, onPress: () => this.read(false) })
          SettingsRow({ label: 'MathKeyboard', description: 'Apache 2.0', chosen: this.library,
            onPress: () => this.read(true) })
        }
      }
      if (this.library) {
        ListItem() {
          Text('@hxa-atpc/tianshaokai_mathkeyboard 1.0.0').fontSize(14).fontColor(Palette.secondary)
            .copyOption(CopyOptions.LocalDevice)
        }
      }
      ForEach(this.paragraphs, (paragraph: string) => {
        ListItem() {
          Text(paragraph).fontSize(14).fontColor(Palette.ink).lineHeight(21).copyOption(CopyOptions.LocalDevice)
        }
      })
    }.width('100%').height('100%').padding({ left: 16, right: 16 }).contentEndOffset(32)
  }
}
