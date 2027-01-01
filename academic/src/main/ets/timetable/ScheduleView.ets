import { Query, campusDay, Day, dateRange, weekday } from 'core'
import { Semester, Term, teachingDay, weekCount, weekNumber } from '../semester/Semester'
import { ScheduleData, Timetable } from './Timetable'
import { SemesterSchedule, TimetableRepository } from './TimetableRepository'

@ObservedV2
export class ScheduleView {
  readonly repository: TimetableRepository
  @Trace agenda: boolean = false
  @Trace private selected?: string
  @Trace private date?: Day

  constructor(repository: TimetableRepository) {
    this.repository = repository
    this.selected = repository.lastViewed
  }

  @Computed
  get term(): Term | undefined {
    if (this.selected) {
      return this.repository.find(this.selected) ??
        this.repository.offered.value?.find((item: Term) => item.id === this.selected) ?? this.repository.initial
    }
    return this.repository.initial
  }

  @Computed
  get choices(): Term[] {
    return this.repository.choices(this.term)
  }

  @Computed
  get schedule(): SemesterSchedule | undefined {
    const term = this.term && this.repository.find(this.term.id)
    return term ? this.repository.schedule(term) : undefined
  }

  @Computed
  get table(): Timetable | undefined {
    return this.schedule?.table
  }

  @Computed
  get courses(): Query<ScheduleData> | undefined {
    return this.term ? this.repository.courses(this.term) : undefined
  }

  @Computed
  get empty(): boolean {
    const data = this.courses?.value
    return data !== undefined && (this.table?.courses ?? data.courses).length === 0
  }

  @Computed
  get official(): Semester | undefined {
    const id = this.term?.id
    return this.repository.directory.value?.terms.find((term: Semester) => term.id === id)
  }

  refresh(): Promise<void> {
    return this.repository.load(this.selected ? this.term : undefined)
  }

  async setStart(day: Day): Promise<void> {
    const graduate = this.repository.student.graduate
    const term = await this.repository.setStart(day, graduate ? undefined : this.term)
    this.date = undefined
    if (graduate) {
      await this.repository.courses(term).refresh()
    }
  }

  @Computed
  get day(): Day {
    const term = this.schedule?.term
    const day = this.date ?? this.repository.today
    return term && (day < term.monday || day > term.end) ? term.monday : day
  }

  @Computed
  get week(): number {
    return this.schedule ? weekNumber(this.schedule.term, this.day) : 1
  }

  @Computed
  get monday(): Day {
    return this.day - weekday(this.day) + 1
  }

  @Computed
  get label(): string {
    return dateRange(this.monday, this.monday + 6)
  }

  @Computed
  get atPresent(): boolean {
    if (this.term?.id !== this.repository.current?.id) {
      return false
    }
    const today = this.repository.today
    return this.agenda ? this.day === today : today >= this.monday && today < this.monday + 7
  }

  async choose(term: Term): Promise<void> {
    if (this.repository.current?.id === term.id) {
      return this.today()
    }
    this.selected = term.id
    this.date = undefined
    await Promise.all([this.repository.remember(term), this.repository.courses(term).refresh()])
  }

  swipe(direction: number): void {
    if (!this.agenda) {
      this.goToWeek(this.week + direction)
      return
    }
    const term = this.schedule?.term
    const next = this.day + direction
    if (term && next >= term.monday && next <= term.end) {
      this.date = next
    }
  }

  goToWeek(week: number): void {
    const term = this.schedule?.term
    if (term && week > 0 && week <= weekCount(term)) {
      this.date = Math.min(term.end, teachingDay(term, week, weekday(this.day)))
    }
  }

  show(day: Day): void {
    this.date = day
    this.agenda = true
  }

  async today(): Promise<void> {
    this.repository.today = campusDay()
    this.date = undefined
    if (this.selected) {
      this.selected = undefined
      await this.repository.remember()
    }
  }
}
