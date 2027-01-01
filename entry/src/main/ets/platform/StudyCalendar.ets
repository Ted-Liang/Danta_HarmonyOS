import { PromptAction } from '@kit.ArkUI'
import { abilityAccessCtrl, common } from '@kit.AbilityKit'
import { calendarManager } from '@kit.CalendarKit'
import { util } from '@kit.ArkTS'
import { CalendarPlan } from 'academic'
import { AccountStore, phrase } from 'core'

export class CalendarChanges {
  readonly additions: calendarManager.Event[] = []
  readonly revisions: calendarManager.Event[] = []
  readonly obsolete: number[] = []

  constructor(plan: CalendarPlan, saved: calendarManager.Event[]) {
    // 一份计划只覆盖一个学期的一类安排。用户自己添加的日程没有这个前缀。
    const prefix = 'danxi/' + encodeURIComponent(plan.key) + '/'
    const existing = new Map<string, calendarManager.Event>()
    for (const event of saved) {
      if (event.identifier?.startsWith(prefix)) {
        existing.set(event.identifier, event)
      }
    }
    for (const item of plan.events) {
      const id = prefix + item.uid
      const previous = existing.get(id)
      existing.delete(id)
      if (previous && previous.title === item.title && previous.startTime === item.start &&
        previous.endTime === item.end && (previous.location?.location ?? '') === item.location &&
        (previous.description ?? '') === item.description) {
        continue
      }
      const event: calendarManager.Event = {
        type: calendarManager.EventType.NORMAL, identifier: id, title: item.title,
        description: item.description, location: { location: item.location }, timeZone: 'Asia/Shanghai',
        startTime: item.start, endTime: item.end, isAllDay: false
      }
      if (previous) {
        event.id = previous.id
        event.reminderTime = previous.reminderTime
        this.revisions.push(event)
      } else {
        this.additions.push(event)
      }
    }
    // 考试时间待定时，当前列表只包含部分安排。
    if (!plan.skipped.length) {
      existing.forEach((event: calendarManager.Event) => {
        if (event.id !== undefined) {
          this.obsolete.push(event.id)
        }
      })
    }
  }
}

export class StudyCalendar {
  private readonly store: AccountStore
  private readonly context: common.UIAbilityContext
  private syncing = false

  constructor(context: common.UIAbilityContext, store: AccountStore) {
    this.context = context
    this.store = store
  }

  async sync(plan: CalendarPlan, prompt: PromptAction): Promise<void> {
    if (this.syncing) {
      return
    }
    this.syncing = true
    try {
      const access = await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(this.context,
        ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'])
      if (access.authResults.some((status: number) => status !== 0)) {
        prompt.showToast({ message: $r('app.string.entry_calendar_denied') })
        return
      }
      const calendar = await this.calendar()
      const changes = new CalendarChanges(plan, await calendar.getEvents())
      if (changes.additions.length) {
        await calendar.addEvents(changes.additions)
      }
      for (const revision of changes.revisions) {
        await calendar.updateEvent(revision)
      }
      if (changes.obsolete.length) {
        await calendar.deleteEvents(changes.obsolete)
      }
      prompt.showToast({ message: $r('app.string.entry_calendar_done') })
    } catch {
      prompt.showToast({ message: $r('app.string.entry_calendar_failed') })
    } finally {
      this.syncing = false
    }
  }

  private async calendar(): Promise<calendarManager.Calendar> {
    const manager = calendarManager.getCalendarManager(this.context)
    let name = this.store.read<string>('calendar')
    if (name) {
      const calendar = (await manager.getAllCalendars()).find((item: calendarManager.Calendar) =>
        item.getAccount().name === name)
      if (calendar) {
        return calendar
      }
    } else {
      name = 'danxi-' + util.generateRandomUUID()
      await this.store.write('calendar', name)
    }
    return manager.createCalendar({ name, type: calendarManager.CalendarType.LOCAL,
      displayName: phrase($r('app.string.entry_calendar_title')) })
  }
}
