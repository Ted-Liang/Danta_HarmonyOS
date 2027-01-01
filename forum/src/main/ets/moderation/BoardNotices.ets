import { HdsNavDestination } from '@kit.UIDesignKit'
import { failureText } from 'core'
import { ActionButton, pageTitle, Palette, sheet } from 'design'
import { Division, Divisions } from '../feed/Divisions'

@ComponentV2
export struct BoardNotices {
  @Param @Require boards: Divisions
  private readonly list = new ListScroller()
  @Local private editing?: Division
  @Local private text: string = ''
  @Local private saving: boolean = false

  build() {
    HdsNavDestination() {
      List({ scroller: this.list, space: 10 }) {
        ForEach(this.boards.items, (board: Division) => {
          ListItem() {
            Column({ space: 8 }) {
              Text(this.boards.name(board.divisionId)).fontWeight(FontWeight.Medium).fontSize(17).fontColor(Palette.ink)
              Text(board.description || $r('app.string.forum_new_notice'))
                .fontSize(15).lineHeight(22).fontColor(Palette.secondary)
                .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
            }.padding(16).alignItems(HorizontalAlign.Start).width('100%').backgroundColor(Palette.surface).borderRadius(20)
            .onClick(() => {
              this.text = board.description ?? ''
              this.editing = board
            })
          }
        }, (board: Division) => board.divisionId + '/' + board.description)
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentEndOffset(24).height('100%').width('100%').padding({ left: 16, right: 16 })
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.forum_board_notices') } })).backgroundColor(Palette.background)
    .bindToScrollable([this.list])
    .bindSheet(!!this.editing, this.editor, sheet(this.editing ? this.boards.name(this.editing.divisionId) : '',
      () => this.editing = undefined, SheetSize.FIT_CONTENT))
  }

  @Builder
  private editor() {
    Column({ space: 16 }) {
      TextArea({ text: this.text, placeholder: $r('app.string.forum_new_notice') }).fontSize(16).height(168).borderRadius(20)
        .backgroundColor(Palette.surface).fontColor(Palette.ink).defaultFocus(true)
        .onChange((text: string) => this.text = text)
      ActionButton({ label: $r('app.string.forum_save'), active: this.text.trim() !== (this.editing?.description ?? ''),
        pending: this.saving, onPress: () => this.save() })
    }.padding({ left: 16, right: 16, bottom: 20 })
  }

  private async save(): Promise<void> {
    const board = this.editing
    if (board) {
      this.saving = true
      try {
        await this.boards.announce(board, this.text.trim())
        this.editing = undefined
      } catch (error) {
        this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
      } finally {
        this.saving = false
      }
    }
  }
}
