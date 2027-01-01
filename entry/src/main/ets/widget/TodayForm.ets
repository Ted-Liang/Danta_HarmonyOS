import { CampusSnapshot } from './CampusSnapshot'
import { common } from '@kit.AbilityKit'
import { formBindingData, formProvider } from '@kit.FormKit'
import { Lesson, Timetable } from 'academic'
import { phrase, AccountRecords, campusDay, clockAt, Day, dayLabel, dayName, RequestLog } from 'core'

interface Line {
  name: string
  room: string
  time: string
}

interface Agenda {
  day: Day
  lines: Line[]
}

function summary(table: Timetable): Agenda[] {
  const days: Agenda[] = []
  const today = campusDay()
  for (let day = today; day < today + 21 && day <= table.term.end; day++) {
    const lines: Line[] = table.day(day).slice(0, 3).map((item: Lesson): Line => {
      return { name: item.course.name, room: item.course.room, time: clockAt(item.start) }
    })
    days.push({ day, lines })
  }
  return days
}

// 卡片进程只读取当天的摘要。过期和已查到的空课日有不同的文案。
export function todayData(context: common.Context, dimension: number): formBindingData.FormBindingData {
  const records = new AccountRecords(context, 'widgets', 'today')
  const today = campusDay()
  const agenda = records.read<Agenda[]>('days')?.find((item: Agenda) => item.day === today)
  return formBindingData.createFormBindingData({
    dimension, date: dayLabel(today) + ' ' + dayName(today),
    hasAgenda: !!agenda,
    lessons: agenda?.lines ?? []
  })
}

export class TodayForm {
  private readonly context: common.UIAbilityContext
  private readonly log: RequestLog
  private writing: Promise<void> = Promise.resolve()

  constructor(context: common.UIAbilityContext, log: RequestLog) {
    this.context = context
    this.log = log
  }

  updateCampus(data?: CampusSnapshot): void {
    this.publish('campus', 'snapshot', data, ['balance', 'power', 'bus'])
  }

  update(table?: Timetable): void {
    const days = table && (table.updated || table.courses.length) ? summary(table) : undefined
    this.publish('today', 'days', days, ['DanXiToday'])
  }

  // 先完成旧账号的写入，再发布新账号的摘要。退出登录时也走同一条更新路径。
  private publish(section: string, key: string, value: CampusSnapshot | Agenda[] | undefined, forms: string[]): void {
    const started = Date.now()
    this.writing = this.writing.then(async () => {
      const records = new AccountRecords(this.context, 'widgets', section)
      if (value) {
        await records.write(key, value)
      } else {
        await records.remove(key)
      }
      await Promise.all(forms.map((name: string) =>
        formProvider.reloadForms(this.context, 'entry', 'TimetableFormAbility', name)))
    }).catch(() => {
      this.log.record(phrase($r('app.string.entry_widget')), phrase($r('app.string.entry_refresh_failed')), started)
    })
  }
}
