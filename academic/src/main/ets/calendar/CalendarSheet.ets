import { phrase, campusDay, dateRange } from 'core'
import { IconButton, LoadNotice, Palette, SettingsGroup, SettingsRow, sheet } from 'design'
import { CalendarAction, CalendarPlan } from './ICalendar'

@ComponentV2
export struct CalendarExport {
  @Require @Param label: ResourceStr
  @Require @Param title: ResourceStr
  @Require @Param prepare: () => CalendarPlan | undefined
  @Event exportCalendar: (plan: CalendarPlan, action: CalendarAction) => void
  @Local private open: boolean = false
  private plan?: CalendarPlan
  private afterDismiss?: CalendarAction

  build() {
    IconButton({ icon: $r('sys.symbol.share'), label: this.label, onPress: () => {
      this.plan = this.prepare()
      this.open = this.plan !== undefined
    } })
    .bindSheet(this.open!!, this.options, sheet(this.title, () => this.dismissed(), SheetSize.FIT_CONTENT))
  }

  @Builder
  private options() {
    if (this.plan) {
      CalendarSheet({ plan: this.plan, select: (action: CalendarAction) => {
        this.afterDismiss = action
        this.open = false
      } })
    }
  }

  // 文件选择器和系统分享都要等半窗退完，才能接管焦点。
  private dismissed(): void {
    if (this.plan && this.afterDismiss !== undefined) {
      this.exportCalendar(this.plan, this.afterDismiss)
    }
    this.afterDismiss = undefined
    this.plan = undefined
  }
}

@ComponentV2
struct CalendarSheet {
  @Require @Param plan: CalendarPlan
  @Event select: (action: CalendarAction) => void

  @Computed
  get period(): string {
    const events = this.plan.events
    if (!events.length) {
      return ''
    }
    const first = campusDay(events[0].start)
    const last = campusDay(events[events.length - 1].end)
    return dateRange(first, last)
  }

  build() {
    Column({ space: 12 }) {
      if (this.plan.events.length) {
        SettingsGroup() {
          SettingsRow({ label: this.plan.title, description: this.period,
            valueText: $r('app.string.academic_entries', this.plan.events.length), arrow: false })
        }
        SettingsGroup({ label: $r('app.string.academic_method') }) {
          SettingsRow({ label: $r('app.string.academic_sync_calendar'), description: $r('app.string.academic_sync_note'),
            arrow: false, onPress: () => this.select(CalendarAction.Sync) })
          SettingsRow({ label: $r('app.string.academic_save_ics'), valueText: this.plan.name, arrow: false,
            onPress: () => this.select(CalendarAction.Save) })
          SettingsRow({ label: $r('app.string.academic_share'), arrow: false, onPress: () => this.select(CalendarAction.Share) })
        }
      } else {
        LoadNotice({ text: $r('app.string.academic_none') })
      }
      if (this.plan.skipped.length) {
        Text($r('app.string.academic_pending_exams', this.plan.skipped.join(phrase($r('app.string.core_join')))))
          .fontColor(Palette.secondary)
          .fontSize(14)
          .width('100%').padding({ left: 8, right: 8 })
      }
    }.padding({ left: 16, right: 16, bottom: 26, top: 8 }).width('100%')
  }
}
