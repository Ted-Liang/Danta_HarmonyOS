import { CampusClock, campusDay, Day } from 'core'
import { Lesson } from './Lesson'
import { Timetable } from './Timetable'
import { TimetableRepository } from './TimetableRepository'

@ObservedV2
export class CurrentSchedule implements CampusClock {
  @Trace now: number = Date.now()
  private readonly repository: TimetableRepository

  constructor(repository: TimetableRepository) {
    this.repository = repository
  }

  @Computed
  get table(): Timetable | undefined {
    const term = this.repository.current
    return term ? this.repository.schedule(term).table : undefined
  }

  get today(): Day {
    return campusDay(this.now)
  }

  @Computed
  get lessons(): Lesson[] {
    return this.table?.day(this.today) ?? []
  }

  @Computed
  get next(): Lesson | undefined {
    return this.lessons.find((lesson: Lesson) => lesson.end > this.now)
  }
}
