import { atTime, campusDay, Day } from 'core'
import { PowerPoint } from './Electricity'
import { PowerData } from './ElectricityHistory'
import { Period, Scale } from '../trends/Period'
import { IntervalValue, TrendSeries } from '../trends/TrendSeries'

export function units(value?: number): string {
  return value === undefined ? '—' : String(Math.round(value * 1000) / 1000)
}

export class PowerCalendar {
  readonly first: Day
  readonly daily = new Map<Day, number>()
  readonly readings = new Map<Day, PowerPoint[]>()

  constructor(data: PowerData, today: Day) {
    this.first = Math.min(data.daily.length ? campusDay(data.daily[0].at) : today,
      data.readings.length ? campusDay(data.readings[0].at) : today)
    for (const bill of data.daily) {
      this.daily.set(campusDay(bill.at), bill.kWh)
    }
    for (const sample of data.readings) {
      const day = campusDay(sample.at)
      const values = this.readings.get(day) ?? []
      values.push(sample)
      this.readings.set(day, values)
    }
  }
}

export class Consumption {
  readonly count: number
  readonly total?: number
  readonly through?: Day
  readonly last?: PowerPoint

  constructor(calendar: PowerCalendar, start: Day, end: Day) {
    let sum = 0
    let count = 0
    for (let day = start; day < end; day++) {
      const bill = calendar.daily.get(day)
      if (bill !== undefined) {
        sum += Math.round(bill * 1000)
        count++
        this.through = day
      }
      const readings = calendar.readings.get(day)
      if (readings) {
        this.last = readings[readings.length - 1]
      }
    }
    this.count = count
    this.total = count ? sum / 1000 : undefined
  }
}

export class PowerSeries extends TrendSeries {
  readonly stats: Consumption
  readonly missing: number
  constructor(calendar: PowerCalendar, period: Period, today: Day, levels: boolean) {
    super(period, period.scale === Scale.Day || levels)
    const start = period.start
    const end = period.end
    this.stats = new Consumption(calendar, start, end)
    // 当天尚待结算，存档开始前的日期也不计入缺失。
    const expected = Math.min(today, end) - Math.max(start, calendar.first)
    this.missing = Math.max(0, expected - this.stats.count)
    if (period.scale === Scale.Day) {
      for (const p of calendar.readings.get(start) ?? []) {
        this.samples.push({ at: p.at, value: p.kWh, x: (p.at - atTime(start, 0)) / 86400000 })
      }
      return
    }
    this.intervals(period, (day: Day, until: Day): IntervalValue => {
      const part = new Consumption(calendar, day, until)
      const partial = period.scale >= Scale.HalfYear && !levels && part.count < Math.min(today, until) - day
      return { at: levels ? part.last?.at : undefined, value: levels ? part.last?.kWh : part.total,
        days: partial ? part.count : undefined }
    })
  }
}

export class RecentUsage {
  readonly total?: number
  readonly note: Resource
  readonly bars: (number | undefined)[] = []
  readonly peak: number

  constructor(calendar: PowerCalendar, today: Day) {
    const recent = new Consumption(calendar, today - 7, today)
    const previous = new Consumption(calendar, today - 14, today - 7)
    this.total = recent.total
    if (recent.count === 7 && previous.count === 7) {
      const diff = (recent.total ?? 0) - (previous.total ?? 0)
      this.note = diff === 0 ? $r('app.string.campus_same') :
        diff > 0 ? $r('app.string.campus_more', units(diff)) : $r('app.string.campus_less', units(-diff))
    } else {
      this.note = $r('app.string.campus_recorded', recent.count)
    }
    let peak = 0
    for (let day = today - 7; day < today; day++) {
      const amount = calendar.daily.get(day)
      this.bars.push(amount)
      if (amount !== undefined) {
        peak = Math.max(peak, amount)
      }
    }
    this.peak = peak
  }
}
