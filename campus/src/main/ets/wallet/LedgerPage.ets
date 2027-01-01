import { HdsNavDestination } from '@kit.UIDesignKit'
import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { CampusClock, campusDay, clockAt, Day, dayLabel, phrase } from 'core'
import { IconButton, LoadNotice, menuIcon, menuOptions, menuStyle, pageTitle, Palette, refreshStyle, sheet,
  TitleActions } from 'design'
import { Caption, Metric } from '../board/CardContent'
import { CardTransition } from '../board/CardTransition'
import { Period, Scale } from '../trends/Period'
import { PeriodPicker, ScalePicker } from '../trends/PeriodPicker'
import { TrendChart } from '../trends/TrendChart'
import { Sample } from '../trends/TrendSeries'
import { DayCard, MerchantList, RecentPayments } from './LedgerDetails'
import { LedgerDay, LedgerReport, LedgerSeries, Measure } from './LedgerReport'
import { Wallet } from './Wallet'

@ComponentV2
export struct LedgerPage {
  @Require @Param motion: CardTransition
  @Require @Param wallet: Wallet
  @Require @Param clock: CampusClock
  @Local private interval: Scale = Scale.Week
  @Local private measure: Measure = Measure.Spending
  @Local private date?: Day
  @Local private probe?: number
  @Local private expanded: boolean = false
  @Local private recent: boolean = false
  @Local private refreshing: boolean = false
  private readonly list = new ListScroller()
  private readonly metrics = new SegmentButtonV2Items([
    { text: $r('app.string.campus_spending') },
    { text: $r('app.string.campus_credit') },
    { text: $r('app.string.campus_level') }
  ])

  @Computed
  get period(): Period {
    return new Period(this.date ?? this.clock.today, this.interval)
  }

  @Computed
  get first(): Day {
    return Math.min(this.wallet.ledger.value?.first ?? this.clock.today,
      this.wallet.balance.value?.first ?? this.clock.today)
  }

  @Computed
  get report(): LedgerReport {
    const ledger = this.wallet.ledger.value
    const balance = this.wallet.balance.value
    const start = this.period.start
    const end = this.period.end
    return new LedgerReport(this.period, this.wallet.history.payments.between(start, end),
      this.wallet.history.balances.between(start, end), ledger, balance)
  }

  @Computed
  get series(): LedgerSeries {
    return new LedgerSeries(this.report, this.measure, this.clock.now)
  }

  @Computed
  get balanceLabel(): ResourceStr {
    const point = this.report.balance
    if (!point) {
      return $r('app.string.campus_level')
    }
    const day = campusDay(point.at)
    return day === this.clock.today && !this.wallet.balance.problem ? $r('app.string.campus_wallet_current', clockAt(point.at)) :
      $r('app.string.campus_wallet_last', dayLabel(day))
  }

  @Computed
  get amount(): string {
    const cents = this.report.total(this.measure)
    return cents === undefined ? '—' : (cents / 100).toFixed(2)
  }

  @Computed
  get verification(): boolean {
    return this.wallet.balance.needsVerification || this.wallet.ledger.needsVerification
  }

  @Computed
  get problem(): string {
    return this.wallet.balance.problem || this.wallet.ledger.problem
  }

  private async refresh(): Promise<void> {
    this.refreshing = true
    await this.wallet.refresh()
    this.refreshing = false
  }

  private async update(): Promise<void> {
    const balance = this.wallet.balance
    const ledger = this.wallet.ledger
    if (this.verification) {
      const query = balance.needsVerification ? balance : ledger
      await query.retry()
      if (query.failure) {
        return
      }
      await (query === balance ? ledger : balance).refresh()
    } else {
      await this.refresh()
    }
    this.getUIContext().getPromptAction().showToast({
      message: this.problem || phrase($r('app.string.campus_wallet_updated'))
    })
  }

  private move(day?: Day): void {
    this.date = day === undefined ? undefined : Math.max(this.first, Math.min(this.clock.today, day))
    this.probe = undefined
  }

  build() {
    HdsNavDestination() {
      Refresh({ refreshing: this.refreshing }) {
        List({ scroller: this.list, space: 12 }) {
          ListItem() {
            ScalePicker({ selection: this.interval, choose: (scale: Scale) => {
              this.move(this.probe === undefined ? this.date : campusDay(this.probe))
              this.interval = scale
            } })
          }
          if (this.problem) {
            ListItem() {
              LoadNotice({ text: this.verification ? $r('app.string.campus_wallet_verify') : this.problem,
                action: this.verification ? $r('app.string.campus_verify') : $r('app.string.campus_retry'),
                onPress: () => this.update() })
            }
          }
          ListItem() {
            this.chart()
          }
          if (!this.expanded) {
            if (this.measure === Measure.Spending && this.report.spending.count) {
              ListItem() {
                MerchantList({ summary: this.report.spending, heading: $r('app.string.campus_wallet_merchants') })
              }
            } else if (this.measure === Measure.Income && this.report.income.count) {
              ListItem() {
                MerchantList({ summary: this.report.income, heading: $r('app.string.campus_wallet_sources') })
              }
            }
            if (!this.report.days.length && (this.wallet.ledger.loading || !this.wallet.ledger.problem)) {
              ListItem() {
                LoadNotice({ loading: this.wallet.ledger.loading,
                  text: this.wallet.ledger.loading ? '' : $r('app.string.campus_no_transactions') })
              }
            }
            Repeat<LedgerDay>(this.report.days).each((row: RepeatItem<LedgerDay>) => {
              ListItem() {
                DayCard({ data: row.item })
              }
            }).virtualScroll()
          }
        }
        .clipContent(ContentClipMode.SAFE_AREA).contentStartOffset(8).contentEndOffset(24)
        .padding({ left: 16, right: 16 }).width('100%').height('100%')
      }.attributeModifier(refreshStyle).onRefreshing(() => this.refresh())
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_ledger') }, stackBuilder: () => { this.actions() } }))
      .attributeModifier(this.motion.frame).backgroundColor(Palette.background).bindToScrollable([this.list])
      .bindSheet(this.recent!!, this.payments, sheet($r('app.string.campus_wallet_recent')))
  }

  @Builder
  private chart() {
    Column({ space: 8 }) {
      PeriodPicker({ period: this.period, first: this.first, today: this.clock.today, zoom: true,
        expanded: this.expanded, change: (day: Day) => this.move(day), enlarge: () => {
          this.expanded = !this.expanded
          this.list.scrollEdge(Edge.Top)
        } })
      Row({ space: 12 }) {
        Column() {
          Metric({ valueText: this.amount, unit: this.report.covered ? $r('app.string.campus_yuan') : '', digits: 30 })
          Caption({ text: this.measure === Measure.Spending ? $r('app.string.campus_spending') :
            this.measure === Measure.Income ? $r('app.string.campus_credit') : $r('app.string.campus_net') })
        }.layoutWeight(1)
        Column() {
          Metric({ valueText: this.report.balance ? (this.report.balance.cents / 100).toFixed(2) : '—',
            unit: this.report.balance ? $r('app.string.campus_yuan') : '', digits: 30 })
          Caption({ text: this.balanceLabel })
        }.layoutWeight(1)
      }.width('100%')
      TrendChart({ series: this.series, probe: this.probe, tall: this.expanded,
        unit: phrase($r('app.string.campus_yuan')), decimals: 2,
        empty: this.series.levels ? $r('app.string.campus_wallet_empty') : $r('app.string.campus_wallet_no_records'),
        select: (sample?: Sample) => this.probe = sample?.at })
      TabSegmentButtonV2({ items: this.metrics, selectedIndex: this.measure,
        $selectedIndex: (index: number) => {
          this.measure = index
          this.probe = undefined
        } }).width('100%')
      if (this.measure !== Measure.Balance && this.report.covered) {
        if (this.report.first > this.period.start || this.report.last < Math.min(this.clock.today, this.period.end - 1)) {
          Caption({ text: $r('app.string.campus_wallet_coverage', dayLabel(this.report.first), dayLabel(this.report.last)) })
        } else if (this.interval === Scale.Day) {
          Caption({ text: $r('app.string.campus_wallet_hourly') })
        }
      }
    }.width('100%').padding({ left: 15, right: 15, top: 4, bottom: 16 }).backgroundColor(Palette.surface).borderRadius(22)
  }

  @Builder
  private actions() {
    TitleActions() {
      IconButton({ icon: $r('sys.symbol.dot_grid_2x2'),
        label: $r('app.string.campus_wallet_actions') }).bindMenu(this.menu, menuOptions)
    }
  }

  @Builder
  private menu() {
    Menu() {
      MenuItem({ content: this.verification ? $r('app.string.campus_verify') : $r('app.string.campus_update'),
        symbolStartIcon: menuIcon($r('sys.symbol.arrow_clockwise')) })
        .enabled(!this.wallet.balance.loading && !this.wallet.ledger.loading).onClick(() => this.update())
      MenuItem({ content: $r('app.string.campus_wallet_recent'), symbolStartIcon: menuIcon($r('sys.symbol.list_bullet')) })
        .onClick(() => this.recent = true)
      MenuItem({ content: $r('app.string.campus_wallet_home'), symbolStartIcon: menuIcon($r('sys.symbol.calendar')) })
        .onClick(() => {
          this.move()
          this.list.scrollEdge(Edge.Top)
        })
    }.attributeModifier(menuStyle)
  }

  @Builder
  private payments() {
    RecentPayments({ wallet: this.wallet, today: this.clock.today })
  }
}
