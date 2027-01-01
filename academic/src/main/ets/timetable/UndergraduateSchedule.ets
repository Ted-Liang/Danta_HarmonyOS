import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, readJson, ServiceFailure } from 'core'
import { ScheduleData } from './Timetable'
import { Term } from '../semester/Semester'
import { AcademicCalendar, readCalendar, semesterOptions } from '../semester/AcademicCalendar'
import { Course, periods, sequence } from './Course'

export const tablePage = 'https://fdjwgl.fudan.edu.cn/student/for-std/course-table'

interface Activity {
  lessonId: number
  lessonCode: string
  courseName: string
  teachers: string[]
  room?: string
  weekday: number
  weekIndexes: number[]
  startUnit: number
  endUnit: number
}

interface Table {
  id: number
  activities: Activity[]
}

interface CourseTable {
  studentTableVms: Table[]
}

export async function semesterDirectory(client: CampusClient): Promise<AcademicCalendar> {
  const response = await client.query(phrase($r('app.string.academic_terms')), new rcp.Request(tablePage))
  return readCalendar(response.toString() ?? '')
}

export async function offeredTerms(client: CampusClient): Promise<Term[]> {
  const page = 'https://fdjwgl.fudan.edu.cn/student/for-all/lesson-search'
  const response = await client.query(phrase($r('app.string.academic_course_terms')), new rcp.Request(page), tablePage)
  return semesterOptions(response.toString() ?? '', 'lessons')
}

export function undergraduateCourses(table: CourseTable): Course[] {
  const activities = table.studentTableVms?.[0]?.activities
  if (!activities) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_table_error')))
  }
  return activities.map((row: Activity): Course => {
    if (row.startUnit < 1 || row.endUnit > periods.length || row.endUnit < row.startUnit) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_new_period'), row.courseName))
    }
    // 本科教务从周日开始计周，日程把它放在上一周的最后一天。
    const weeks = row.weekday === 7 ? row.weekIndexes.map((week: number) => week - 1) : row.weekIndexes
    return { id: String(row.lessonId), name: row.courseName, code: row.lessonCode, teachers: row.teachers,
      room: row.room?.trim() ?? '', weekday: row.weekday, weeks, slots: sequence(row.startUnit, row.endUnit), manual: false }
  })
}

export async function undergraduateSchedule(client: CampusClient, term: Term): Promise<ScheduleData> {
  const path = tablePage + '/semester/' + term.id + '/print-data'
  const response = await client.query(phrase($r('app.string.academic_undergrad_table')), new rcp.Request(path), tablePage)
  const table = readJson<CourseTable>(response)
  const courses = undergraduateCourses(table)
  return { courses, academicId: table.studentTableVms[0].id, updated: Date.now() }
}
