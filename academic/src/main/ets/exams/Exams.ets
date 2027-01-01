import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, atTime, campusDay, CampusClient, dateOf, Day, dayOf, FailureKind, plainText, ServiceFailure } from 'core'
import { academicPeriod, AcademicPeriod, combineTerms, regularTerm, Semester, Term } from '../semester/Semester'
import { currentSemester, latestStarted } from '../semester/AcademicCalendar'
import { tablePage } from '../timetable/UndergraduateSchedule'

export interface Exam {
  code: string
  name: string
  type: string
  location: string
  note: string
  period?: AcademicPeriod
  finished?: boolean
  date?: Day
  time: string
  start?: number
  end?: number
}

export class ExamGroups {
  readonly upcoming: Exam[] = []
  readonly finished: Exam[] = []

  constructor(exams: Exam[], now: number) {
    const today = campusDay(now)
    for (const exam of exams) {
      const ended = exam.end !== undefined ? exam.end <= now : exam.date !== undefined && exam.date < today
      if (exam.finished || ended) {
        this.finished.push(exam)
      } else {
        this.upcoming.push(exam)
      }
    }
    this.finished.reverse()
  }
}

function spans(cell: string): string[] {
  return (cell.match(/<span\b[^>]*>[\s\S]*?<\/span>/gi) ?? []).map(plainText)
}

function examRow(cells: string[]): Exam {
  // 教务有两种表格，旧表把时间和考场合在第一栏，新表将考场分了出来。
  const legacy = /\bclass=["'][^"']*\btime\b/.test(cells[0])
  const course = cells[legacy ? 1 : 0]
  const labels = spans(course)
  const venue = spans(cells[legacy ? 0 : 2])
  const when = cells[legacy ? 0 : 1].match(/<div[^>]*\bclass=["'][^"']*\btime\b[^>]*>([\s\S]*?)<\/div>/i)
  const text = plainText(when?.[1] ?? '')
  const type = plainText(course.match(/<span[^>]*\btag-span\b[^>]*>([\s\S]*?)<\/span>/i)?.[1] ?? '')
  const category = labels[2]?.match(/^（(.+)）$/)?.[1] ?? ''
  const day = text.match(/^(\d{4})[-/.年](\d{1,2})[-/.月](\d{1,2})日?(?!\d)/)
  const exam: Exam = {
    code: labels[1] ?? '', name: labels[0] || plainText(course), type: [type, category].join(' ').trim(),
    note: plainText(cells[legacy ? 2 : 3]), location: venue[2] || venue.join(' '), time: text
  }
  if (!day) {
    exam.period = academicPeriod(text)
    return exam
  }
  const date = dayOf(Number(day[1]), Number(day[2]), Number(day[3]))
  const parsed = dateOf(date)
  if (parsed.getUTCMonth() === Number(day[2]) - 1 && parsed.getUTCDate() === Number(day[3])) {
    exam.date = date
    exam.time = text.slice(day[0].length).trim()
    const range = exam.time.match(/([01]?\d|2[0-3])[:：]([0-5]\d)(?::\d{2})?\s*[-~～—–至－]\s*([01]?\d|2[0-3])[:：]([0-5]\d)/)
    if (range) {
      const from = Number(range[1]) * 60 + Number(range[2])
      const to = Number(range[3]) * 60 + Number(range[4])
      if (to > from) {
        exam.start = atTime(exam.date, from)
        exam.end = atTime(exam.date, to)
      }
    }
  }
  return exam
}

export function readExams(html: string): Exam[] {
  const table = html.match(/<table\b[^>]*\bexam-table\b[^>]*>[\s\S]*?<\/table>/i)
  if (!table) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_exam_error')))
  }
  const result: Exam[] = []
  for (const row of table[0].match(/<tr\b[^>]*>[\s\S]*?<\/tr>/gi) ?? []) {
    const cells = row.match(/<td\b[^>]*>[\s\S]*?<\/td>/gi)
    if (cells && cells.length >= 4 && !row.includes('tr-empty')) {
      const exam = examRow(cells)
      exam.finished = /\bdata-finished=["']true["']/.test(row)
      result.push(exam)
    }
  }
  return result.sort((a: Exam, b: Exam) => (a.date ?? Number.MAX_SAFE_INTEGER) - (b.date ?? Number.MAX_SAFE_INTEGER) ||
    (a.start ?? Number.MAX_SAFE_INTEGER) - (b.start ?? Number.MAX_SAFE_INTEGER))
}

export async function examList(client: CampusClient, id: number): Promise<Exam[]> {
  const url = 'https://fdjwgl.fudan.edu.cn/student/for-std/exam-arrange/info/' + id
  const response = await client.query(phrase($r('app.string.academic_exam_list')), new rcp.Request(url), tablePage)
  return readExams(response.toString() ?? '')
}

// 短学期以成绩单或实际考试为准，校历中的假期不单列。
export function transcriptTerms(calendar: Semester[], reported: Term[], exams: Exam[]): Term[] {
  const terms = calendar.filter((term: Semester) => regularTerm(term) ||
    exams.some((exam: Exam) => examTerm(exam, calendar) === term.id))
  return combineTerms(terms, reported)
}

export function examTerm(exam: Exam, semesters: Semester[], current?: string, terms: Term[] = semesters): string | undefined {
  const period = exam.period
  if (period) {
    return terms.find((term: Term) => term.period?.year === period.year && term.period?.season === period.season)?.id
  }
  const date = exam.date
  if (date === undefined) {
    return current
  }
  return currentSemester(semesters, date)?.id ??
    semesters.find((term: Semester) => term.monday <= date && date <= term.end)?.id ?? latestStarted(semesters, date)?.id
}
