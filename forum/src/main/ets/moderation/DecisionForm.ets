import { phrase } from 'core'
import { ActionButton, Palette } from 'design'
import { Decision, RulingKind, Revision, rulingTitles } from './Moderation'

@ComponentV2
export struct DecisionForm {
  @Param @Require mode: RulingKind
  @Param @Require excerpt: string
  @Param @Require numberText: string
  @Param @Require revision: Revision | undefined
  @Event submit: (decision: Decision) => Promise<void>
  @Local private reason: string = ''
  @Local private days: string = ''
  @Local private saving: boolean = false

  @Computed
  get restrict(): boolean {
    return this.mode === RulingKind.Speaker || this.mode === RulingKind.Reporter
  }

  @Computed
  get placeholder(): string {
    switch (this.mode) {
      case RulingKind.Answer: return phrase($r('app.string.forum_explain'))
      case RulingKind.Badge: return phrase($r('app.string.forum_badge_hint'))
      case RulingKind.Delete: return phrase($r('app.string.forum_delete_hint'))
      case RulingKind.Restore: return phrase($r('app.string.forum_restore_hint'))
      default: return phrase($r('app.string.forum_reason'))
    }
  }

  @Computed
  get limit(): number {
    return this.mode === RulingKind.Badge ? 16 : this.mode === RulingKind.Delete || this.mode === RulingKind.Restore ? 32 : 128
  }

  build() {
    Column({ space: 12 }) {
      Column({ space: 6 }) {
        Text(this.numberText).fontSize(14).fontColor(Palette.secondary)
        Text(this.revision?.content ?? this.excerpt).lineHeight(22).fontSize(15).fontColor(Palette.ink)
          .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.padding(16).width('100%').backgroundColor(Palette.surface).borderRadius(18).alignItems(HorizontalAlign.Start)
      if (this.restrict) {
        Row() {
          TextInput({ placeholder: $r('app.string.forum_days_hint'), text: this.days }).type(InputType.Number).maxLength(4)
            .defaultFocus(true).backgroundColor(Color.Transparent).fontColor(Palette.ink).layoutWeight(1)
            .onChange((text: string) => this.days = text)
          Text($r('app.string.forum_day')).fontColor(Palette.secondary).padding({ right: 16 })
        }.height(52).backgroundColor(Palette.surface).borderRadius(20)
      }
      TextArea({ text: this.reason, placeholder: this.placeholder }).defaultFocus(!this.restrict)
        .maxLength(this.limit).showCounter(true).fontColor(Palette.ink).backgroundColor(Palette.surface)
        .height(this.limit > 32 ? 118 : 76).fontSize(16).borderRadius(18).onChange((text: string) => this.reason = text)
      ActionButton({ label: this.mode === RulingKind.Answer ?
        $r('app.string.forum_resolve') : this.mode === RulingKind.Badge ? $r('app.string.forum_save') : rulingTitles[this.mode],
        pending: this.saving, active: !!this.reason.trim() && (!this.restrict || /^[1-9]\d*$/.test(this.days)),
        onPress: () => this.accept() }).margin({ top: 12 })
    }.padding({ left: 16, right: 16, bottom: 20 })
  }

  private accept(): void {
    const decision: Decision = {
      form: this.mode, text: this.reason.trim(),
      version: this.revision?.id, days: Number(this.days)
    }
    if (this.restrict || this.mode === RulingKind.Delete) {
      const action = phrase(rulingTitles[this.mode])
      this.getUIContext().showAlertDialog({
        title: this.restrict ? $r('app.string.forum_duration', action, this.days) : $r('app.string.forum_confirm', action),
        message: this.numberText + '\n' + decision.text,
        primaryButton: { value: $r('app.string.forum_cancel'), action: () => {} },
        secondaryButton: { value: action, fontColor: Palette.negative, action: () => this.commit(decision) }
      })
    } else {
      this.commit(decision)
    }
  }

  private async commit(decision: Decision): Promise<void> {
    this.saving = true
    try {
      await this.submit(decision)
    } finally {
      this.saving = false
    }
  }
}
