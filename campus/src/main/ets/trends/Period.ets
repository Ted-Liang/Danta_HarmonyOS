import { phrase, dateOf, dateRange, Day, dayLabel, dayName, dayOf, weekday } from 'core'

export enum Scale {
  Day,
  Week,
  Month,
  HalfYear,
  Year
}

export function monthStart(day: Day, offset: number = 0): Day {
  const date = dateOf(day)
  return dayOf(date.getUTCFullYear(), date.getUTCMonth() + 1 + offset, 1)
}

export function fullDate(day: Day): string {
  return phrase($r('app.string.core_full_date'), dateOf(day).getUTCFullYear(), dayLabel(day))
}

// 起日包含在区间内，终点是下一段的第一天。账单和图表共用这两个日期。
export class Period {
  readonly start: Day
  readonly end: Day
  readonly scale: Scale

  constructor(day: Day, scale: Scale) {
    this.scale = scale
    if (scale === Scale.Day) {
      this.start = day
      this.end = day + 1
    } else if (scale === Scale.Week) {
      this.start = day + 1 - weekday(day)
      this.end = this.start + 7
    } else {
      const months = scale === Scale.Month ? 1 : scale === Scale.HalfYear ? 6 : 12
      this.start = monthStart(day, -(dateOf(day).getUTCMonth() % months))
      this.end = monthStart(this.start, months)
    }
  }

  title(today: Day): string {
    const date = dateOf(this.start)
    const year = date.getUTCFullYear()
    const month = date.getUTCMonth() + 1
    const thisYear = year === dateOf(today).getUTCFullYear()
    switch (this.scale) {
      case Scale.Day:
        return (thisYear ? dayLabel(this.start) : fullDate(this.start)) + ' ' + dayName(this.start)
      case Scale.Week:
        if (thisYear || (this.start <= today && today < this.end)) {
          return dateRange(this.start, this.end - 1)
        }
        return phrase($r('app.string.core_dates'), fullDate(this.start), dayLabel(this.end - 1))
      case Scale.Month:
        return phrase($r('app.string.campus_month_year'), year, month)
      case Scale.HalfYear:
        return phrase(month === 1 ? $r('app.string.campus_first_half') : $r('app.string.campus_second_half'), year)
      case Scale.Year:
        return phrase($r('app.string.core_year'), year)
    }
  }
}
