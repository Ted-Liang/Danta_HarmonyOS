import { LengthMetrics } from '@kit.ArkUI'
import { phrase } from 'core'
import { choice, IconButton, menuIcon, menuOptions, menuStyle, Palette, titleMaterial } from 'design'
import { Channel } from './Divisions'
import { Order } from './HoleFeed'
import { searchHeight } from './ForumReader'

const actionSpace = 40 + 8

export enum ForumAction {
  Reports = 'reports',
  Post = 'post',
  Search = 'search',
  Scan = 'scan',
  Messages = 'messages',
  Subscriptions = 'subscriptions',
  Favorites = 'favorites',
  History = 'history',
  Posts = 'posts',
  Replies = 'replies',
  Drafts = 'drafts',
  Notices = 'notices',
  Preferences = 'preferences',
  Settings = 'settings'
}

@ComponentV2
export struct ForumHeader {
  @Require @Param channels: Channel[]
  @Require @Param index: number
  @Require @Param pagePosition: number
  @Require @Param order: Order
  @Require @Param progress: number
  @Param hideAdd: boolean = false
  @Param admin: boolean = false
  @Param settings: boolean = false
  @Param unread: number = 0
  @Param updates: boolean = false
  @Event drafts: () => number
  @Event change: (index: number) => void
  @Event sort: (order: Order) => void
  @Event action: (action: ForumAction) => void
  private readonly strip = new ListScroller()

  // 前半程把搜索框收成圆钮，后半程由标题栏接手，信封和菜单留在原位。
  @Computed
  get searchCollapsed(): boolean {
    return this.progress >= 0.5
  }

  @Computed
  get focusIndex(): number {
    return Math.max(0, Math.min(this.channels.length - 1, Math.round(this.pagePosition)))
  }

  @Monitor('focusIndex', 'searchCollapsed')
  reveal(): void {
    this.strip.scrollToIndex(this.focusIndex, true, ScrollAlign.CENTER)
  }

  private emphasis(index: number): number {
    return Math.max(0, 1 - Math.abs(this.pagePosition - index))
  }

  build() {
    Row({ space: 8 }) {
      List({ scroller: this.strip, space: 10 }) {
        ForEach(this.channels, (channel: Channel, i: number) => {
          ListItem() {
            ChannelTitle({
              name: channel.name, emphasis: this.emphasis(i), focused: this.focusIndex === i,
              selected: this.index === i, order: this.order,
              select: () => this.change(i), sort: this.sort
            })
          }
        }, (c: Channel) => String(c.id))
      }
      .listDirection(Axis.Horizontal).scrollBar(BarState.Off).height(44)
      .margin({ right: this.searchCollapsed ? 0 : actionSpace * this.progress * 2 })
      .layoutWeight(1).edgeEffect(EdgeEffect.None).fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(22) })

      if (this.searchCollapsed) {
        IconButton({ icon: $r('sys.symbol.magnifyingglass'), label: $r('app.string.forum_search'),
          onPress: () => this.action(ForumAction.Search) })
          .translate({ y: searchHeight * (1 - this.progress) })
      }

      Stack({ alignContent: Alignment.TopEnd }) {
        IconButton({ icon: $r('sys.symbol.envelope'), label: phrase($r('app.string.forum_unread_count'), this.unread),
          onPress: () => this.action(ForumAction.Messages) })
        if (this.unread > 0) {
          Row().width(9).height(9).borderRadius(5).backgroundColor(Palette.negative).margin({ top: 2, right: 2 })
            .hitTestBehavior(HitTestMode.None)
        }
      }
      IconButton({ icon: $r('sys.symbol.dot_grid_2x2'), label: $r('app.string.forum_more') }).bindMenu(this.menu, menuOptions)
    }.padding({ left: 16, right: 16 }).width('100%').height(56)
  }

  @Builder
  private menu() {
    Menu() {
      if (this.hideAdd) {
        MenuItemGroup() {
          MenuItem({ content: $r('app.string.forum_post'), symbolStartIcon: menuIcon($r('sys.symbol.plus'), Palette.accent) })
            .contentFontColor(Palette.accent).onClick(() => this.action(ForumAction.Post))
        }
      }
      MenuItemGroup() {
        MenuItem({ content: $r('app.string.forum_subscriptions'), symbolStartIcon: menuIcon($r('sys.symbol.bell')),
          symbolEndIcon: this.updates ? menuIcon($r('sys.symbol.circle_fill'), Palette.negative, 9) : undefined })
          .accessibilityText(this.updates ? $r('app.string.forum_new_updates') : $r('app.string.forum_subscriptions'))
            .onClick(() => this.action(ForumAction.Subscriptions))
        MenuItem({ content: $r('app.string.forum_favorites'), symbolStartIcon: menuIcon($r('sys.symbol.star')) })
          .onClick(() => this.action(ForumAction.Favorites))
        MenuItem({ content: $r('app.string.forum_history'), symbolStartIcon: menuIcon($r('sys.symbol.clock')) })
          .onClick(() => this.action(ForumAction.History))
      }
      MenuItemGroup() {
        MenuItem({ content: $r('app.string.forum_scan'), symbolStartIcon: menuIcon($r('sys.symbol.line_viewfinder')) })
          .onClick(() => this.action(ForumAction.Scan))
        MenuItem({ content: $r('app.string.forum_posts'), symbolStartIcon: menuIcon($r('sys.symbol.doc_text')) })
          .onClick(() => this.action(ForumAction.Posts))
        MenuItem({ content: $r('app.string.forum_replies'), symbolStartIcon: menuIcon($r('sys.symbol.arrowshape_left')) })
          .onClick(() => this.action(ForumAction.Replies))
        MenuItem({ content: $r('app.string.forum_drafts'), symbolStartIcon: menuIcon($r('sys.symbol.square_and_pencil')),
          labelInfo: String(this.drafts() || '') }).onClick(() => this.action(ForumAction.Drafts))
      }
      MenuItemGroup() {
        MenuItem({ content: $r('app.string.forum_notice'), symbolStartIcon: menuIcon($r('sys.symbol.speaker_wave_2')) })
          .onClick(() => this.action(ForumAction.Notices))
        MenuItem({ content: $r('app.string.forum_preferences'),
          symbolStartIcon: menuIcon($r('sys.symbol.message_badge_gearshape_1')) })
          .onClick(() => this.action(ForumAction.Preferences))
        if (this.admin) {
          MenuItem({ content: $r('app.string.forum_moderation'), symbolStartIcon: menuIcon($r('sys.symbol.shield_checkered')) })
            .onClick(() => this.action(ForumAction.Reports))
        }
        if (this.settings) {
          MenuItem({ content: $r('app.string.forum_app_settings'), symbolStartIcon: menuIcon($r('sys.symbol.gearshape')) })
            .onClick(() => this.action(ForumAction.Settings))
        }
      }
    }.attributeModifier(menuStyle)
  }
}

@ComponentV2
struct ChannelTitle {
  @Require @Param name: ResourceStr
  @Require @Param emphasis: number
  @Require @Param focused: boolean
  @Require @Param selected: boolean
  @Require @Param order: Order
  @Event select: () => void
  @Event sort: (order: Order) => void
  @Local private choosing: boolean = false

  build() {
    Row() {
      Text(this.name).fontSize(16 + 6 * this.emphasis)
        .fontWeight(this.focused ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.focused ? Palette.ink : Palette.secondary)
      SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(13).fontColor([Palette.ink])
        .width(16 * this.emphasis).opacity(this.emphasis).clip(true)
    }
    .height(44)
    .onClick(() => {
      if (this.selected) {
        this.choosing = true
      } else {
        this.select()
      }
    })
    .bindMenu(this.choosing!!, this.orders, menuOptions)
  }

  @Builder
  private orders() {
    Menu() {
      choice($r('app.string.forum_active'), this.order === Order.Reply, () => this.sort(Order.Reply))
      choice($r('app.string.forum_newest'), this.order === Order.Post, () => this.sort(Order.Post))
    }.attributeModifier(menuStyle)
  }
}

@ComponentV2
export struct ForumSearchButton {
  @Require @Param progress: number
  @Event open: () => void

  @Computed
  get shrink(): number {
    return this.progress * 2
  }

  build() {
    if (this.shrink < 1) {
      Row() {
        Button({ type: ButtonType.Capsule }) {
          Row({ space: 8 }) {
            SymbolGlyph($r('sys.symbol.magnifyingglass')).fontSize(20).fontColor([Palette.secondary])
            Text($r('app.string.forum_search')).fontSize(16).fontColor(Palette.secondary)
              .maxLines(1).opacity(Math.max(0, 1 - 2 * this.shrink))
          }.width('100%').padding({ left: 14 - 4 * this.shrink })
        }
        .width(`calc(${100 - 100 * this.shrink}% + ${40 * this.shrink}vp)`).height(40)
        .backgroundColor(Palette.surface).attributeModifier(titleMaterial)
        .accessibilityText($r('app.string.forum_search')).onClick(this.open)
      }.width('100%').padding({ right: 2 * actionSpace * this.shrink }).justifyContent(FlexAlign.End)
    }
  }
}
