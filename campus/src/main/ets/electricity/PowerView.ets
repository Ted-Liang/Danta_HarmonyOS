import { CampusClock, campusDay, Day } from 'core'
import { PowerPoint } from './Electricity'
import { RoomLog } from './PowerAccount'
import { Period, Scale } from '../trends/Period'
import { PowerCalendar, PowerSeries, RecentUsage } from './PowerSeries'
import { Sample } from '../trends/TrendSeries'

@ObservedV2
export class PowerView {
  readonly log: RoomLog
  readonly clock: CampusClock
  @Trace private selected?: Day
  @Trace scale: Scale = Scale.Month
  @Trace levels: boolean = false
  @Trace probe?: number
  @Trace expanded: boolean = false

  constructor(log: RoomLog, clock: CampusClock) {
    this.log = log
    this.clock = clock
  }

  // 学校按天结算。月初打开用电图时展示最近一笔账单所在的月份。
  @Computed
  get day(): Day {
    if (this.selected !== undefined) {
      return this.selected
    }
    const bills = this.log.records.value?.daily
    if (this.scale !== Scale.Day && !this.levels && bills?.length) {
      return campusDay(bills[bills.length - 1].at)
    }
    return this.clock.today
  }

  @Computed
  get balance(): PowerPoint | undefined {
    const readings = this.log.records.value?.readings
    return this.selected === undefined && readings?.length ? readings[readings.length - 1] : this.series.stats.last
  }

  @Computed
  get calendar(): PowerCalendar {
    return new PowerCalendar(this.log.records.value ?? { daily: [], readings: [] }, this.clock.today)
  }

  @Computed
  get period(): Period {
    return new Period(this.day, this.scale)
  }

  @Computed
  get series(): PowerSeries {
    return new PowerSeries(this.calendar, this.period, this.clock.today, this.levels)
  }

  @Computed
  get recent(): RecentUsage {
    return new RecentUsage(this.calendar, this.clock.today)
  }

  rescale(scale: Scale): void {
    const picked = this.series.samples.find((sample: Sample) => sample.at === this.probe)
    if (picked) {
      this.selected = Math.max(this.calendar.first, campusDay(picked.at))
    }
    this.scale = scale
    this.probe = undefined
  }

  move(day: Day): void {
    this.selected = day
    this.probe = undefined
  }

  detail(day: Day, at?: number): void {
    this.selected = day
    this.scale = Scale.Day
    this.probe = at
  }
}

export interface RecordsTarget {
  view: PowerView
  recent: boolean
}
