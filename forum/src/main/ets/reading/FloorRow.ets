import { Gallery, Photos } from '../media/Photos'
import { phrase, failureText } from 'core'
import { IconButton, menuOptions, Palette } from 'design'
import { ForumPreferences, readable } from '../account/ForumPreferences'
import { Topics, nameColor, nameTint } from '../feed/TopicChip'
import { PostBody } from './PostBody'
import { Floor, Location, relativeTime, Tag } from './Post'
import { Thread } from './Thread'
import { FloorAction, replyMenu } from './ReadingMenu'

@ComponentV2
export struct FloorRow {
  @Param @Require thread: Thread
  @Param @Require floor: Floor
  @Param division: string = ''
  @Param @Require prefs: ForumPreferences
  @Param admin: boolean = false
  @Param filter: string = ''
  @Event act: (action: FloorAction, floor: Floor) => void
  @Event open: (target: Location) => void
  @Event topic: (name: string) => void
  @Param @Require photos: Photos
  @Event photo: (gallery: Gallery) => void
  @Local private voting: boolean = false

  @Local private original: boolean = false
  @Local private expanded: boolean = false

  @Computed
  get blocked(): boolean {
    return this.prefs.isBlocked(this.floor)
  }

  @Monitor('floor', 'blocked')
  resetCover(): void {
    this.expanded = false
    this.original = false
  }

  @Computed
  get text(): string {
    return readable(this.floor.content, this.prefs.clean.value && !this.original)
  }

  build() {
    Column({ space: 6 }) {
      if (!this.floor.ranking && this.thread.hole.tags.length) {
        Topics({ names: this.thread.hole.tags.map((tag: Tag) => tag.name), choose: this.topic }).margin({ bottom: 4 })
      }
      this.heading()
      if (this.floor.badge) {
        Text(this.floor.badge).fontColor(Palette.accent).fontSize(13).fontWeight(FontWeight.Medium)
      }
      this.body()
      this.footer()
    }
    .width('100%').alignItems(HorizontalAlign.Start)
    .padding({ left: 18, right: 18, top: 10, bottom: 10 })
  }

  @Builder
  private heading() {
    Row({ space: 6 }) {
      if (this.floor.name === this.thread.hole.root.name) {
        Text('DZ').fontSize(12).fontWeight(FontWeight.Bold).fontColor(nameColor(this.floor.name))
          .backgroundColor(nameTint(this.floor.name)).padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(7)
      }
      Text(this.floor.name).fontWeight(FontWeight.Bold).fontSize(16)
        .fontColor(nameColor(this.floor.name)).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .flexShrink(1)
      if (this.floor.mine) {
        Text($r('app.string.forum_me')).fontSize(13).fontColor(Palette.secondary)
      }
      Blank()
      if (!this.floor.deleted) {
        VoteButton({ icon: $r('sys.symbol.hand_thumbsup'),
          label: phrase($r('app.string.forum_upvote')), active: this.floor.votes.liked,
          count: this.floor.votes.likes, vote: () => this.vote(true) }).enabled(!this.voting)
        VoteButton({ icon: $r('sys.symbol.hand_thumbsdown'),
          label: phrase($r('app.string.forum_downvote')), active: this.floor.votes.disliked,
          count: this.floor.votes.dislikes, vote: () => this.vote(false) }).enabled(!this.voting)
      }
      if (this.floor.ranking && (!this.floor.deleted || this.admin)) {
        IconButton({ icon: $r('sys.symbol.dot_grid_2x2'),
          label: phrase($r('app.string.forum_floor_actions'), this.floor.number), plain: true })
          .bindMenu(this.more, menuOptions)
      }
    }.width('100%')
  }

  @Builder
  private body() {
    if (this.floor.deleted) {
      Text($r('app.string.forum_deleted')).fontSize(15).fontColor(Palette.secondary)
    } else if (!this.expanded && this.blocked) {
      Button($r('app.string.forum_blocked_tap'), { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor(Palette.secondary).onClick(() => this.expanded = true)
    } else if (!this.expanded && this.floor.fold.length) {
      Button($r('app.string.forum_expand_reason', this.floor.fold.join(' ')), { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor(Palette.secondary).onClick(() => this.expanded = true)
    } else {
      PostBody({ text: this.text, floor: this.floor, photos: this.photos, prefs: this.prefs,
        open: this.open, photo: this.photo })
      if (this.text !== this.floor.content) {
        Text($r('app.string.forum_original_text')).fontColor(Palette.accent)
          .fontSize(14).height(36).onClick(() => this.original = true)
      }
    }
  }

  @Builder
  private footer() {
    Row({ space: 6 }) {
      Text(this.floor.number + 'F').fontWeight(FontWeight.Bold).fontSize(13).fontColor(Palette.secondary)
      Text('##' + this.floor.floorId).fontSize(12).fontColor(Palette.secondary).copyOption(CopyOptions.LocalDevice)
      if (!this.floor.ranking && this.division) {
        Text(this.division).fontColor(Palette.secondary).fontSize(13)
      }
      Text(relativeTime(this.floor.created) + (this.floor.modified ? '  ' + phrase($r('app.string.forum_edited')) : ''))
        .fontSize(13).fontColor(Palette.secondary).textAlign(TextAlign.End).layoutWeight(1)
      if (this.floor.ranking && !this.floor.deleted && !this.thread.hole.locked) {
        Text($r('app.string.forum_reply')).fontSize(14)
          .fontColor(Palette.secondary).height(36).constraintSize({ minWidth: 42 }).textAlign(TextAlign.End)
          .onClick(() => this.act(FloorAction.Reply, this.floor))
      }
    }.width('100%').constraintSize({ minHeight: 32 })
  }

  @Builder
  private more() {
    replyMenu(this.thread.hole, this.floor, this.filter, this.blocked, this.admin, this.act)
  }

  private async vote(up: boolean): Promise<void> {
    this.voting = true
    try {
      await this.thread.vote(this.floor, up)
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    } finally {
      this.voting = false
    }
  }
}

@ComponentV2
struct VoteButton {
  @Require @Param icon: Resource
  @Require @Param label: string
  @Require @Param count: number
  @Require @Param active: boolean
  @Event vote: () => void

  build() {
    Row({ space: 4 }) {
      SymbolGlyph(this.icon).fontSize(18).fontColor([this.active ? Palette.accent : Palette.secondary])
      Text(this.count.toString()).fontSize(13).fontWeight(FontWeight.Medium)
        .fontColor(this.active ? Palette.accent : Palette.secondary)
    }.constraintSize({ minWidth: 42, minHeight: 40 }).justifyContent(FlexAlign.Center)
    .accessibilityText((this.active ? phrase($r('app.string.forum_cancel_action'), this.label) : this.label) + ' ' + this.count)
    .onClick(this.vote)
  }
}
