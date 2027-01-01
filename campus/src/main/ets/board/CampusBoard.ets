import { failureText } from 'core'
import { Palette, touch, sheet, TabPage, tabContentEnd, titleInset, refreshStyle } from 'design'
import { ExerciseSheet } from '../exercise/ExerciseCard'
import { HoldTarget } from '../library/Reader'
import { LibrarySheet } from '../library/LibrarySheet'
import { BoardFooter } from './BoardFooter'
import { BoardTile } from './BoardTile'
import { MoreCards, ShortcutForm } from './BoardTools'
import { CampusDetails, CampusHeading } from './CampusHeader'
import { CampusHome } from './CampusHome'
import { cardStyle } from './CardContent'
import { Card, cardFor, Service, wideCard } from './CardOrder'
import { TodayLesson } from './TodayCard'
import { AccessSheet } from './WelcomeCard'

@ComponentV2
export struct CampusBoard {
  @Require @Param home: CampusHome
  @Param week: number | undefined = undefined
  @Param lesson: TodayLesson | undefined = undefined
  @Param summary: string = ''
  @Event settings: () => void
  @Event pass: () => void
  @Event exams: () => void
  @Event reader: (target?: HoldTarget) => void
  @Event browse: (link: string) => void
  @Event open: (card: Card) => void
  @Local private panel?: Service
  @Local private afterPanel?: () => void
  @Local private shortcut?: Card
  @Local private compact: boolean = false
  @Local private refreshing: boolean = false
  @Local private networkDismissed: boolean = false
  @Local private columns: number = 2
  @Local private moving?: string
  private readonly scroll = new Scroller()
  private readonly editor = this.home.editor

  aboutToAppear(): void {
    this.home.refresh()
  }

  @Computed
  get layout(): GridLayoutOptions {
    const cards = this.editor.cards
    const columns = this.columns
    const last = cards.length + 1
    const wide: number[] = [0]
    cards.forEach((card: Card, index: number) => {
      if (wideCard(card.service)) {
        wide.push(index + 1)
      }
    })
    wide.push(last)
    // 首尾的日期和编辑区横跨整屏，班车、通知等卡片固定占两列。
    return {
      regularSize: [1, 1],
      irregularIndexes: wide,
      onGetIrregularSizeByIndex: (index: number): [number, number] =>
        [1, index === 0 || index === last ? columns : 2]
    }
  }

  build() {
    TabPage({
      scrollers: [this.scroll],
      header: () => { this.header() },
      content: () => { this.board() }
    })
    .width('100%').height('100%')
    .onSizeChange((_, size: SizeOptions) => this.columns = Number(size.width) >= 840 ? 4 : 2)
    .id('campusBoard')
  }

  @Builder
  private header() {
    if (this.editor.editing) {
      Row({ space: 4 }) {
        Text($r('app.string.campus_edit_home')).fontColor(Palette.ink).fontSize(19).fontWeight(FontWeight.Bold)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.editor.previous) {
          Button($r('app.string.campus_undo'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.accent).fontSize(15).padding({ left: 8, right: 8 })
            .onClick(() => this.editor.undo())
        }
        Button($r('app.string.campus_default'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor(Palette.accent).fontSize(15).padding({ left: 8, right: 8 }).onClick(() => {
            this.editor.reset()
            this.scroll.scrollEdge(Edge.Top)
          })
        Button($r('app.string.campus_done')).fontColor(Palette.onAccent).backgroundColor(Palette.accent)
          .fontSize(15).height(36).onClick(() => this.finish())
      }.width('100%').height(titleInset).padding({ left: 16, right: 16 })
    } else {
      CampusHeading({ home: this.home, compact: this.compact, pass: this.pass, settings: this.settings })
    }
  }

  @Builder
  private board() {
    Refresh({ refreshing: this.refreshing }) {
      Grid(this.scroll, this.layout) {
        GridItem() {
          this.details()
        }
        ForEach(this.editor.cards, (card: Card) => {
          GridItem() {
            BoardTile({ home: this.home, card, lesson: this.lesson, summary: this.summary,
              editing: this.editor.editing && this.moving !== card.key,
              edit: () => {
                this.shortcut = card
                this.panel = Service.Shortcut
              } })
          }
          .id('campus:' + card.key).borderRadius(22).backgroundColor(Palette.surface)
          .onClick(() => {
            if (!this.editor.editing) {
              this.tap(card)
            }
          })
        }, (card: Card) => card.service === Service.Shortcut ? `${card.key}:${card.name}:${card.link}` : card.key)
        .onMove((from: number, to: number) => this.editor.move(from, to), {
          onLongPress: () => {
            touch.lift()
            this.editor.begin()
          },
          onDragStart: (index: number) => this.moving = this.editor.cards[index].key,
          onDrop: () => this.moving = undefined
        })
        GridItem() {
          if (this.editor.editing) {
            MoreCards({ editor: this.editor, addShortcut: () => this.panel = Service.Shortcut })
          } else {
            BoardFooter({ feed: this.home.announcements, browse: this.browse, edit: () => {
              this.editor.begin()
              this.scroll.scrollEdge(Edge.Top)
            } })
          }
        }.padding({ bottom: this.editor.editing ? 12 : tabContentEnd })
      }
      .columnsTemplate(this.columns === 2 ? '1fr 1fr' : '1fr 1fr 1fr 1fr')
      .columnsGap(10).rowsGap(10).alignItems(GridItemAlignment.STRETCH)
      .padding({ left: 16, right: 16 })
      .clip(false).cachedCount(1, true).width('100%').height('100%').scrollBar(BarState.Off)
      .onDidScroll(() => this.compact = this.scroll.currentOffset().yOffset > 40)
    }.attributeModifier(refreshStyle).pullToRefresh(!this.editor.editing).onRefreshing(() => this.refresh()).width('100%').height('100%')
    .bindSheet(!!this.panel && !this.afterPanel, this.panelContent, sheet(this.panelName(), () => {
      const open = this.afterPanel
      this.afterPanel = undefined
      this.panel = undefined
      this.shortcut = undefined
      open?.()
    }, this.panel === Service.Library || this.panel === Service.Exercise ? SheetSize.LARGE : SheetSize.FIT_CONTENT))
  }

  @Builder
  private details() {
    Column() {
      CampusDetails({ home: this.home, week: this.week, exams: this.exams })
      if (!this.networkDismissed && this.home.offline) {
        Row({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.wifi_slash')).fontSize(18).fontColor([Palette.secondary])
          Text($r('app.string.campus_offline')).fontSize(14).fontColor(Palette.secondary).layoutWeight(1)
          SymbolGlyph($r('sys.symbol.xmark')).fontSize(16).fontColor([Palette.secondary])
        }.height(44).padding({ left: 6, right: 6, bottom: 4 })
        .accessibilityText($r('app.string.campus_dismiss_offline')).onClick(() => this.networkDismissed = true)
      }
    }.width('100%').enabled(!this.editor.editing).opacity(this.editor.editing ? 0.55 : 1)
  }

  private async finish(): Promise<void> {
    try {
      await this.home.saveLayout()
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    }
  }

  private async refresh(): Promise<void> {
    this.refreshing = true
    await this.home.refresh()
    this.refreshing = false
  }

  private tap(card: Card): void {
    if (card.service === Service.Library || card.service === Service.Exercise || card.service === Service.Access) {
      this.panel = card.service
    } else {
      this.open(card)
    }
  }

  private panelName(): ResourceStr {
    if (this.panel === Service.Shortcut) {
      return this.shortcut ? $r('app.string.campus_edit_link') : $r('app.string.campus_add_link')
    }
    return this.panel ? cardStyle(this.panel).title : ''
  }

  @Builder
  private panelContent() {
    if (this.panel === Service.Library) {
      LibrarySheet({ current: this.home.campus, occupancy: this.home.occupancy, client: this.home.services,
        account: (target?: HoldTarget) => this.afterPanel = () => this.reader(target) })
    } else if (this.panel === Service.Access) {
      AccessSheet({ access: this.home.access })
    } else if (this.panel === Service.Exercise) {
      ExerciseSheet({ records: this.home.exercise, browse: this.browse,
        book: () => this.afterPanel = () => this.open(cardFor(Service.Venues)) })
    } else if (this.panel === Service.Shortcut) {
      ShortcutForm({ card: this.shortcut, save: (link: Card) => {
        this.afterPanel = () => this.editor.update(link)
      } })
    }
  }
}
