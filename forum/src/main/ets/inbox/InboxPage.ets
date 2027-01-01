import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { failureText } from 'core'
import { LoadNotice, Palette, pageTitle, TitleActions } from 'design'
import { Location, relativeTime } from '../reading/Post'
import { discussion, Inbox, Message } from './Inbox'

@ComponentV2
export struct InboxPage {
  @Param @Require inbox: Inbox
  @Param subscriptions: boolean = false
  @Event open: (target: Location) => void
  @Local private tab: number = 0
  @Local private marking: boolean = false
  private readonly list = new ListScroller()

  @Computed
  get tabs(): SegmentButtonV2Items {
    return this.subscriptions ? new SegmentButtonV2Items([{ text: $r('app.string.forum_all') }, { text: $r('app.string.forum_unread') }]) :
      new SegmentButtonV2Items([{ text: $r('app.string.forum_all') }, { text: $r('app.string.forum_unread') }, { text: $r('app.string.forum_about_me') }])
  }

  @Computed
  get visibleMessages(): Message[] {
    return this.inbox.items.filter((item: Message) => {
      if (this.subscriptions && !discussion(item)) {
        return false
      }
      return this.tab === 1 ? !item.read : this.tab === 2 ? item.code === 'mention' || item.code === 'reply' : true
    })
  }

  aboutToAppear(): void {
    this.inbox.load()
  }

  build() {
    HdsNavDestination() {
      List({ scroller: this.list }) {
        ListItem() {
          TabSegmentButtonV2({ items: this.tabs, selectedIndex: this.tab, $selectedIndex: (i: number) => this.tab = i })
            .margin({ top: 8, bottom: 16 })
        }
        ForEach(this.visibleMessages, (item: Message, index: number) => {
          ListItem() {
            this.message(item)
          }
          .backgroundColor(Palette.surface)
          .borderRadius({ topLeft: index ? 0 : 20, topRight: index ? 0 : 20,
            bottomLeft: index === this.visibleMessages.length - 1 ? 20 : 0,
            bottomRight: index === this.visibleMessages.length - 1 ? 20 : 0 })
        }, (item: Message) => item.messageId + '/' + item.read)
        ListItem() {
          if (this.inbox.loading || this.inbox.problem || !this.visibleMessages.length) {
            LoadNotice({
              text: this.inbox.problem || (this.inbox.loading ? '' :
                this.tab === 1 ? $r('app.string.forum_no_unread') : this.tab === 2 ? $r('app.string.forum_no_mentions') : $r('app.string.forum_no_messages')),
              loading: this.inbox.loading,
              action: this.inbox.problem ? $r('app.string.forum_retry') : '',
              onPress: () => this.inbox.load()
            })
          }
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true)
      .onReachEnd(() => {
        if (this.inbox.items.length && !this.inbox.problem) {
          this.inbox.load(true)
        }
      })
      .padding({ left: 16, right: 16 })
      .width('100%').height('100%').contentEndOffset(24)
    }
    .titleBar(pageTitle({
      title: { mainTitle: this.subscriptions ? $r('app.string.forum_updates') : $r('app.string.forum_messages') }, stackBuilder: () => { this.actions() }
    })).bindToScrollable([this.list]).backgroundColor(Palette.background)
  }

  @Builder
  private actions() {
    if (!this.subscriptions && this.inbox.unread && this.tab !== 2) {
      TitleActions() {
        Button($r('app.string.forum_mark_all'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
          .onClick(() => this.markAll()).enabled(!this.marking)
      }
    }
  }

  @Builder
  private message(item: Message) {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        SymbolGlyph(discussion(item) ? $r('sys.symbol.message') : $r('sys.symbol.envelope'))
          .fontColor([item.read ? Palette.secondary : Palette.accent]).fontSize(21).padding(10)
          .backgroundColor(item.read ? Palette.field : Palette.tint).borderRadius(22)
        if (!item.read) {
          Row().width(9).height(9).borderRadius(5).backgroundColor(Palette.negative)
        }
      }
      Column({ space: 5 }) {
        Row({ space: 8 }) {
          Text(item.message || item.description || $r('app.string.forum_inbox')).layoutWeight(1).fontColor(Palette.ink)
            .maxLines(2).fontSize(16).fontWeight(item.read ? FontWeight.Regular : FontWeight.Bold)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(relativeTime(item.created)).fontColor(Palette.secondary).fontSize(12)
        }
        if (item.content || (item.description && item.message)) {
          Text(item.content || item.description).maxLines(2).fontColor(Palette.secondary).fontSize(14)
            .lineHeight(20).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
    }
    .width('100%').padding(16).onClick(() => this.read(item))
  }

  private async read(item: Message): Promise<void> {
    const id = item.holeId
    const floor = item.floorId
    if (id || floor) {
      this.open({ id: id ?? 0, floor, messageId: item.messageId })
      return
    }
    this.getUIContext().showAlertDialog({
      title: item.message || $r('app.string.forum_inbox'),
      message: item.reason || item.description || item.content || '',
      confirm: { value: $r('app.string.forum_ok'), action: () => {} }
    })
    try {
      await this.inbox.read(item)
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  private async markAll(): Promise<void> {
    this.marking = true
    try {
      await this.inbox.load(false, true)
      if (this.inbox.problem) {
        this.show(this.inbox.problem)
        return
      }
      for (const item of this.inbox.items) {
        if (!item.read) {
          await this.inbox.read(item)
        }
      }
    } catch (error) {
      this.show(failureText(error as Error))
    } finally {
      this.marking = false
    }
  }

  private show(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message })
  }
}
