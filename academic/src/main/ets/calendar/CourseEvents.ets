import { dateKey, phrase } from 'core'
import { termLabel } from '../semester/Semester'
import { Timetable } from '../timetable/Timetable'
import { CalendarEvent, CalendarPlan } from './ICalendar'

export function courseCalendar(table: Timetable): CalendarPlan {
  const title = table.term.period ? phrase($r('app.string.academic_table_title'), termLabel(table.term)) :
    phrase($r('app.string.academic_table'))
  return { key: 'classes-' + table.term.id, name: 'timetable.ics', title, events: courseEvents(table), skipped: [] }
}

export function courseEvents(table: Timetable): CalendarEvent[] {
  const events: CalendarEvent[] = []
  for (let day = table.term.monday; day <= table.term.end; day++) {
    const sections = new Map<string, number>()
    for (const lesson of table.day(day)) {
      const course = lesson.course
      // 调教室或调整节次时，系统日历沿用原来的课程提醒。同一天的多段课按先后区分。
      const part = (sections.get(course.id) ?? 0) + 1
      sections.set(course.id, part)
      const key = [table.term.id, course.id, dateKey(day), String(part)].join('-')
      events.push({ uid: 'course-' + encodeURIComponent(key), title: course.name, location: course.room,
        description: course.teachers.join('、'), start: lesson.start, end: lesson.end })
    }
  }
  return events
}
