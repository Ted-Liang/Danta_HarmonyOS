import { HdsNavDestination } from '@kit.UIDesignKit'
import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { phrase, clockAt, Day, dayLabel } from 'core'
import { LoadNotice, pageTitle, Palette, SettingsRow } from 'design'
import { PowerPoint } from './Electricity'
import { PeriodPicker } from '../trends/PeriodPicker'
import { Period, Scale } from '../trends/Period'
import { units } from './PowerSeries'
import { RecordsTarget } from './PowerView'

interface RecordRow {
  day: Day
  at?: number
  label: string
  amount: string
}

@ComponentV2
export struct PowerRecords {
  @Require @Param target: RecordsTarget
  @Event close: () => void
  private readonly view = this.target.view
  @Local private date: Day = this.view.day
  @Local private levels: boolean = !this.target.recent && this.view.series.levels
  private readonly list = new Scroller()
  private readonly items = new SegmentButtonV2Items([
    { text: $r('app.string.campus_daily') },
    { text: $r('app.string.campus_readings') }
  ])

  @Computed
  get month(): Period {
    return new Period(this.date, Scale.Month)
  }

  @Computed
  get rows(): RecordRow[] {
    const today = this.view.clock.today
    const calendar = this.view.calendar
    const from = this.target.recent ? today - 7 : Math.max(this.month.start, calendar.first)
    const last = this.target.recent ? today - 1 : Math.min(this.month.end - 1, today)
    const result: RecordRow[] = []
    for (let day = last; day >= from; day--) {
      if (this.levels) {
        const readings = calendar.readings.get(day) ?? []
        readings.slice().reverse().forEach((point: PowerPoint) => {
          result.push({ day, at: point.at, label: dayLabel(day) + '  ' + clockAt(point.at),
            amount: units(point.kWh) + ' kWh' })
        })
      } else {
        const kWh = calendar.daily.get(day)
        const amount = kWh === undefined ?
          (day === today ? phrase($r('app.string.campus_pending')) : phrase($r('app.string.campus_no_data'))) : units(kWh) + ' kWh'
        result.push({ day, label: dayLabel(day), amount })
      }
    }
    return result
  }

  build() {
    HdsNavDestination() {
      List({ scroller: this.list }) {
        if (!this.target.recent) {
          ListItem() {
            Column() {
              TabSegmentButtonV2({ items: this.items, selectedIndex: this.levels ? 1 : 0,
                $selectedIndex: (i: number) => this.levels = i === 1 }).width('100%')
              PeriodPicker({ period: this.month, first: this.view.calendar.first, today: this.view.clock.today,
                change: (day: Day) => this.date = day })
            }
          }
        }
        if (this.rows.length) {
          ListItemGroup() {
            ForEach(this.rows, (item: RecordRow) => {
              SettingsRow({ label: item.label, valueText: item.amount, onPress: () => {
                this.view.detail(item.day, item.at)
                this.close()
              } })
            })
          }.borderRadius(20).clip(true)
            .divider({ strokeWidth: 0.5, startMargin: 16, endMargin: 16, color: Palette.separator })
        } else {
          ListItem() {
            LoadNotice({ text: $r('app.string.campus_empty_month') })
          }
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentStartOffset(8).width('100%').height('100%').padding({ left: 16, right: 16 })
        .contentEndOffset(26)
    }.titleBar(pageTitle({ title: { mainTitle: this.target.recent ?
      $r('app.string.campus_last_week') : $r('app.string.campus_records') } }))
    .bindToScrollable([this.list]).backgroundColor(Palette.background)
  }
}
