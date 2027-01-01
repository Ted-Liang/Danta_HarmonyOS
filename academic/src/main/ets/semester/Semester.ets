import { Day, dayOf, phrase, weekday } from 'core'

// 本科教务用学年开始的年份和学期序号标识同一学期。跨年后学年保持不变。
export enum Season {
  Autumn = 1,
  Spring,
  Summer,
  Winter
}

export interface AcademicPeriod {
  year: number
  season: Season
}

export interface Term {
  id: string
  period?: AcademicPeriod
}

export interface Semester extends Term {
  monday: Day
  end: Day
}

const seasons: Record<string, Season> = {
  '1': Season.Autumn, '一': Season.Autumn, '秋': Season.Autumn, '上': Season.Autumn,
  'autumn': Season.Autumn, 'fall': Season.Autumn,
  '2': Season.Spring, '二': Season.Spring, '春': Season.Spring, '下': Season.Spring, 'spring': Season.Spring,
  '3': Season.Summer, '三': Season.Summer, '暑': Season.Summer, '夏': Season.Summer, 'summer': Season.Summer,
  '4': Season.Winter, '四': Season.Winter, '寒': Season.Winter, '冬': Season.Winter, 'winter': Season.Winter
}

export function academicPeriod(name: string): AcademicPeriod | undefined {
  const match = name.match(/(\d{4})\s*[-~—–]\s*\d{4}\s*(?:学年)?\s*第?\s*(\d+|[一二三四秋春夏暑冬寒上下]|autumn|fall|spring|summer|winter)/i)
  if (match) {
    const season = seasons[match[2].toLowerCase()]
    if (season) {
      return { year: Number(match[1]), season }
    }
  }
  return undefined
}

function calendarYear(period: AcademicPeriod): number {
  return period.season === Season.Autumn ? period.year : period.year + 1
}

export function termLabel(term: Term, fullYear: boolean = false): string {
  const period = term.period
  if (!period) {
    return phrase($r('app.string.academic_table'))
  }
  const labels = [$r('app.string.academic_fall'), $r('app.string.academic_spring'),
    $r('app.string.academic_summer'), $r('app.string.academic_winter')]
  const start = period.year
  const year = fullYear ? start + '–' + (start + 1) : String(calendarYear(period))
  return phrase(labels[period.season - 1], year)
}

export function regularTerm(term: Term): boolean {
  return term.period?.season !== Season.Summer && term.period?.season !== Season.Winter
}

// 教务按秋、春、暑、寒编号。月份仅供目录排序和日期选择器定位，排课使用校历或用户选定的日期。
const seasonMonths = [9, 2, 7, 1]

export function pickerMonth(period: AcademicPeriod): Day {
  return dayOf(calendarYear(period), seasonMonths[period.season - 1], 1)
}

function order(term: Term): number {
  const period = term.period
  return period ? calendarYear(period) * 12 + seasonMonths[period.season - 1] : 0
}

export function newestFirst(a: Term, b: Term): number {
  return order(b) - order(a)
}

export function combineTerms(terms: Term[], extra: Term[]): Term[] {
  const unique = new Map<string, Term>()
  for (const term of extra.concat(terms)) {
    unique.set(term.id, term)
  }
  return Array.from(unique.values()).sort(newestFirst)
}

export function semesterStarting(start: Day, term?: Term): Semester {
  const monday = start - weekday(start) + 1
  return { id: term?.id ?? String(monday), period: term?.period, monday, end: monday + 20 * 7 - 1 }
}

export function weekNumber(term: Semester, date: Day): number {
  return Math.floor((date - term.monday) / 7) + 1
}

export function teachingDay(term: Semester, week: number, weekday: number): Day {
  return term.monday + (week - 1) * 7 + weekday - 1
}

export function weekCount(term: Semester): number {
  return weekNumber(term, term.end)
}
