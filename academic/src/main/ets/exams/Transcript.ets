import { Query } from 'core'
import { CalendarPlan } from '../calendar/ICalendar'
import { examEvents } from '../calendar/ExamEvents'
import { gradeTerms, Grade, undergraduateGrades } from '../grades/Grades'
import { Gpa, readGpa } from '../grades/Gpa'
import { Semester, Term } from '../semester/Semester'
import { AcademicProfile, TimetableRepository } from '../timetable/TimetableRepository'
import { Exam, examList, examTerm, transcriptTerms } from './Exams'

@ObservedV2
export class Transcript {
  readonly calendar: TimetableRepository
  readonly terms: Query<Term[]>
  readonly exams: Query<Exam[]>
  readonly gpa: Query<Gpa>
  @Trace term: Term
  @Trace grades: Query<Grade[]>
  private readonly scores = new Map<string, Query<Grade[]>>()
  private readonly current: Semester
  private readonly profile: AcademicProfile

  constructor(calendar: TimetableRepository, profile: AcademicProfile) {
    this.calendar = calendar
    this.profile = profile
    this.current = profile.semester
    this.term = this.current
    const student = calendar.student
    this.terms = new Query<Term[]>(() => gradeTerms(student, profile.id))
    this.exams = new Query<Exam[]>(() => examList(student, profile.id))
    this.gpa = new Query<Gpa>(() => readGpa(student, profile.id))
    this.grades = this.gradesFor(this.term)
  }

  @Computed
  get choices(): Term[] {
    return transcriptTerms(this.calendar.terms, this.terms.value ?? [], this.exams.value ?? [])
  }

  @Computed
  get arrangements(): Exam[] {
    return this.exams.value?.filter((exam: Exam) =>
      examTerm(exam, this.calendar.terms, this.current.id, this.choices) === this.term.id) ?? []
  }

  @Computed
  get plan(): CalendarPlan {
    return examEvents(this.arrangements, this.term.id)
  }

  refresh(): Promise<void[]> {
    return Promise.all([this.terms.refresh(), this.exams.refresh(), this.gpa.refresh(), this.grades.refresh()])
  }

  choose(term: Term): void {
    this.term = term
    this.grades = this.gradesFor(term)
    this.grades.refresh()
  }

  private gradesFor(term: Term): Query<Grade[]> {
    let grades = this.scores.get(term.id)
    if (!grades) {
      grades = new Query<Grade[]>(() => undergraduateGrades(this.calendar.student, this.profile.id, term))
      this.scores.set(term.id, grades)
    }
    return grades
  }
}
