import { Subject } from '../moderation/Reports'
import { Gallery } from '../media/Photos'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, failureText } from 'core'
import { BottomBlur, IconButton, LoadNotice, menuOptions, Palette, SettingsGroup, SettingsRow, sheet, pageTitle } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Message } from '../inbox/Inbox'
import { draftKey, Receipt, ReplyDraft, SavedReply, Writing } from '../writing/ReplyDraft'
import { ReplyEditor } from '../writing/ReplyEditor'
import { Floor, Location } from './Post'
import { Thread } from './Thread'
import { FloorList } from './FloorList'
import { FloorActions } from './FloorActions'
import { FloorAction, postMenu } from './ReadingMenu'
import { ReadingPosition } from './ReadingPosition'
import { ThreadFilter } from './ThreadFilter'
import { PostSummary } from './PostSummary'
import { JumpToFloor } from './JumpToFloor'
import { copy, Selection } from './TextSelection'
import { ThreadTitle } from './ThreadTitle'
import { ThreadTools } from './ThreadTools'

const panelTitles: Record<string, Resource> = {
  'jump': $r('app.string.forum_jump'), 'find': $r('app.string.forum_find'),
  'summary': $r('app.string.forum_summary'), 'share': $r('app.string.forum_send_post')
}

@ComponentV2
export struct ThreadPage {
  @Require @Param account: ForumAccount
  @Require @Param target: Location
  @Event open: (location: Location) => void
  @Event topic: (name: string) => void
  @Event replies: () => void
  @Event select: (text: Selection) => void
  @Event close: () => void
  @Event manage: (subject: Subject) => void
  @Event photo: (gallery: Gallery) => void
  @Local private thread?: Thread
  @Local private problem: string = ''
  @Local private panel: '' | 'jump' | 'find' | 'summary' | 'share' = ''
  @Local private afterSheet?: () => void
  @Local private draft?: ReplyDraft
  @Local private editing: boolean = false
  @Local private toolsHeight: number = 0
  private readonly reading = new ReadingPosition()

  aboutToAppear(): void {
    this.load()
    this.account.favorites.load()
    this.account.subscriptions.load()
    const records = this.account.store.records
    const key = this.target.replyKey
    const saved = key ? records.read<SavedReply>(key) : records.list<SavedReply>(draftKey(Writing.Reply, this.target.id))[0]?.value
    if (saved) {
      this.draft = new ReplyDraft(this.account, saved)
      this.editing = !!key
    }
  }

  private async load(): Promise<void> {
    this.problem = ''
    try {
      const thread = new Thread(this.account.posts, await this.account.posts.get(this.target.id))
      const start = await thread.read(this.target.floor)
      this.thread = thread
      if (start !== thread.hole.root) {
        this.reading.show(thread, start, this.getUIContext())
      }
      if (this.target.messageId !== undefined) {
        const message = this.account.inbox.items.find((item: Message) => item.messageId === this.target.messageId)
        if (message) {
          this.account.inbox.read(message).catch((error: Error) => this.show(failureText(error)))
        }
      }
    } catch (error) {
      this.problem = failureText(error as Error)
    }
  }

  aboutToDisappear(): void {
    if (this.thread) {
      this.account.remember({ id: this.thread.id, floor: this.reading.current?.floorId })
        .catch(() => this.show(phrase($r('app.string.forum_save_position'))))
    }
    if (this.editing && this.draft) {
      this.draft.file.flush()
    }
  }

  build() {
    HdsNavDestination() {
      if (this.thread) {
        this.page(this.thread)
      } else {
        LoadNotice({ text: this.problem, loading: !this.problem,
          action: $r('app.string.forum_retry'), onPress: () => this.load() })
      }
    }
    .titleBar(pageTitle({ stackBuilder: () => { this.titleActions() } }))
    .bindToScrollable([this.reading.list]).backgroundColor(Palette.background)
    .onBackPressed(() => {
      if (this.editing) {
        this.collapse()
        return true
      }
      return false
    })
  }

  @Builder
  private titleActions() {
    ThreadTitle({
      post: this.target.id, resume: this.reading.bookmark,
      subtitle: this.thread?.hole.root.mine ? phrase($r('app.string.forum_posts')) : '',
      excerpt: this.reading.pastRoot && this.thread ? this.account.preferences.preview(this.thread.hole.root) : '',
      search: () => this.panel = 'find',
      jump: () => {
        const bookmark = this.reading.bookmark
        if (bookmark && this.thread) {
          this.reading.bookmark = undefined
          this.reading.locate(this.thread, bookmark.floorId, this.getUIContext())
        } else {
          this.reading.returnToPost()
        }
      }
    }) {
      if (this.thread) {
        IconButton({ icon: $r('sys.symbol.dot_grid_2x2'), label: $r('app.string.forum_post_actions') })
          .bindMenu(this.menu, menuOptions)
      }
    }
  }

  @Builder
  private menu() {
    if (this.thread) {
      this.menuFor(this.thread)
    }
  }

  @Builder
  private menuFor(thread: Thread) {
    postMenu(thread.hole.root, thread.hole.reply > 0, this.account.preferences.hiddenPosts.value.includes(thread.id),
      this.account.preferences.isBlocked(thread.hole.root), !!this.account.reports,
      (action: FloorAction, floor: Floor) => this.onAction(thread, action, floor))
  }

  @Builder
  private page(thread: Thread) {
    Column() {
      Stack({ alignContent: Alignment.Bottom }) {
        FloorList({
          account: this.account, thread, reading: this.reading, open: this.open, topic: this.topic,
          bottomInset: this.editing ? 0 : this.toolsHeight,
          photo: this.photo, latest: () => this.latest(thread), summary: () => this.panel = 'summary',
          act: (action: FloorAction, floor: Floor) => this.onAction(thread, action, floor)
        })
        if (!this.editing) {
          BottomBlur({ barHeight: this.toolsHeight })
          ThreadTools({ hole: thread.hole, favorites: this.account.favorites,
            subscriptions: this.account.subscriptions, draft: this.draft?.preview, write: () => this.write() })
            .onSizeChange((_, size) => this.toolsHeight = Number(size.height))
        }
      }.width('100%').layoutWeight(1)
      if (this.editing && this.draft) {
        this.editor(thread, this.draft)
      }
    }.width('100%').height('100%')
    .bindSheet(!!this.panel && !this.afterSheet, this.sheetContent, sheet(this.panel ? panelTitles[this.panel] : '', () => this.dismissed(),
      this.panel === 'summary' || this.panel === 'find' ? SheetSize.LARGE : SheetSize.FIT_CONTENT))
  }

  @Builder
  private sheetContent() {
    if (this.thread) {
      this.panelFor(this.thread)
    }
  }

  // 等系统移走半窗，再让列表定位和高亮，两个转场使用各自的动画。
  private dismissed(): void {
    const action = this.afterSheet
    this.panel = ''
    this.afterSheet = undefined
    action?.()
  }

  @Builder
  private panelFor(thread: Thread) {
    if (this.panel === 'jump') {
      JumpToFloor({ thread,
        jump: (id: number) => this.afterSheet = () => this.reading.locate(thread, id, this.getUIContext()),
        open: (id: number) => this.afterSheet = () => this.open({ id: 0, floor: id })
      })
    } else if (this.panel === 'find') {
      ThreadFilter({ source: thread, prefs: this.account.preferences,
        locate: (floor: Floor, rows: Floor[]) => this.afterSheet = () => {
          if (floor === thread.hole.root) {
            this.reading.returnToPost()
          } else {
            this.reading.bookmark = this.reading.current
            thread.replies = rows
            this.reading.show(thread, floor, this.getUIContext())
          }
        } })
    } else if (this.panel === 'summary') {
      PostSummary({ holeId: thread.id, account: this.account, replies: thread.replies,
        locate: (id: number) => this.afterSheet = () => this.reading.locate(thread, id, this.getUIContext()) })
    } else if (this.panel === 'share') {
      Column() {
        SettingsGroup() {
          SettingsRow({ label: $r('app.string.forum_copy_post'), valueText: '#' + thread.id,
            arrow: false, onPress: () => this.afterSheet = () => {
            copy(this.getUIContext(), '#' + thread.id, phrase($r('app.string.forum_copied'), '#' + thread.id))
          } })
          SettingsRow({ label: $r('app.string.forum_copy_body'), arrow: false, onPress: () => this.afterSheet = () => {
            const actions = new FloorActions(this.account.preferences, thread, this.getUIContext(), this.close)
            copy(this.getUIContext(), actions.selection(thread.hole.root).text, phrase($r('app.string.forum_copied_body')))
          } })
        }
      }.padding({ left: 16, right: 16, bottom: 24 })
    }
  }

  @Builder
  private editor(thread: Thread, draft: ReplyDraft) {
    ReplyEditor({ draft, photo: this.photo,
      check: () => {
        if (draft.target.mode === Writing.Edit) {
          this.open({ id: thread.id, floor: draft.target.floorId })
        } else {
          this.replies()
        }
      },
      close: () => this.collapse(), sent: (receipt: Receipt) => this.sent(thread, draft, receipt),
      locate: (id: number) => {
        this.collapse()
        this.reading.locate(thread, id, this.getUIContext())
      } })
  }

  private write(floor?: Floor, mode: Writing = Writing.Reply): void {
    if (this.editing) {
      return
    }
    if (floor || !this.draft) {
      this.draft = ReplyDraft.start(this.account, this.target.id, floor, mode)
    }
    this.editing = true
  }

  private async collapse(): Promise<void> {
    const draft = this.draft
    if (!draft || draft.busy) {
      return
    }
    const notice = await draft.images.save(draft.file)
    if (notice) {
      this.show(notice)
    }
    if (draft.file.problem) {
      return
    }
    this.editing = false
    if (!draft.preview) {
      this.draft = undefined
    }
  }

  private async latest(thread: Thread): Promise<void> {
    try {
      const last = await thread.latest()
      if (last && last.floorId !== this.reading.current?.floorId) {
        this.reading.bookmark = this.reading.current
        await this.reading.locate(thread, last.floorId, this.getUIContext())
      } else {
        this.show(phrase($r('app.string.forum_up_to_date')))
      }
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  private async sent(thread: Thread, draft: ReplyDraft, receipt: Receipt): Promise<void> {
    this.editing = false
    this.draft = undefined
    const floor = receipt.floor
    if (!floor) {
      this.show(receipt.notice || phrase($r('app.string.forum_reported_ok')))
      return
    }
    if (draft.target.mode === Writing.Edit) {
      this.show(receipt.notice || phrase($r('app.string.forum_edit_saved')))
      return
    }
    this.show(receipt.notice || phrase($r('app.string.forum_replied')))
    this.reading.bookmark = this.reading.current
    try {
      await thread.append(floor)
      await this.reading.locate(thread, floor.floorId, this.getUIContext())
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  private onAction(thread: Thread, action: FloorAction, floor: Floor): void {
    const actions = new FloorActions(this.account.preferences, thread, this.getUIContext(), this.close)
    switch (action) {
      case FloorAction.Filter:
        this.reading.author = this.reading.author === floor.name ? '' : floor.name
        break
      case FloorAction.Copy:
        actions.copyId('##' + floor.floorId)
        break
      case FloorAction.CopyPost:
        actions.copyId('#' + thread.id)
        break
      case FloorAction.Jump:
        this.panel = 'jump'
        break
      case FloorAction.Latest:
        this.latest(thread)
        break
      case FloorAction.Share:
        this.panel = 'share'
        break
      case FloorAction.Hide:
        actions.hidePost()
        break
      case FloorAction.Block:
        actions.mute(floor)
        break
      case FloorAction.Select:
        this.select(actions.selection(floor))
        break
      case FloorAction.Delete:
        actions.confirmRemoval(floor)
        break
      case FloorAction.Reply:
        this.write(floor)
        break
      case FloorAction.Edit:
        this.write(floor, Writing.Edit)
        break
      case FloorAction.Manage:
        this.manage({ holeId: thread.id, floorId: floor.floorId })
        break
      case FloorAction.Report:
        this.write(floor, Writing.Report)
        break
    }
  }

  private show(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message })
  }
}
