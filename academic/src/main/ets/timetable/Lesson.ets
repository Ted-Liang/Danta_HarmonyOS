import { atTime, Day } from 'core'
import { classLength, consecutive, Course, periods, Run } from './Course'

export interface Lesson extends Run {
  course: Course
  day: Day
  start: number
  end: number
}

class Periods {
  readonly course: Course
  readonly slots = new Set<number>()

  constructor(course: Course) {
    this.course = course
  }

  lessons(day: Day): Lesson[] {
    const order = Array.from(this.slots).sort((a: number, b: number) => a - b)
    return consecutive(order).map((run: Run): Lesson => {
      return { day, course: this.course, first: run.first, last: run.last,
        start: atTime(day, periods[run.first - 1]), end: atTime(day, periods[run.last - 1] + classLength) }
    })
  }
}

// 教务会把同一堂课拆成多行。先按当天的教学班、地点和教师收齐节次，再合并连堂。
export function lessonsOn(day: Day, courses: Course[]): Lesson[] {
  const groups = new Map<string, Periods>()
  for (const course of courses) {
    const key = JSON.stringify([course.id, course.room, ...course.teachers])
    let group = groups.get(key)
    if (!group) {
      group = new Periods(course)
      groups.set(key, group)
    }
    for (const slot of course.slots) {
      group.slots.add(slot)
    }
  }

  const lessons: Lesson[] = []
  groups.forEach((group: Periods) => lessons.push(...group.lessons(day)))
  return lessons.sort((a: Lesson, b: Lesson) => a.first - b.first || a.last - b.last)
}
