import { StudyCalendar } from '../platform/StudyCalendar'
import { savedCalendar, savedOpeningDates } from '../upgrade/WeeklyCourses'
import { CampusHome } from 'campus'
import { common } from '@kit.AbilityKit'
import { CurrentSchedule, weekNumber, ScheduleView, TimetableRepository } from 'academic'
import { phrase, AccountStore, CampusClient, Student } from 'core'

export class School {
  readonly home: CampusHome
  readonly login: Student
  readonly store: AccountStore
  readonly calendar: StudyCalendar
  readonly timetable: TimetableRepository
  readonly schedule: ScheduleView
  readonly current: CurrentSchedule

  constructor(context: common.UIAbilityContext, login: Student, services: CampusClient) {
    this.login = login
    this.store = new AccountStore(context, 'school', login.studentId)
    this.calendar = new StudyCalendar(context, this.store)
    this.timetable = new TimetableRepository(login, this.store, savedCalendar(this.store),
      savedOpeningDates(this.store, login.graduate))
    this.current = new CurrentSchedule(this.timetable)
    this.home = new CampusHome(context, login, services, this.store, this.current)
    this.schedule = new ScheduleView(this.timetable)
  }

  get week(): number | undefined {
    const term = this.timetable.current
    return term ? weekNumber(term, this.current.today) : undefined
  }

  get summary(): string {
    if (this.current.lessons.length) {
      return phrase($r('app.string.entry_finished_today'))
    }
    if (!this.current.table?.updated) {
      return this.timetable.directory.problem || phrase($r('app.string.entry_timetable'))
    }
    return phrase($r('app.string.entry_no_lessons'))
  }

  resume(): void {
    this.current.now = Date.now()
    if (this.timetable.today !== this.current.today) {
      this.timetable.today = this.current.today
      this.timetable.load()
      this.home.refresh()
    }
  }
}
