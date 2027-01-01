import { SavedPhoto } from './DraftImages'
import { phrase, StoredItem } from 'core'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { LoadNotice, Palette, pageTitle } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Location, plainText, relativeTime } from '../reading/Post'
import { SavedPost } from './PublishPost'
import { SavedReply, writingName } from './ReplyDraft'

interface Draft {
  key: string
  photos: SavedPhoto[]
  text: string
  target: string
  time: number
  location?: Location
}

@ComponentV2
export struct DraftBox {
  @Param @Require account: ForumAccount
  @Event edit: (key: string) => void
  @Event open: (where: Location) => void
  @Local private drafts: Draft[] = []
  private readonly list = new ListScroller()

  private load(): void {
    const store = this.account.store.records
    const posts = store.list<SavedPost>('post/').map((row: StoredItem<SavedPost>): Draft => {
      const draft = row.value
      return { key: row.key, photos: draft.photos,
        text: plainText(draft.text) || (draft.photos.length ? phrase($r('app.string.forum_image')) : draft.tags.join(' ')), time: draft.time,
        target: draft.division === undefined ?
          phrase($r('app.string.forum_title')) : this.account.divisions.name(draft.division) }
    })
    const replies = store.list<SavedReply>('draft/').map((row: StoredItem<SavedReply>): Draft => {
      const key = row.key
      const item = row.value
      const target = item.target
      return { key, photos: item.photos ?? [], text: plainText(item.text) || phrase($r('app.string.forum_image')),
        time: item.time, target: writingName(target.mode) + '  #' + target.holeId,
        location: { id: target.holeId, floor: target.floorId || undefined, replyKey: key } }
    })
    this.drafts = posts.concat(replies).sort((a: Draft, b: Draft) => b.time - a.time)
  }

  build() {
    HdsNavDestination() {
      List({ scroller: this.list, space: 10 }) {
        if (!this.drafts.length) {
          ListItem() {
            LoadNotice({ text: $r('app.string.forum_no_drafts') })
          }
        }
        ForEach(this.drafts, (draft: Draft) => {
          ListItem() {
            Column({ space: 10 }) {
              Text(draft.text).fontSize(16).fontColor(Palette.ink).width('100%').lineHeight(24)
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
              Row() {
                Text(draft.target).fontColor(Palette.secondary).fontSize(14)
                Text(relativeTime(new Date(draft.time).toISOString())).fontColor(Palette.secondary).fontSize(13)
                  .layoutWeight(1).padding({ left: 12 })
                Text($r('app.string.forum_discard')).fontSize(14)
                  .fontColor(Palette.negative).height(34).onClick(() => this.discard(draft))
              }.width('100%')
            }.padding(16).width('100%').backgroundColor(Palette.surface).borderRadius(20)
            .onClick(() => draft.location ? this.open(draft.location) : this.edit(draft.key))
          }
        }, (draft: Draft) => draft.key + '/' + draft.time)
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).height('100%').width('100%').padding({ left: 16, right: 16 })
    }
    .titleBar(pageTitle({ title: { mainTitle: $r('app.string.forum_drafts') } }))
    .bindToScrollable([this.list]).backgroundColor(Palette.background)
    .onWillShow(() => this.load())
  }

  private discard(draft: Draft): void {
    this.getUIContext().showAlertDialog({
      message: $r('app.string.forum_discard_confirm'),
      primaryButton: { value: $r('app.string.forum_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.forum_discard'), fontColor: Palette.negative, action: async () => {
        try {
          await this.account.store.records.remove(draft.key)
          this.load()
          await this.account.photos.local.remove(draft.photos.map((item: SavedPhoto) => item.uri))
        } catch {
          this.getUIContext().getPromptAction().showToast({ message: $r('app.string.forum_draft_error') })
        }
      } }
    })
  }
}
