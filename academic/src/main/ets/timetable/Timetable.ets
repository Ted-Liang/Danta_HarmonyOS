import { Day, weekday } from 'core'
import { Semester, teachingDay, weekNumber } from '../semester/Semester'
import { Course } from './Course'
import { Lesson, lessonsOn } from './Lesson'

export interface ScheduleData {
  academicId?: number
  courses: Course[]
  updated: number
}

export class Timetable {
  readonly term: Semester
  readonly courses: Course[]
  readonly updated?: number

  constructor(term: Semester, school: ScheduleData | undefined, manual: Course[]) {
    this.term = term
    this.updated = school?.updated
    this.courses = (school?.courses ?? []).concat(manual)
  }

  day(date: Day): Lesson[] {
    const week = weekNumber(this.term, date)
    const day = weekday(date)
    return lessonsOn(date, this.courses.filter((course: Course) =>
      course.weekday === day && course.weeks.includes(week)))
  }

  week(number: number): Lesson[][] {
    const result: Lesson[][] = []
    for (let i = 1; i <= 7; i++) {
      result.push(this.day(teachingDay(this.term, number, i)))
    }
    return result
  }
}
