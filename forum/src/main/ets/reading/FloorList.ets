import { Gallery } from '../media/Photos'
import { LoadNotice, Palette } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Watermark } from '../account/Watermark'
import { FloorRow } from './FloorRow'
import { Floor, Location } from './Post'
import { FloorAction } from './ReadingMenu'
import { ReadingPosition } from './ReadingPosition'
import { Thread } from './Thread'

@ComponentV2
export struct FloorList {
  @Require @Param account: ForumAccount
  @Require @Param thread: Thread
  @Require @Param reading: ReadingPosition
  @Require @Param bottomInset: number
  @Event act: (action: FloorAction, floor: Floor) => void
  @Event open: (location: Location) => void
  @Event topic: (name: string) => void
  @Event photo: (gallery: Gallery) => void
  @Event summary: () => void
  @Event latest: () => void

  @Computed
  get rows(): Floor[] {
    return this.reading.filter(this.thread.replies)
  }

  @Monitor('reading.author')
  private completeFilter(): void {
    if (this.reading.author) {
      this.thread.complete(() => !!this.reading.author)
    }
  }

  build() {
    Stack() {
      List({ scroller: this.reading.list }) {
        ListItem() {
          this.root()
        }
        if (this.thread.replies.length) {
          ListItem() {
            this.heading()
          }
        }
        Repeat<Floor>(this.rows)
          .each((reply: RepeatItem<Floor>) => {
            ListItem() {
              FloorRow({
                photos: this.account.photos, admin: !!this.account.reports,
                thread: this.thread, floor: reply.item, filter: this.reading.author,
                prefs: this.account.preferences,
                act: this.act, open: this.open, topic: this.topic, photo: this.photo
              })
            }.backgroundColor(reply.item.floorId === this.reading.highlight ? Palette.tint : Color.Transparent)
          })
          .key((reply: Floor) => reply.floorId.toString())
          .virtualScroll()
        if (this.thread.problem) {
          ListItem() {
            LoadNotice({ text: this.thread.problem.message, action: $r('app.string.forum_reload'),
              onPress: () => this.reading.author ? this.completeFilter() : this.thread.extend(this.thread.problem!.before) })
          }
        } else if (this.thread.loading) {
          ListItem() { LoadNotice({ loading: true }) }
        } else if (!this.rows.length) {
          ListItem() {
            LoadNotice({ text: this.reading.author ? $r('app.string.forum_filter_empty') : $r('app.string.forum_no_replies') })
          }
        } else if (!this.thread.later && !this.reading.author) {
          ListItem() {
            Button($r('app.string.forum_new_replies'), { buttonStyle: ButtonStyleMode.TEXTUAL }).width('100%')
              .fontColor(Palette.secondary).fontSize(14).onClick(this.latest)
          }
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true)
      .divider({ strokeWidth: 1, color: Palette.separator, startMargin: 18, endMargin: 18 })
      .contentEndOffset(this.bottomInset + 12)
      .width('100%').height('100%').maintainVisibleContentPosition(true)
      .onDidScroll(() => this.reading.record(this.rows))
      .onReachEnd(() => {
        if (!this.thread.problem) {
          this.thread.extend(false)
        }
      })
      Watermark({ user: this.account.profile?.userId })
    }.width('100%').height('100%')
  }

  @Builder
  private root() {
    FloorRow({
      photos: this.account.photos, admin: !!this.account.reports,
      thread: this.thread, floor: this.thread.hole.root, filter: this.reading.author,
      division: this.account.divisions.name(this.thread.hole.divisionId),
      prefs: this.account.preferences,
      act: this.act, open: this.open, topic: this.topic, photo: this.photo
    })
  }

  @Builder
  private heading() {
    Column() {
      Row() {
        Text($r('app.string.forum_total_replies', this.reading.author ? this.rows.length : this.thread.hole.reply))
          .fontWeight(FontWeight.Bold).fontSize(18).fontColor(Palette.ink)
        Blank()
        if (this.account.preferences.showSummary(this.thread.hole)) {
          Row({ space: 4 }) {
            SymbolGlyph($r('sys.symbol.wand_and_stars')).fontSize(16).fontColor([Palette.accent])
            Text($r('app.string.forum_see_summary')).fontColor(Palette.accent).fontSize(14)
          }.margin({ right: 16 }).height(44).onClick(this.summary)
        }
        Text(this.reading.author ? $r('app.string.forum_all_replies') : $r('app.string.forum_op_only')).fontSize(14)
          .fontColor(this.reading.author ? Palette.accent : Palette.secondary).height(44)
          .onClick(() => this.reading.author = this.reading.author ? '' : this.thread.hole.root.name)
      }.width('100%').padding({ left: 18, right: 18, top: 6 })
      if (this.thread.earlier) {
        Button($r('app.string.forum_older'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor(Palette.accent).onClick(() => this.thread.extend(true))
      }
    }
  }

}
