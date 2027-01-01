import { AcademicCalendar, ManualCourse, ManualCourses, Meeting, Season, Semester, semesterStarting } from 'academic'
import { AccountStore, consecutive, dayFrom } from 'core'
import { LegacyPreferences } from './LegacyPreferences'

interface CourseTime {
  weekDay: number
  slot: number
}

interface PreviousCourse {
  courseName: string
  courseId?: string
  roomName?: string
  teacherNames?: string[]
  availableWeeks: number[]
  times: CourseTime[]
}

// Flutter 从零记录星期和节次，教学周从一开始。
function weeklyCourse(item: PreviousCourse, index: number): ManualCourse {
  const times: Meeting[] = []
  for (let day = 0; day < 7; day++) {
    const slots = item.times.filter((time: CourseTime) => time.weekDay === day)
      .map((time: CourseTime) => time.slot + 1).sort((a: number, b: number) => a - b)
    for (const run of consecutive(slots)) {
      times.push({ weekday: day + 1, first: run.first, last: run.last })
    }
  }
  return { id: 'weekly-' + index, name: item.courseName, room: item.roomName ?? '',
    code: item.courseId, teachers: item.teacherNames, weeks: item.availableWeeks, times }
}

export async function importTimetable(source: LegacyPreferences, store: AccountStore, graduate: boolean): Promise<void> {
  const courses = source.json<PreviousCourse[]>('new_courses') ?? []
  for (let index = 0; index < courses.length; index++) {
    await ManualCourses.importWeekly(store.records, weeklyCourse(courses[index], index))
  }
  const semester = source.read('selected_timetable_semester')
  if (semester && !graduate) {
    await store.write('viewedTerm', semester)
  }
  const start = source.read('this_semester_start_date')
  if (start && graduate) {
    await store.write('openingDates', [semesterStarting(dayFrom(start))])
  }
}

interface SavedTerm {
  id: string
  name: string
  monday: number
  end: number
}

const savedSeasons: Record<string, Season> = {
  '秋季': Season.Autumn, '春季': Season.Spring, '暑期': Season.Summer, '寒假': Season.Winter
}

// 早期原生包把显示名称写入校历，恢复时将自然年还原为教务学年。
function readDates(store: AccountStore, key: string): Semester[] {
  const terms: Semester[] = []
  for (const row of store.read<SavedTerm[]>(key) ?? []) {
    const label = row.name.match(/^(\d{4}) 年(秋季|春季|暑期|寒假)$/)
    if (label) {
      const season = savedSeasons[label[2]]
      const year = Number(label[1]) - (season === Season.Autumn ? 0 : 1)
      terms.push({ id: row.id, period: { year, season }, monday: row.monday, end: row.end })
    }
  }
  return terms
}

export function savedCalendar(store: AccountStore): AcademicCalendar {
  return store.read<AcademicCalendar>('academicCalendar') ??
    { terms: readDates(store, 'semesters'), defaultId: store.read<string>('defaultTerm') }
}

export function savedOpeningDates(store: AccountStore, graduate: boolean): Semester[] {
  return store.read<Semester[]>('openingDates') ??
    (graduate ? store.read<Semester[]>('semesters') ?? [] : readDates(store, 'termDates'))
}
