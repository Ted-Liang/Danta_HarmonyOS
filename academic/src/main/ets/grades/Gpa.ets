import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, FailureKind, fieldValue, readJson, ServiceFailure, Student } from 'core'
import { tablePage } from '../timetable/UndergraduateSchedule'

interface RankRow {
  code: string
  gpa?: number
  credit?: number
  ranking?: number
  grade?: string
  major?: string
  department?: string
}

interface Ranking {
  data: RankRow[]
}

export interface RankEntry {
  mine: boolean
  major: string
  points?: number
  credits?: number
  place?: number
  percentile: string
}

export class Standings {
  readonly rows: RankEntry[]
  readonly count: number
  readonly mine?: RankEntry

  constructor(students: RankRow[], own: RankRow | undefined, withinMajor: boolean) {
    this.count = students.filter((row: RankRow) => (row.ranking ?? 0) > 0).length
    let place = 0
    this.rows = students.map((row: RankRow, index: number): RankEntry => {
      if (index === 0 || students[index - 1].ranking !== row.ranking) {
        place = index + 1
      }
      const ranked = index < this.count
      return {
        mine: row === own, major: row.major ?? '', points: row.gpa, credits: row.credit,
        place: ranked ? (withinMajor ? place : row.ranking) : undefined,
        percentile: ranked ? (100 * place / this.count).toFixed(2) + '%' : '—'
      }
    })
    this.mine = this.rows.find((row: RankEntry) => row.mine)
  }
}

export interface Gpa {
  classYear?: string
  department?: string
  overall: Standings
  withinMajor?: Standings
}

// 学号只用来标记本人。院系沿用教务名次，专业内按并列顺序计算。
export function leaderboard(rows: RankRow[], studentId: string): Gpa {
  const own = rows.find((row: RankRow) => String(row.code) === studentId)
  const students = rows.slice().sort((a: RankRow, b: RankRow) =>
    (a.ranking || Number.MAX_SAFE_INTEGER) - (b.ranking || Number.MAX_SAFE_INTEGER))
  const major = own?.major
  return {
    classYear: own?.grade ?? rows[0]?.grade, department: own?.department ?? rows[0]?.department,
    overall: new Standings(students, own, false),
    withinMajor: major ? new Standings(students.filter((row: RankRow) => row.major === major), own, true) : undefined
  }
}

export async function readGpa(student: Student, id: number): Promise<Gpa> {
  const base = 'https://fdjwgl.fudan.edu.cn/student/for-std/grade/my-gpa/'
  const form = await student.query(phrase($r('app.string.academic_gpa_query')),
    new rcp.Request(base + 'search-index/' + id), tablePage)
  const html = form.toString() ?? ''
  const grade = fieldValue(html, 'grade')
  const department = fieldValue(html, 'departmentAssoc')
  if (!grade || !department) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_gpa_unavailable')))
  }
  const query = 'studentAssoc=' + id + '&grade=' + encodeURIComponent(grade) +
    '&departmentAssoc=' + encodeURIComponent(department) + '&majorAssoc='
  const response = await student.query(phrase($r('app.string.academic_gpa_rank')),
    new rcp.Request(base + 'search?' + query), tablePage)
  const rows = readJson<Ranking>(response).data
  if (!Array.isArray(rows)) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_gpa_unavailable')))
  }
  return leaderboard(rows, student.studentId)
}
