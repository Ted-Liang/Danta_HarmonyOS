import { DraftEditor } from './DraftEditor'
import { failureText } from 'core'
import { sticker, stickers } from '../media/Stickers'
import { DraftImages } from './DraftImages'
import { LengthMetrics } from '@kit.ArkUI'
import { ActionButton, IconButton, Palette, sheet } from 'design'

const faces = [
  '🙂', '😊', '😀', '🥹', '😂', '🙂‍↕️', '🙃', '🥲', '😭', '🥰', '🤔', '🫡',
  '🤝', '🙏', '👍', '👀', '✨', '🎉', '❤️', '🐱', '🌿', '☕', '🎓', '📚'
]

@ComponentV2
export struct InsertTools {
  @Param @Require images: DraftImages
  @Param @Require editor: DraftEditor
  @Local private panel: '' | 'emoji' | 'quote' = ''
  @Local private reference: string = ''

  build() {
    Row({ space: 4 }) {
      IconButton({ icon: $r('sys.symbol.picture'), label: $r('app.string.forum_add_photo'), plain: true, onPress: () => {
        this.images.pick().catch((error: Error) => this.getUIContext().getPromptAction().showToast({ message: failureText(error) }))
      } })
      IconButton({ icon: $r('sys.symbol.face_smiling'), label: $r('app.string.forum_emoji'), plain: true,
        onPress: () => this.open('emoji') })
      IconButton({ icon: $r('sys.symbol.quote'), label: $r('app.string.forum_add_quote'), plain: true, onPress: () => this.open('quote') })
    }
    .bindSheet(!!this.panel, this.content,
      sheet(this.panel === 'emoji' ? $r('app.string.forum_emoji') : $r('app.string.forum_citation'), () => this.panel = '', SheetSize.FIT_CONTENT))
  }

  private open(tool: 'quote' | 'emoji'): void {
    this.getUIContext().getFocusController().clearFocus()
    this.reference = ''
    this.panel = tool
  }

  @Builder
  private content() {
    Column({ space: 14 }) {
      if (this.panel === 'emoji') {
        Scroll() {
          Flex({ wrap: FlexWrap.Wrap, space: { cross: LengthMetrics.vp(4) } }) {
            ForEach(stickers, (id: string, index: number) => {
              Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
                Image(sticker(id)).width('86%').height(50).objectFit(ImageFit.Contain)
              }.width('20%').height(56).padding(0).borderRadius(14)
              .accessibilityText($r('app.string.forum_sticker_id', index + 1)).onClick(() => this.pick('![](' + id + ')'))
            }, (id: string) => id)
            ForEach(faces, (face: string) => {
              Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.TEXTUAL }) {
                Text(face).fontSize(23).textAlign(TextAlign.Center)
              }.width('16.66%').height(46).padding(0).accessibilityText(face).onClick(() => this.pick(face))
            }, (face: string) => face)
          }.width('100%').padding(6)
        }.constraintSize({ maxHeight: 488 }).backgroundColor(Palette.surface).borderRadius(20)
      } else if (this.panel === 'quote') {
        TextInput({ text: this.reference, placeholder: $r('app.string.forum_id_hint') })
          .defaultFocus(true).backgroundColor(Palette.surface).height(48)
          .onChange((text: string) => this.reference = text.trim())
          .onSubmit(() => {
            if (this.valid) {
              this.pick(this.reference + ' ')
            }
          })
        ActionButton({ label: $r('app.string.forum_insert'),
          active: this.valid, onPress: () => this.pick(this.reference + ' ') })
      }
    }.padding({ left: 16, right: 16, bottom: 24 }).width('100%')
  }

  @Computed
  get valid(): boolean {
    return /^##?\d+$/.test(this.reference)
  }

  private pick(text: string): void {
    this.panel = ''
    this.editor.insert(text)
  }
}
