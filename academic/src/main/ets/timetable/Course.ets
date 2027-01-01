import { phrase, Run } from 'core'
export { periods, classLength, classHours, Run, consecutive, sequence, ranges } from 'core'

export interface Course {
  id: string
  name: string
  code: string
  teachers: string[]
  room: string
  weekday: number
  weeks: number[]
  slots: number[]
  manual: boolean
}

export function roomLabel(course: Course): string {
  return course.manual || course.room ? course.room : phrase($r('app.string.academic_no_room'))
}

export function slotName(period: Run): string {
  return period.first === period.last ? phrase($r('app.string.academic_lesson'), period.first) :
    phrase($r('app.string.academic_span'), period.first, period.last)
}
