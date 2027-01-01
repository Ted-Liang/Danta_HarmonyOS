import { DraftEditor } from './DraftEditor'
import { PostBody } from '../reading/PostBody'
import { DeliveryNotice } from './DeliveryNotice'
import { Gallery } from '../media/Photos'
import { Delivery, failureText } from 'core'
import { HdsNavDestination } from '@kit.UIDesignKit'
import {
  choice, LoadNotice, menuOptions, menuStyle,
  Palette, sheet, pageTitle, TitleActions
} from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { SendButton } from './SendButton'
import { Channel, Division } from '../feed/Divisions'
import { Topics } from '../feed/TopicChip'
import { TagPicker, TagUse } from '../search/TagPicker'
import { Attachments } from './Attachments'
import { Attachment } from './DraftImages'
import { postTagLimit } from '../reading/Post'
import { InsertTools } from './InsertTools'
import { Published, PublishPost } from './PublishPost'

@ComponentV2
export struct PostEditor {
  @Param @Require account: ForumAccount
  @Param draftKey: string = ''
  @Event drafts: () => void
  @Event posts: () => void
  @Event photo: (gallery: Gallery) => void
  @Event finish: (post: Published) => void
  private readonly post = new PublishPost(this.account, this.draftKey)
  @Local private choosing: boolean = false
  @Local private reading: boolean = false
  @Local private tagProblem: string = ''
  private readonly scroll = new Scroller()
  private readonly editor = new DraftEditor(18)

  aboutToAppear(): void {
    if (!this.account.divisions.items.length) {
      this.account.divisions.refresh()
    }
    this.loadTags()
  }

  build() {
    HdsNavDestination() {
      this.content(this.post)
    }
    .titleBar(pageTitle({
      title: { mainTitle: $r('app.string.forum_post') }, stackBuilder: () => { this.actions() }
    }, this.reading ? Palette.background : Palette.surface))
    .backgroundColor(this.reading ? Palette.background : Palette.surface).bindToScrollable([this.scroll])
    .onWillHide(() => {
      if (!this.post.sending) {
        this.save()
      }
    })
    .onBackPressed(() => {
      if (this.reading) {
        this.reading = false
        return true
      }
      return this.post.sending
    })
  }

  @Builder
  private actions() {
    TitleActions() {
      Button($r('app.string.forum_drafts'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent).fontSize(15)
        .padding({ left: 8, right: 8 }).enabled(!this.post.sending).onClick(() => this.openDrafts())
      SendButton({ label: this.post.sending ?
        $r('app.string.forum_posting') : $r('app.string.forum_publish'), ready: this.post.ready,
        author: this.account, send: () => this.publish() })
    }
  }

  @Builder
  private content(post: PublishPost) {
    Column() {
      if (this.reading || post.state === Delivery.Unconfirmed) {
        this.preview(post)
      } else {
        this.compose(post)
      }
      DeliveryNotice({
        message: post.error || post.file.problem, unconfirmed: post.state === Delivery.Unconfirmed,
        lookup: $r('app.string.forum_check_posts'), check: this.posts, resume: () => post.resume()
      }).padding({ left: 18, right: 18 })
      if (post.state === Delivery.Editing) {
        Row({ space: 8 }) {
          if (!this.reading) {
            InsertTools({ images: post.images, editor: this.editor })
          }
          Blank()
          Button(this.reading ? $r('app.string.forum_continue') : $r('app.string.forum_preview'),
            { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.accent).onClick(() => this.reading = !this.reading)
        }.width('100%').padding({ top: 6, bottom: 8, left: 12, right: 12 })
        .border({ width: { top: 0.5 }, color: Palette.separator })
      }
    }.width('100%').height('100%').enabled(!post.sending)
  }

  @Builder
  private preview(post: PublishPost) {
    Scroll(this.scroll) {
      Column({ space: 15 }) {
        Topics({ names: post.tags, choose: () => this.reading = false })
        PostBody({ text: post.text, prefs: this.account.preferences, photos: this.account.photos,
          photo: this.photo, open: () => this.reading = false })
        ForEach(post.images.items, (photo: Attachment) => {
          Image(photo.uri).width('100%').objectFit(ImageFit.Contain).borderRadius(14)
            .onClick(() => this.photo(post.images.view(photo)))
        })
      }.padding({ left: 18, right: 18, top: 4, bottom: 22 }).width('100%').alignItems(HorizontalAlign.Start)
    }
    .clipContent(ContentClipMode.SAFE_AREA).layoutWeight(1).width('100%').align(Alignment.TopStart)
  }

  @Builder
  private compose(post: PublishPost) {
    Scroll(this.scroll) {
      Column({ space: 12 }) {
        this.destination(post)
        this.topicChoices(post)
        if (post.images.items.length) {
          Attachments({ images: post.images, view: this.photo })
        }
      }.padding({ left: 18, right: 18, top: 4, bottom: 14 }).width('100%')
    }.width('100%').constraintSize({ maxHeight: '45%' })
    RichEditor({ controller: this.editor.input })
      .placeholder($r('app.string.forum_post_hint'), { font: { size: 18 }, fontColor: Palette.secondary })
      .layoutWeight(1).width('100%').padding({ left: 18, right: 18, bottom: 8 })
      .backgroundColor(Color.Transparent).defaultFocus(true)
      .onReady(() => this.editor.open(post.text, (text: string) => post.text = text, post.cursor))
      .onSelectionChange((range: RichEditorRange) => post.cursor = range.end)
      .onWillChange((change: RichEditorChangeValue) => this.editor.accept(change, this.getUIContext()))
      .onDidChange((_before: TextRange, after: TextRange) => {
        post.cursor = after.end
        this.editor.changed()
      })
  }

  @Builder
  private destination(post: PublishPost) {
    Row() {
      Row({ space: 6 }) {
        Text(post.destination?.name ?? $r('app.string.forum_choose_board'))
          .fontSize(18).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
        SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(15).fontColor([Palette.ink])
      }.height(42).bindMenu(this.boards, menuOptions)
      Blank()
      if (this.description) {
        Text($r('app.string.forum_board_info')).fontSize(14).fontColor(Palette.accent).height(42)
          .onClick(() => this.getUIContext().showAlertDialog({ title: post.destination?.name,
            message: this.description, confirm: { value: $r('app.string.forum_ok'), action: () => {} } }))
      }
    }.width('100%')
    if (this.account.divisions.problem && !this.account.divisions.items.length) {
      LoadNotice({ text: this.account.divisions.problem, action: $r('app.string.forum_retry'),
        onPress: () => this.account.divisions.refresh() })
    }
  }

  @Builder
  private topicChoices(post: PublishPost) {
    Row({ space: 6 }) {
      Button({ type: ButtonType.Capsule }) {
        Row({ space: 4 }) {
          SymbolGlyph($r('sys.symbol.plus')).fontSize(14).fontColor([Palette.accent])
          Text(post.tags.length ? $r('app.string.forum_tag') : $r('app.string.forum_add_tag'))
            .fontSize(14).fontColor(Palette.accent)
        }.padding({ left: 11, right: 11 })
      }.height(32).backgroundColor(Palette.tint).onClick(() => this.choosing = true)
      .bindSheet(this.choosing!!, this.tags, sheet($r('app.string.forum_choose_tag')))
      Topics({ names: post.tags, selection: post.tags, choose: (tag: string) => {
        post.tags = post.tags.filter((name: string) => name !== tag)
      } }).layoutWeight(1)
    }.width('100%')
    if (this.recommendations.length) {
      Row({ space: 8 }) {
        Text($r('app.string.forum_recommendations')).fontColor(Palette.secondary).fontSize(14)
        Topics({ names: this.recommendations, choose: (name: string) => post.tags = post.tags.concat(name) })
          .layoutWeight(1)
      }.width('100%')
    }
  }

  @Computed
  get recommendations(): string[] {
    const post = this.post
    if (!this.account.preferences.recommend.value || post.tags.length >= postTagLimit || !post.text) {
      return []
    }
    const matches: string[] = []
    for (const tag of this.account.tags) {
      if (post.text.includes(tag.name) && !post.tags.includes(tag.name)) {
        matches.push(tag.name)
        if (matches.length === 3) {
          break
        }
      }
    }
    return matches
  }

  @Computed
  get description(): string {
    const id = this.post.destination?.id
    return this.account.divisions.items.find((item: Division) => item.divisionId === id)?.description ?? ''
  }

  @Builder
  private boards() {
    Menu() {
      ForEach(this.account.divisions.writing, (board: Channel) => {
        choice(board.name, this.post.destination?.id === board.id, () => this.post.division = board.id)
      }, (board: Channel) => String(board.id))
    }.attributeModifier(menuStyle)
  }

  @Builder
  private tags() {
    if (this.tagProblem) {
      LoadNotice({ text: this.tagProblem, action: $r('app.string.forum_retry'), onPress: () => this.loadTags() })
    } else {
      TagPicker({ account: this.account, selected: this.post.tags, use: TagUse.Publish,
        commit: (tags: string[]) => {
          this.post.tags = tags
          this.choosing = false
        } })
    }
  }

  private async loadTags(): Promise<void> {
    this.tagProblem = ''
    try {
      await this.account.catalogTags()
    } catch (error) {
      this.tagProblem = failureText(error as Error)
    }
  }

  private async openDrafts(): Promise<void> {
    if (await this.save()) {
      this.drafts()
    }
  }

  private async save(): Promise<boolean> {
    const post = this.post
    const notice = await post.images.save(post.file)
    if (notice) {
      this.show(notice)
    }
    return !post.file.problem
  }

  private async publish(): Promise<void> {
    const result = await this.post.publish()
    if (result) {
      if (result.notice) {
        this.show(result.notice)
      }
      this.finish(result)
    }
  }

  private show(text: string): void {
    this.getUIContext().getPromptAction().showToast({ message: text })
  }
}
