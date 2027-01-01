import { phrase } from 'core'
import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { HdsNavDestination } from '@kit.UIDesignKit'
import {
  IconButton, LoadNotice, menuIcon, menuOptions, menuStyle,
  pageTitle, Palette, TitleActions, refreshStyle
} from 'design'
import { relativeTime } from '../reading/Post'
import { Report, ReportList, Reports, Subject } from './Reports'

@ComponentV2
export struct ReportsPage {
  @Param @Require reports: Reports
  @Event detail: (subject: Subject) => void
  @Event audit: () => void
  @Event boards: () => void
  @Local private tab: number = 0
  private readonly list = new ListScroller()
  private readonly tabs = new SegmentButtonV2Items([
    { text: $r('app.string.forum_undone') },
    { text: $r('app.string.forum_processed') }
  ])

  @Computed
  get queue(): ReportList {
    return this.tab ? this.reports.done : this.reports.open
  }

  aboutToAppear(): void {
    this.queue.load(true)
  }

  build() {
    HdsNavDestination() {
      Refresh({ refreshing: this.queue.refreshing }) {
        List({ scroller: this.list, space: 10 }) {
          ListItem() {
            TabSegmentButtonV2({ items: this.tabs, selectedIndex: this.tab,
              $selectedIndex: (index: number) => this.select(index) })
          }
          ForEach(this.queue.items, (report: Report) => {
            ListItem() {
              this.item(report)
            }
          }, (report: Report) => report.id + '/' + report.time_updated)
          if (this.queue.problem || this.queue.loading || !this.queue.items.length) {
            ListItem() {
              LoadNotice({ loading: this.queue.loading,
                text: this.queue.problem || (this.tab ? $r('app.string.forum_no_actions') : $r('app.string.forum_finished')),
                action: this.queue.problem ? $r('app.string.forum_retry') : '', onPress: () => this.queue.load() })
            }
          }
        }
        .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).width('100%').height('100%').contentEndOffset(24)
        .onReachEnd(() => this.queue.load())
      }.padding({ left: 16, right: 16 }).attributeModifier(refreshStyle).onRefreshing(() => this.queue.load(true))
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.forum_moderation') }, stackBuilder: () => { this.actions() } }))
    .bindToScrollable([this.list]).backgroundColor(Palette.background)
  }

  @Builder
  private item(report: Report) {
    Column({ space: 7 }) {
      Row() {
        Text('#' + report.floor.hole_id + (report.floor.ranking ?
          '  ' + (report.floor.ranking + 1) + 'F' : '  ' + phrase($r('app.string.forum_original'))))
          .fontSize(16).fontColor(Palette.ink).fontWeight(FontWeight.Medium).layoutWeight(1)
        Text(relativeTime(report.time_created)).fontSize(13).fontColor(Palette.secondary)
      }.width('100%')
      Text(report.floor.content || $r('app.string.forum_missing')).width('100%').fontSize(16).lineHeight(24)
        .fontColor(Palette.ink).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(report.dealt ? report.result : report.reason).fontSize(14).fontColor(Palette.secondary)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
    }.padding(16).width('100%').backgroundColor(Palette.surface).borderRadius(20).alignItems(HorizontalAlign.Start)
    .onClick(() => this.detail({ holeId: report.floor.hole_id, floorId: report.floor_id, report }))
  }

  @Builder
  private actions() {
    TitleActions() {
      IconButton({ icon: $r('sys.symbol.dot_grid_2x2'), label: $r('app.string.forum_tools') }).bindMenu(this.menu, menuOptions)
    }
  }

  @Builder
  private menu() {
    Menu() {
      MenuItem({ content: $r('app.string.forum_review_queue'), symbolStartIcon: menuIcon($r('sys.symbol.doc_text')) })
        .onClick(this.audit)
      MenuItem({ content: $r('app.string.forum_board_notices'), symbolStartIcon: menuIcon($r('sys.symbol.speaker_wave_2')) })
        .onClick(this.boards)
      MenuItem({ content: $r('app.string.forum_activity'), symbolStartIcon: menuIcon($r('sys.symbol.clock')) })
        .onClick(() => this.select(1))
    }.attributeModifier(menuStyle)
  }

  private select(index: number): void {
    this.tab = index
    this.list.scrollToIndex(0)
    const list = index ? this.reports.done : this.reports.open
    list.load(true)
  }
}
