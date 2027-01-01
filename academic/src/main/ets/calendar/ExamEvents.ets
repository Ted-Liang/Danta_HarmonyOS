import { phrase } from 'core'
import { Exam } from '../exams/Exams'
import { CalendarEvent, CalendarPlan } from './ICalendar'

export function examEvents(exams: Exam[], term: string): CalendarPlan {
  const events: CalendarEvent[] = []
  const skipped: string[] = []
  for (const exam of exams) {
    if (exam.start === undefined || exam.end === undefined) {
      skipped.push(exam.name)
    } else {
      events.push({ uid: 'exam-' + (exam.code || exam.name) + '-' + exam.start,
        title: phrase($r('app.string.academic_exam_title'), exam.name),
        location: exam.location, start: exam.start, end: exam.end, description: [exam.type, exam.note].join('\n').trim() })
    }
  }
  return { key: 'exams-' + term, name: 'exam.ics', title: phrase($r('app.string.academic_exam_list')), events, skipped }
}
