import { consecutive, sequence } from 'core'
import { teachingDay } from '../semester/Semester'
import { Meeting } from './ManualCourses'
import { Timetable } from './Timetable'

export interface Conflict extends Meeting {
  name: string
  room: string
  weeks: number[]
}

// 先按那一天实际排出的课计算交集。同一门课在不同周可能连堂，也可能只上一节。
export function conflicts(table: Timetable, weeks: number[], times: Meeting[], editing?: string): Conflict[] {
  const found = new Map<string, Conflict>()
  for (const time of meetings(times)) {
    for (const week of weeks) {
      const day = teachingDay(table.term, week, time.weekday)
      for (const lesson of table.day(day)) {
        const course = lesson.course
        const first = Math.max(time.first, lesson.first)
        const last = Math.min(time.last, lesson.last)
        if (first > last || (course.manual && course.id === editing)) {
          continue
        }
        const key = JSON.stringify([course.id, course.room, time.weekday, first, last])
        const match = found.get(key)
        if (match) {
          match.weeks.push(week)
        } else {
          found.set(key, { name: course.name, room: course.room, weekday: time.weekday, first, last, weeks: [week] })
        }
      }
    }
  }
  return Array.from(found.values())
}

function meetings(times: Meeting[]): Meeting[] {
  const days = new Map<number, Set<number>>()
  for (const time of times) {
    const periods = days.get(time.weekday) ?? new Set<number>()
    sequence(time.first, time.last).forEach((slot: number) => periods.add(slot))
    days.set(time.weekday, periods)
  }
  const result: Meeting[] = []
  days.forEach((periods: Set<number>, weekday: number) => {
    for (const run of consecutive(Array.from(periods).sort((a: number, b: number) => a - b))) {
      result.push({ weekday, first: run.first, last: run.last })
    }
  })
  return result
}
