import { AccountStore, campusDay, Day, FailureKind, phrase, Query, ServiceFailure, Student } from 'core'
import { AcademicCalendar, currentSemester, defaultSemester } from '../semester/AcademicCalendar'
import { combineTerms, Semester, semesterStarting, Term } from '../semester/Semester'
import { graduateSchedule } from './GraduateSchedule'
import { ManualCourse, ManualCourses } from './ManualCourses'
import { ScheduleData, Timetable } from './Timetable'
import { offeredTerms, semesterDirectory, undergraduateSchedule } from './UndergraduateSchedule'

export interface AcademicProfile {
  id: number
  semester: Semester
}

@ObservedV2
export class SemesterSchedule {
  readonly term: Semester
  readonly manual: ManualCourses
  private readonly school: Query<ScheduleData>

  constructor(term: Semester, manual: ManualCourses, school: Query<ScheduleData>) {
    this.term = term
    this.manual = manual
    this.school = school
  }

  @Computed
  get table(): Timetable {
    return new Timetable(this.term, this.school.value, this.manual.list(this.term.id))
  }

  save(course: ManualCourse): Promise<void> {
    return this.manual.save(this.term.id, course)
  }

  remove(id: string): Promise<void> {
    return this.manual.remove(id)
  }
}

@ObservedV2
export class TimetableRepository {
  readonly student: Student
  readonly offered: Query<Term[]>
  readonly directory: Query<AcademicCalendar>
  @Trace today: Day = campusDay()
  @Trace private dates: Semester[]
  private readonly store: AccountStore
  private readonly manual: ManualCourses
  private readonly tables = new Map<string, Query<ScheduleData>>()

  constructor(student: Student, store: AccountStore, saved: AcademicCalendar, dates: Semester[]) {
    this.student = student
    this.store = store
    this.manual = new ManualCourses(store.records)
    this.dates = dates
    this.directory = new Query<AcademicCalendar>(async () => {
      const calendar = await semesterDirectory(student)
      await store.write('academicCalendar', calendar)
      return calendar
    }, saved)
    this.offered = new Query<Term[]>(async () => {
      const choices = await offeredTerms(student)
      await store.records.write('lessonTerms', choices)
      return choices
    }, store.records.read<Term[]>('lessonTerms'))
  }

  // 个人校历决定今天的归属。校正日期只影响同一编号下的排课。
  @Computed
  get terms(): Semester[] {
    if (this.student.graduate) {
      return this.dates
    }
    return this.directory.value?.terms ?? []
  }

  choices(selected?: Term): Term[] {
    return combineTerms(this.terms, selected ? [selected, ...this.dates] : this.dates)
  }

  find(id: string): Semester | undefined {
    const term = this.terms.find((item: Semester) => item.id === id)
    const custom = this.dates.find((item: Semester) => item.id === id)
    if (term && custom) {
      return { id, period: term.period, monday: custom.monday, end: term.end }
    }
    return term ?? custom
  }

  get current(): Semester | undefined {
    const term = currentSemester(this.terms, this.today)
    const dated = term && this.find(term.id)
    return dated && dated.monday <= this.today ? dated : undefined
  }

  get initial(): Semester | undefined {
    return defaultSemester({ terms: this.terms, defaultId: this.directory.value?.defaultId }, this.today)
  }

  // 取课只需要教务编号。开学日影响排课日期，校正日期时复用同一份课。
  courses(term: Term): Query<ScheduleData> {
    let table = this.tables.get(term.id)
    if (!table) {
      const key = 'table/' + term.id
      const records = this.store.records
      table = new Query<ScheduleData>(async () => {
        const data = this.student.graduate ? await graduateSchedule(this.student) :
          await undergraduateSchedule(this.student, term)
        await records.write(key, data)
        return data
      }, records.read<ScheduleData>(key))
      this.tables.set(term.id, table)
    }
    return table
  }

  schedule(term: Semester): SemesterSchedule {
    return new SemesterSchedule(term, this.manual, this.courses(term))
  }

  get lastViewed(): string | undefined {
    return this.store.read<string>('viewedTerm')
  }

  remember(term?: Term): Promise<void> {
    return term ? this.store.write('viewedTerm', term.id) : this.store.remove('viewedTerm')
  }

  async load(selected?: Term): Promise<void> {
    if (!this.student.graduate) {
      await this.directory.refresh()
    }
    const term = selected ?? this.initial
    if (term) {
      await this.courses(term).refresh()
    }
  }

  async academicProfile(): Promise<AcademicProfile> {
    if (!this.initial) {
      await this.directory.refresh()
    }
    const term = this.initial
    if (!term) {
      throw this.directory.failure ?? new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_terms_empty')))
    }
    const table = this.courses(term)
    if (!table.value) {
      await table.refresh()
    }
    const id = table.value?.academicId
    if (!id) {
      throw table.failure ?? new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_id_error')))
    }
    return { id, semester: term }
  }

  async setStart(day: Day, term?: Term): Promise<Semester> {
    const dated = semesterStarting(day, term)
    const calendar = this.directory.value?.terms.find((item: Semester) => item.id === dated.id)
    const dates = term ? this.dates.filter((item: Semester) => item.id !== dated.id) : []
    if (calendar?.monday !== dated.monday) {
      dates.push(dated)
    }
    await this.store.write('openingDates', dates)
    this.dates = dates
    return dated
  }
}
