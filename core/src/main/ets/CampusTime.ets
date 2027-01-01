import { phrase } from './Strings'

// 一天用从 1970-01-01 起的自然日序号表示。校历按上海时间换日，和设备所在时区无关。
export type Day = number

const minute = 60000
const lengthOfDay = 1440 * minute
const shanghai = 480 * minute

export function campusDay(instant: number = Date.now()): Day {
  return Math.floor((instant + shanghai) / lengthOfDay)
}

export function atTime(day: Day, minutes: number): number {
  return day * lengthOfDay + minutes * minute - shanghai
}

export function dayOf(year: number, month: number, date: number): Day {
  return Date.UTC(year, month - 1, date) / lengthOfDay
}

export function dayFrom(value: string): Day {
  return Date.parse(value.slice(0, 10)) / lengthOfDay
}

export function dateOf(day: Day): Date {
  return new Date(day * lengthOfDay)
}

export function dateKey(day: Day): string {
  return dateOf(day).toISOString().slice(0, 10)
}

export function dayLabel(day: Day): string {
  const date = dateOf(day)
  return phrase($r('app.string.core_date'), date.getUTCMonth() + 1, date.getUTCDate())
}

export function dateRange(start: Day, end: Day): string {
  if (start === end) {
    return dayLabel(start)
  }
  const first = dateOf(start)
  const last = dateOf(end)
  const to = first.getUTCMonth() === last.getUTCMonth() && first.getUTCFullYear() === last.getUTCFullYear()
    ? phrase($r('app.string.core_day'), last.getUTCDate()) : dayLabel(end)
  return phrase($r('app.string.core_dates'), dayLabel(start), to)
}

export function weekday(day: Day): number {
  return dateOf(day).getUTCDay() || 7
}

export function dayName(day: Day): string {
  return weekdayName(weekday(day))
}

export function weekdayName(index: number, compact: boolean = false): string {
  const labels = compact ? $r('app.string.core_days') : $r('app.string.core_weekdays')
  return phrase(labels).split(' ')[index - 1]
}

export function clockText(minutes: number): string {
  return String(Math.floor(minutes / 60)).padStart(2, '0') + ':' + String(minutes % 60).padStart(2, '0')
}

export function clockAt(instant: number): string {
  return new Date(instant + shanghai).toISOString().slice(11, 16)
}

export function pickerDate(day: Day): Date {
  const date = dateOf(day)
  return new Date(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
}

export function pickedDay(date: Date): Day {
  return dayOf(date.getFullYear(), date.getMonth() + 1, date.getDate())
}

export const periods = [480, 535, 595, 650, 705, 810, 865, 925, 980, 1035, 1110, 1165, 1220, 1275, 1330]
export const classLength = 45

export function classHours(first: number, last: number): string {
  return clockText(periods[first - 1]) + '–' + clockText(periods[last - 1] + classLength)
}

export interface CampusClock {
  readonly now: number
  readonly today: Day
}
