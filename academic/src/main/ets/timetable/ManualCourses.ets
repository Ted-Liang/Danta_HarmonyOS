import { AccountRecords, Run, StoredItem } from 'core'
import { Course, sequence } from './Course'

export interface Meeting extends Run {
  weekday: number
}

export interface ManualCourse {
  id: string
  name: string
  room: string
  weeks: number[]
  times: Meeting[]
  teachers?: string[]
  code?: string
}

// 原版手工课只记录教学周，跨学期共用。新课在创建时归到用户当时查看的学期。
const shared = 'manual/weekly/'

@ObservedV2
export class ManualCourses {
  @Trace private entries: StoredItem<ManualCourse>[]
  private readonly store: AccountRecords

  constructor(store: AccountRecords) {
    this.store = store
    this.entries = store.list<ManualCourse>('manual/')
  }

  static importWeekly(store: AccountRecords, course: ManualCourse): Promise<void> {
    return store.write(shared + course.id, course)
  }

  private entry(id: string): StoredItem<ManualCourse> | undefined {
    return this.entries.find((item: StoredItem<ManualCourse>) => item.value.id === id)
  }

  find(id: string): ManualCourse | undefined {
    return this.entry(id)?.value
  }

  recurring(id: string): boolean {
    return this.entry(id)?.key.startsWith(shared) ?? false
  }

  list(semester: string): Course[] {
    const prefix = 'manual/' + semester + '/'
    const courses: Course[] = []
    for (const row of this.entries) {
      if (row.key.startsWith(prefix) || row.key.startsWith(shared)) {
        const item = row.value
        for (const time of item.times) {
          courses.push({ id: item.id, manual: true, name: item.name, room: item.room, teachers: item.teachers ?? [],
            code: item.code ?? '', weeks: item.weeks, weekday: time.weekday, slots: sequence(time.first, time.last) })
        }
      }
    }
    return courses
  }

  async save(semester: string, course: ManualCourse): Promise<void> {
    const key = this.entry(course.id)?.key ?? 'manual/' + semester + '/' + course.id
    await this.store.write(key, course)
    const row: StoredItem<ManualCourse> = { key, value: course }
    this.entries = [row, ...this.entries.filter((item: StoredItem<ManualCourse>) => item.key !== key)]
  }

  async remove(id: string): Promise<void> {
    const row = this.entry(id)
    if (row) {
      await this.store.remove(row.key)
      this.entries = this.entries.filter((item: StoredItem<ManualCourse>) => item.key !== row.key)
    }
  }
}
