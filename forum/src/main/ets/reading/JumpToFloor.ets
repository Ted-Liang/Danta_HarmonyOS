import { phrase, failureText } from 'core'
import { ActionButton, Palette } from 'design'
import { Thread } from './Thread'

@ComponentV2
export struct JumpToFloor {
  @Param @Require thread: Thread
  @Event jump: (floorId: number) => void
  @Event open: (floorId: number) => void
  @Local private input: string = ''
  @Local private problem: string = ''
  @Local private finding: boolean = false

  @Computed
  get rank(): number {
    return /^\d+$/.test(this.input) ? Number(this.input) - 1 : -1
  }

  @Computed
  get globalId(): number {
    return /^##\d+$/.test(this.input) ? Number(this.input.slice(2)) : 0
  }

  @Computed
  get valid(): boolean {
    return this.globalId > 0 || (this.rank >= 0 && this.rank <= this.thread.hole.reply)
  }

  @Computed
  get hint(): string {
    if (!this.valid) {
      return phrase($r('app.string.forum_floor_count'), this.thread.hole.reply + 1)
    }
    if (this.globalId) {
      return phrase($r('app.string.forum_goto_id'), String(this.globalId))
    }
    return this.rank === 0 ? phrase($r('app.string.forum_goto_op')) : phrase($r('app.string.forum_goto_floor'), this.input)
  }

  build() {
    Column({ space: 12 }) {
      TextInput({ text: this.input,
        placeholder: $r('app.string.forum_floor_hint') }).defaultFocus(true).enterKeyType(EnterKeyType.Go)
        .height(48).backgroundColor(Palette.surface).fontColor(Palette.ink).enabled(!this.finding)
        .onChange((value: string) => {
          this.input = value.trim()
          this.problem = ''
        }).onSubmit(() => this.go())
      Text(this.problem || this.hint).fontSize(14).fontColor(this.problem ? Palette.negative : Palette.secondary)
        .margin({ left: 12, bottom: 8 })
      ActionButton({ label: $r('app.string.forum_go'), active: this.valid, pending: this.finding, onPress: () => this.go() })
    }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, bottom: 24 })
  }

  private async go(): Promise<void> {
    if (!this.valid || this.finding) {
      return
    }
    this.finding = true
    this.problem = ''
    try {
      if (this.globalId && !this.thread.loaded(this.globalId)) {
        this.open(this.globalId)
      } else {
        this.jump(this.globalId || (await this.thread.at(this.rank)).floorId)
      }
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.finding = false
    }
  }
}
