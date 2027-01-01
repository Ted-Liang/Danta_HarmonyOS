import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { phrase, campusDay, clockAt, dateRange, dayLabel } from 'core'
import { Palette } from 'design'
import { Caption, Metric } from '../board/CardContent'
import { PeriodPicker } from '../trends/PeriodPicker'
import { TrendChart } from '../trends/TrendChart'
import { Scale } from '../trends/Period'
import { Sample } from '../trends/TrendSeries'
import { units } from './PowerSeries'
import { PowerView } from './PowerView'

@ComponentV2
export struct PowerReport {
  @Require @Param view: PowerView
  @Event enlarge: () => void
  @Event records: () => void
  private readonly metrics = new SegmentButtonV2Items([
    { text: $r('app.string.campus_usage') },
    { text: $r('app.string.campus_power_left') }
  ])

  @Computed
  get usage(): string {
    const stats = this.view.series.stats
    const title = phrase([
      $r('app.string.campus_per_day'),
      $r('app.string.campus_per_week'),
      $r('app.string.campus_per_month'),
      $r('app.string.campus_per_half'),
      $r('app.string.campus_per_year')
    ][this.view.scale])
    if (this.view.scale === Scale.Day) {
      return title
    }
    if (this.view.series.missing || this.view.period.start < this.view.calendar.first) {
      return title + '  ' + phrase($r('app.string.campus_days'), stats.count)
    }
    return stats.through && this.view.period.end > this.view.clock.today ?
      phrase($r('app.string.campus_through'), title, dayLabel(stats.through)) : title
  }

  @Computed
  get balance(): string {
    const last = this.view.balance
    const current = last && campusDay(last.at) === this.view.clock.today
    const title = current ? phrase($r('app.string.campus_current_power')) : phrase($r('app.string.campus_last_power'))
    if (!last) {
      return title
    }
    const day = campusDay(last.at)
    return title + '  ' + (day === this.view.clock.today || this.view.scale === Scale.Day ?
      clockAt(last.at) : dayLabel(day))
  }

  build() {
    Column({ space: 8 }) {
      PeriodPicker({ period: this.view.period, first: this.view.calendar.first, today: this.view.clock.today,
        change: (day: number) => this.view.move(day), zoom: true, expanded: this.view.expanded, enlarge: this.enlarge })
      Row({ space: 12 }) {
        Column() {
          Metric({ valueText: this.view.series.stats.total === undefined && this.view.period.start === this.view.clock.today ?
            phrase($r('app.string.campus_pending')) : units(this.view.series.stats.total), digits: 30,
            unit: this.view.series.stats.total === undefined ? '' : 'kWh' })
          Caption({ text: this.usage })
        }.layoutWeight(1)
        Column() {
          Metric({ valueText: units(this.view.balance?.kWh), digits: 30,
            unit: this.view.balance ? 'kWh' : '' })
          Caption({ text: this.balance })
        }.layoutWeight(1)
      }.width('100%')
      TrendChart({ series: this.view.series, probe: this.view.probe, tall: this.view.expanded, unit: 'kWh',
        empty: this.view.series.levels ? $r('app.string.campus_no_readings') : $r('app.string.campus_no_bills'),
        select: (sample?: Sample) => this.view.probe = sample?.at })
      if (this.view.scale === Scale.Day) {
        Text($r('app.string.campus_trend')).fontSize(13).fontColor(Palette.secondary)
      } else {
        TabSegmentButtonV2({ items: this.metrics, selectedIndex: this.view.levels ? 1 : 0,
          $selectedIndex: (index: number) => {
            this.view.levels = index === 1
            this.view.probe = undefined
          }
        }).width('100%')
        if (!this.view.levels && this.view.series.missing) {
          Text($r('app.string.campus_missing', this.view.series.missing)).fontSize(13).fontColor(Palette.secondary)
        }
      }
      if (!this.view.expanded) {
        Row({ space: 4 }) {
          Text($r('app.string.campus_see_records')).fontSize(15).fontWeight(FontWeight.Medium).fontColor(Palette.accent)
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14).fontColor([Palette.accent])
        }.height(44).onClick(() => this.records())
      }
    }.width('100%').padding({ left: 15, right: 15, top: 4, bottom: this.view.expanded ? 16 : 6 })
      .backgroundColor(Palette.surface).borderRadius(22)
  }
}

@ComponentV2
export struct RecentCard {
  @Require @Param view: PowerView
  @Event open: () => void

  build() {
    Column({ space: 12 }) {
      Row({ space: 4 }) {
        Text($r('app.string.campus_last_week')).fontSize(16)
          .fontWeight(FontWeight.Medium).fontColor(Palette.ink).layoutWeight(1)
        Text(dateRange(this.view.clock.today - 7, this.view.clock.today - 1))
          .fontColor(Palette.secondary).fontSize(12)
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(13).fontColor([Palette.secondary])
      }.width('100%')
      Row() {
        Column() {
          Metric({ valueText: units(this.view.recent.total), unit: this.view.recent.total === undefined ? '' : 'kWh' })
          Caption({ text: this.view.recent.note })
        }.layoutWeight(1)
        Row({ space: 6 }) {
          ForEach(this.view.recent.bars, (amount: number | undefined, index: number) => {
            if (amount === undefined) {
              Blank().width(10).flexGrow(0)
            } else {
              Column().height(amount === 0 ? 2 : Math.max(4, 51 * amount / this.view.recent.peak)).width(10)
                .borderRadius(5).backgroundColor(index === 6 ? Palette.accent : Palette.tint)
            }
          }, (value: number | undefined, index: number) => index + '/' + value)
        }.alignItems(VerticalAlign.Bottom).height(51)
      }.width('100%')
    }.width('100%').backgroundColor(Palette.surface).borderRadius(22).padding(16)
    .onClick(() => this.open()).accessibilityGroup(true)
  }
}
