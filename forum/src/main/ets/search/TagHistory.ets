import { SearchHistory } from 'core'
import { Palette } from 'design'
import { Topics } from '../feed/TopicChip'

@ComponentV2
export struct TagHistory {
  @Param @Require history: SearchHistory
  @Event all: () => void
  @Event choose: (name: string) => void
  @Local private managing: boolean = false

  build() {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        if (this.history.terms.length) {
          Text($r('app.string.forum_tag_history')).fontWeight(FontWeight.Medium)
            .fontSize(16).fontColor(Palette.ink).layoutWeight(1)
        }
        if (this.managing) {
          Button($r('app.string.forum_clear'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.negative).fontSize(14).onClick(() => this.confirmClear())
          Button($r('app.string.forum_done'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.accent).fontSize(14).padding(0).onClick(() => this.managing = false)
        } else {
          if (this.history.terms.length) {
            Button($r('app.string.forum_edit_history'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .fontColor(Palette.accent).fontSize(14).onClick(() => {
                this.getUIContext().getFocusController().clearFocus()
                this.managing = true
              })
          }
          Button($r('app.string.forum_all_tags'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.accent).fontSize(14).padding(0).onClick(() => this.all())
        }
      }.width('100%')
      if (this.history.terms.length) {
        Topics({ names: this.history.terms, selection: this.managing ? this.history.terms : [],
          choose: (name: string) => this.select(name) })
      }
    }.alignItems(HorizontalAlign.Start).width('100%')
  }

  private select(name: string): void {
    if (this.managing) {
      this.history.forget(name)
      this.managing = this.history.terms.length > 0
    } else {
      this.choose(name)
    }
  }

  private confirmClear(): void {
    this.getUIContext().showAlertDialog({
      message: $r('app.string.forum_clear_tags'),
      primaryButton: { value: $r('app.string.forum_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.forum_clear'), fontColor: Palette.negative, action: () => {
        this.history.clear()
        this.managing = false
      } }
    })
  }
}
