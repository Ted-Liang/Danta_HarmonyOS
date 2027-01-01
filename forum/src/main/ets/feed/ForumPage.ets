import { LoadNotice, Palette, TabPage, tabContentEnd, refreshStyle } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Watermark } from '../account/Watermark'
import { Hole, Location } from '../reading/Post'
import { ForumReader, Section, searchHeight } from './ForumReader'
import { HoleFeed, Order } from './HoleFeed'
import { ForumAction, ForumHeader, ForumSearchButton } from './ForumHeader'
import { HolePreview } from './HolePreview'
import { DivisionNotice } from './ForumNotices'

@ComponentV2
export struct ForumPage {
  @Param @Require account: ForumAccount
  @Param showSettings: boolean = false
  @Event signIn: () => void
  @Event action: (action: ForumAction) => void
  @Event open: (location: Location) => void
  @Event topic: (name: string) => void

  private readonly tabs = new TabsController()
  @Local private pagePosition?: number

  @Computed
  get reader(): ForumReader {
    return new ForumReader(this.account.posts, this.account.divisions)
  }

  @Computed
  get visiblePage(): number {
    return this.pagePosition ?? this.reader.index
  }

  @Computed
  get searchProgress(): number {
    const sections = this.reader.sections
    const position = Math.min(sections.length - 1, Math.max(0, this.visiblePage))
    const left = Math.floor(position)
    const start = sections[left].progress
    return start + (sections[Math.ceil(position)].progress - start) * (position - left)
  }

  @Monitor('account')
  private signedIn(): void {
    this.pagePosition = undefined
    this.account.divisions.refresh()
  }

  aboutToAppear(): void {
    this.signedIn()
  }

  @Builder
  private header() {
    ForumHeader({
      channels: this.reader.channels,
      index: this.reader.index,
      pagePosition: this.visiblePage,
      order: this.reader.order,
      progress: this.searchProgress,
      hideAdd: this.reader.current.hideAdd,
      settings: this.showSettings, admin: !!this.account.reports,
      unread: this.account.inbox.unread,
      updates: this.account.inbox.updates,
      drafts: () => this.account.store.records.count('post/') + this.account.store.records.count('draft/'),
      action: this.action,
      change: (index: number) => this.tabs.changeIndex(index),
      sort: (order: Order) => this.reader.order = order
    })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      TabPage({
        scrollers: this.reader.scrollers,
        header: () => { this.header() },
        content: () => { this.sections() }
      })
      if (!this.reader.current.hideAdd) {
        Button({ type: ButtonType.Circle }) {
          SymbolGlyph($r('sys.symbol.plus')).fontSize(25).fontColor([Palette.onAccent])
        }
        .width(48).height(48).backgroundColor(Palette.accent)
        .shadow(ShadowStyle.OUTER_DEFAULT_MD)
        .position({ right: 16, bottom: 94 })
        .accessibilityText($r('app.string.forum_post')).onClick(() => this.action(ForumAction.Post))
        .transition(TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 0.7, y: 0.7 }))
          .animation({ duration: 180, curve: Curve.EaseOut }))
      }
    }.width('100%').height('100%').backgroundColor(Palette.background)
  }

  @Builder
  private sections() {
    Stack() {
      if (this.account.preferences.background.value) {
        Image(this.account.preferences.background.value).width('100%').height('100%').objectFit(ImageFit.Cover)
          .blur(20).opacity(0.38).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Tabs({ controller: this.tabs, index: this.reader.index }) {
        Repeat<Section>(this.reader.sections).each((item: RepeatItem<Section>) => {
          TabContent() {
            this.stream(item.item)
          }.clip(false)
        })
      }
      .barHeight(0).clip(false).width('100%').height('100%')
      .onContentDidScroll((_current: number, index: number, offset: number) => {
        // 跨区时起点页会离屏，取经过视口中心的那一页计算连续位置。
        if (Math.abs(offset) <= 0.5) {
          this.pagePosition = index - offset
        }
      })
      .onChange((index: number) => {
        this.reader.selected = this.reader.channels[index].id
        this.pagePosition = undefined
      })
      Watermark({ user: this.account.profile?.userId })
    }.width('100%').height('100%')
  }

  @Builder
  private retry(feed: HoleFeed) {
    LoadNotice({
      text: feed.page.problem, loading: feed.page.loading,
      action: feed.page.needsVerification ? $r('app.string.core_verify_action') :
        feed.page.needsLogin ? $r('app.string.core_login_action') : $r('app.string.forum_retry'),
      onPress: () => {
        if (feed.page.needsLogin) {
          this.signIn()
        } else {
          feed.page.retry()
        }
      }
    })
  }

  @Builder
  private stream(section: Section) {
    Refresh({ refreshing: section.feed.firstPage && section.feed.page.loading && section.feed.holes.length > 0 }) {
      List({ space: 10, scroller: section.list }) {
        ListItem() {
          ForumSearchButton({ progress: section.progress, open: () => this.action(ForumAction.Search) })
        }.height(searchHeight - 6).padding({ left: 4, right: 4, top: 6 })
        if (this.account.preferences.showBanners.value && this.account.divisions.items.length) {
          ListItem() {
            DivisionNotice({ division: this.account.divisions.current(section.feed.division),
              divisions: this.account.divisions,
              open: this.open, more: () => this.action(ForumAction.Notices) })
          }
        }
        if (section.feed.firstPage && section.feed.page.failure) {
          ListItem() {
            this.retry(section.feed)
          }
        }
        Repeat<Hole>(section.feed.holes.filter((hole: Hole) => !this.account.preferences.hides(hole)))
          .each((item: RepeatItem<Hole>) => {
            ListItem() {
              HolePreview({ hole: item.item, order: section.feed.order, open: this.open, topic: this.topic,
                prefs: this.account.preferences })
            }
          }).key((hole: Hole) => hole.holeId.toString()).virtualScroll()
        ListItem() {
          if (!section.feed.firstPage && section.feed.page.failure) {
            this.retry(section.feed)
          } else if (section.feed.page.loading && (!section.feed.firstPage || !section.feed.holes.length)) {
            LoadNotice({ loading: true })
          } else if (section.feed.finished && section.feed.holes.length === 0) {
            LoadNotice({ text: $r('app.string.forum_no_posts') })
          }
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true)
      .contentEndOffset(tabContentEnd)
      .padding({ left: 12, right: 12 }).width('100%').height('100%')
      .scrollBar(BarState.Off)
      .onDidScroll(() => section.scroll())
      .onScrollStop(() => section.settleSearch())
      .onReachEnd(() => section.feed.next())
      .onAppear(() => {
        if (section.feed.holes.length === 0) {
          section.feed.next()
        }
      })
    }
    .attributeModifier(refreshStyle)
    .onRefreshing(() => {
      this.account.divisions.refresh()
      section.feed.refresh()
    })
    .width('100%').height('100%')
  }
}
