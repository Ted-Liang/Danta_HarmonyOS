import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, readJson, ServiceFailure } from 'core'
import { semesterOptions } from '../semester/AcademicCalendar'
import { Term } from '../semester/Semester'
import { tablePage } from '../timetable/UndergraduateSchedule'

const sheet = 'https://fdjwgl.fudan.edu.cn/student/for-std/grade/sheet/'

export interface Grade {
  name: string
  category: string
  mark: string
  points?: number
  credits?: number
}

interface GradeData {
  courseName?: string
  courseNameEn?: string
  courseCode?: string
  courseModuleTypeName?: string
  courseType?: string
  gaGrade?: string
  gp?: number
  credits?: number
}

interface Results {
  semesterId2studentGrades: Record<string, GradeData[]>
}

export async function gradeTerms(client: CampusClient, id: number): Promise<Term[]> {
  const response = await client.query(phrase($r('app.string.academic_grade_term')),
    new rcp.Request(sheet + 'semester-index/' + id), tablePage)
  return semesterOptions(response.toString() ?? '', 'grades')
}

export async function undergraduateGrades(client: CampusClient, id: number, term: Term): Promise<Grade[]> {
  const url = sheet + 'info/' + id + '?semester=' + term.id
  const results = readJson<Results>(await client.query(phrase($r('app.string.academic_grades')),
    new rcp.Request(url), tablePage))
  if (!results.semesterId2studentGrades) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_grade_error')))
  }
  const rows = results.semesterId2studentGrades[term.id] ?? []
  return rows.map((row: GradeData): Grade => ({
    name: row.courseName || row.courseNameEn || row.courseCode || '',
    category: row.courseModuleTypeName || row.courseType || '',
    mark: row.gaGrade || phrase($r('app.string.academic_pending')), points: row.gp, credits: row.credits
  }))
}

interface GraduateGrade {
  KCMC: string
  KCLBMC: string
  CJ: string
  JDZ?: number
}

interface Transcript {
  rows: GraduateGrade[]
}

interface GraduateData {
  jdjscjcx: Transcript
}

interface GraduateResults {
  datas: GraduateData
}

export async function graduateGrades(client: CampusClient): Promise<Grade[]> {
  const base = 'https://yzsfwapp.fudan.edu.cn/gsapp/sys/wdcjapp/'
  const request = new rcp.Request(base + 'modules/xscjcx/jdjscjcx.do')
  const response = await client.query(phrase($r('app.string.academic_grad_grades')), request, base + '*default/index.do')
  const rows = readJson<GraduateResults>(response).datas?.jdjscjcx?.rows
  if (!rows) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_grad_error')))
  }
  return rows.map((row: GraduateGrade): Grade => ({
    name: row.KCMC, category: row.KCLBMC, mark: row.CJ || phrase($r('app.string.academic_pending')), points: row.JDZ
  }))
}
