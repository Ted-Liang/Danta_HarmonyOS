import { atTime, Day } from 'core'
import { monthStart, Period, Scale } from './Period'

export interface Tick {
  x: number
  index: number
}

export interface Sample {
  x: number
  at: number
  value?: number
  days?: number
}

export interface IntervalValue {
  at?: number
  value?: number
  days?: number
}

export class TrendSeries {
  readonly samples: Sample[] = []
  readonly ticks: Tick[] = []
  readonly levels: boolean
  readonly scale: Scale

  constructor(period: Period, levels: boolean) {
    this.scale = period.scale
    this.levels = levels
    if (this.scale === Scale.Day) {
      for (let hour = 0; hour <= 24; hour += 6) {
        this.ticks.push({ x: hour / 24, index: hour })
      }
    }
  }

  protected intervals(period: Period, read: (start: Day, end: Day) => IntervalValue): void {
    const monthly = period.scale >= Scale.HalfYear
    const count = monthly ? (period.scale === Scale.Year ? 12 : 6) : period.end - period.start
    for (let i = 0; i < count; i++) {
      const day = monthly ? monthStart(period.start, i) : period.start + i
      const part = read(day, monthly ? monthStart(day, 1) : day + 1)
      const x = i / (count - 1)
      this.samples.push({ x, at: part.at ?? atTime(day, 0), value: part.value, days: part.days })
      const tick = monthly ? count === 6 || i % 2 === 0 :
        period.scale === Scale.Week || [0, 6, 13, 20, count - 1].includes(i)
      if (tick) {
        this.ticks.push({ x, index: i })
      }
    }
  }

  nearest(x: number): Sample | undefined {
    let selected: Sample | undefined
    for (const sample of this.samples) {
      if (sample.value !== undefined && (!selected || Math.abs(x - sample.x) < Math.abs(x - selected.x))) {
        selected = sample
      }
    }
    return selected
  }
}
