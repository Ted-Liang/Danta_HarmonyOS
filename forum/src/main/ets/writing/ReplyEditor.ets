import { DraftEditor } from './DraftEditor'
import { nameColor } from '../feed/TopicChip'
import { DeliveryNotice } from './DeliveryNotice'
import { Gallery } from '../media/Photos'
import { Attachments } from './Attachments'
import { Delivery } from 'core'
import { IconButton, Palette } from 'design'
import { SendButton } from './SendButton'
import { InsertTools } from './InsertTools'
import { Receipt, ReplyDraft, Writing } from './ReplyDraft'

@ComponentV2
export struct ReplyEditor {
  @Param @Require draft: ReplyDraft
  @Event check: () => void
  @Event close: () => void
  @Event photo: (gallery: Gallery) => void
  @Event sent: (result: Receipt) => void
  @Event locate: (id: number) => void
  @Local private expanded: boolean = false
  private readonly editor = new DraftEditor(16)

  build() {
    Column({ space: 6 }) {
      if (this.draft.quote) {
        Row({ space: 8 }) {
          Text() {
            if (this.draft.target.name) {
              Span(this.draft.target.name + '  ').fontColor(nameColor(this.draft.target.name)).fontWeight(FontWeight.Bold)
            }
            Span(this.draft.target.excerpt)
          }.fontColor(Palette.ink).fontSize(14).lineHeight(20).layoutWeight(1)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .onClick(() => this.locate(this.draft.target.floorId))
          IconButton({ icon: $r('sys.symbol.xmark'), label: $r('app.string.forum_remove_quote'), plain: true,
            onPress: () => this.draft.quote = false }).enabled(this.draft.state === Delivery.Editing)
        }.width('100%').padding({ left: 14, right: 4, top: 2, bottom: 2 })
        .backgroundColor($r('app.color.quote_background')).borderRadius(14)
      }
      RichEditor({ controller: this.editor.input })
        .placeholder(this.draft.target.mode === Writing.Report ? $r('app.string.forum_report_hint') : $r('app.string.forum_write'),
          { font: { size: 16 }, fontColor: Palette.secondary })
        .maxLength(this.draft.target.mode === Writing.Report ? 128 : undefined)
        .backgroundColor(Palette.field).padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .borderRadius(18).constraintSize({ minHeight: 74, maxHeight: this.expanded ? '70%' : 144 })
        .height(this.expanded ? '55%' : 'auto').enabled(this.draft.state === Delivery.Editing)
        .id('replyInput').onReady(() => {
          this.editor.open(this.draft.text, (text: string) => this.draft.text = text)
          if (this.draft.state === Delivery.Editing) {
            this.getUIContext().getFocusController().requestFocus('replyInput')
          }
        })
        .onWillChange((change: RichEditorChangeValue) => this.editor.accept(change, this.getUIContext()))
        .onDidChange(() => this.editor.changed())
      if (this.draft.images.items.length) {
        Attachments({ images: this.draft.images, view: this.photo }).enabled(this.draft.state === Delivery.Editing)
      }
      DeliveryNotice({
        message: this.draft.error || this.draft.file.problem, unconfirmed: this.draft.state === Delivery.Unconfirmed,
        lookup: this.draft.target.mode === Writing.Report ? '' :
          this.draft.target.mode === Writing.Edit ? $r('app.string.forum_view_text') : $r('app.string.forum_check_replies'),
        check: this.check, resume: () => this.draft.resume()
      })
      Row({ space: 2 }) {
        Button($r('app.string.forum_shrink'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.secondary)
          .padding({ left: 8, right: 8 }).enabled(!this.draft.busy).onClick(() => this.close())
        if (this.draft.target.mode !== Writing.Report) {
          InsertTools({ images: this.draft.images, editor: this.editor }).enabled(this.draft.state === Delivery.Editing)
        }
        Blank()
        IconButton({ icon: this.expanded ? $r('sys.symbol.arrow_down_right_and_arrow_up_left') :
          $r('sys.symbol.arrow_up_left_and_arrow_down_right'),
            label: this.expanded ? $r('app.string.forum_small') : $r('app.string.forum_expand'),
          plain: true, onPress: () => this.expanded = !this.expanded })
        SendButton({
          label: this.draft.busy ?
            $r('app.string.forum_sending') : this.draft.target.mode === Writing.Reply ? $r('app.string.forum_send') : $r('app.string.forum_submit'),
          ready: this.draft.ready,
          author: this.draft.target.mode === Writing.Reply ? this.draft.account : undefined,
          send: () => this.submit()
        })
      }.width('100%')
    }.padding({ top: 6, left: 14, right: 14, bottom: 10 }).backgroundColor(Palette.background).width('100%')
  }

  private async submit(): Promise<void> {
    const receipt = await this.draft.send()
    if (receipt) {
      this.sent(receipt)
    }
  }
}
