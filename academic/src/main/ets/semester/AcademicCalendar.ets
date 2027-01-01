import { dayFrom, Day, FailureKind, phrase, plainText, ServiceFailure, weekday } from 'core'
import { academicPeriod, newestFirst, regularTerm, Semester, Term } from './Semester'

interface TermData {
  id: number
  name: string
  startDate: string
  endDate: string
}

export interface AcademicCalendar {
  terms: Semester[]
  defaultId?: string
}

// 个人课表给出开学日和预选项。开课查询中的学期只有编号和名称。
export function readCalendar(html: string): AcademicCalendar {
  const source = html.match(/var\s+semesters\s*=\s*JSON\.parse\(([\s\S]*?)\);/)
  if (!source) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_calendar_error')))
  }
  const rows = JSON.parse(source[1].trim().slice(1, -1).replace(/\\"/g, '"')) as TermData[]
  const terms: Semester[] = []
  for (const row of rows) {
    const period = academicPeriod(row.name)
    if (period && row.startDate && row.endDate) {
      const start = dayFrom(row.startDate)
      const monday = weekday(start) === 7 ? start + 1 : start - weekday(start) + 1
      const end = dayFrom(row.endDate)
      if (monday <= end) {
        terms.push({ id: String(row.id), period, monday, end })
      }
    }
  }
  if (!terms.length) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_terms_empty')))
  }
  const menu = html.match(/<select\b[^>]*\bid=["']allSemesters["'][^>]*>[\s\S]*?<\/select>/i)?.[0]
  const options = menu?.match(/<option\b[^>]*>/gi) ?? []
  const selected = options.find((option: string) => /\bselected\b/i.test(option)) ?? options[0]
  return { terms: terms.sort((a: Semester, b: Semester) => b.monday - a.monday),
    defaultId: selected?.match(/\bvalue=["'](\d+)["']/i)?.[1] }
}

export function semesterOptions(html: string, source: 'lessons' | 'grades'): Term[] {
  const menu = html.match(/<select\b[^>]*\bid=["']semester["'][^>]*>[\s\S]*?<\/select>/i)
  if (!menu) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_terms_error')))
  }
  const terms: Term[] = []
  for (const option of menu[0].match(/<option\b[^>]*>[\s\S]*?<\/option>/gi) ?? []) {
    if (source === 'lessons' && !/\bname=["']semesterAssoc["']/i.test(option)) {
      continue
    }
    const id = option.match(/\bvalue=["'](\d+)["']/i)?.[1]
    const period = academicPeriod(plainText(option))
    if (id && period) {
      terms.push({ id, period })
    }
  }
  if (source === 'lessons' && !terms.length) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_terms_error')))
  }
  return terms.sort(newestFirst)
}

// 个人校历按开学日倒序排列。手动浏览寒暑假课表与自动定位教学周各自独立。
export function latestStarted(terms: Semester[], day: Day): Semester | undefined {
  return terms.find((term: Semester) => regularTerm(term) && term.monday <= day)
}

export function currentSemester(terms: Semester[], day: Day): Semester | undefined {
  const term = latestStarted(terms, day)
  return term && day <= term.end ? term : undefined
}

export function defaultSemester(calendar: AcademicCalendar, day: Day): Semester | undefined {
  const terms = calendar.terms
  return latestStarted(terms, day) ?? terms.find((term: Semester) => regularTerm(term) && term.id === calendar.defaultId) ??
    terms.find(regularTerm)
}
