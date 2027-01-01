import { campusDay, dateKey, Day, pickedDay, pickerDate } from 'core'
import { ActionButton, Palette, SettingsGroup, SettingsRow, touch } from 'design'
import { Dates } from '../feed/HoleFeed'

@ComponentV2
export struct SearchDates {
  @Require @Param dates: Dates
  @Event apply: (dates: Dates) => void
  @Local private start?: Day = this.dates.start
  @Local private end?: Day = this.dates.end

  @Computed
  get reversed(): boolean {
    return this.start !== undefined && this.end !== undefined && this.end < this.start
  }

  build() {
    Column({ space: 18 }) {
      SettingsGroup() {
        SettingsRow({ label: $r('app.string.forum_start_date'),
          valueText: this.start === undefined ? $r('app.string.forum_until') : dateKey(this.start),
          onPress: () => this.pick(this.start, (day: Day) => this.start = day) })
        SettingsRow({ label: $r('app.string.forum_end_date'),
          valueText: this.end === undefined ? $r('app.string.forum_until') : dateKey(this.end),
          onPress: () => this.pick(this.end, (day: Day) => this.end = day) })
      }
      if (this.reversed) {
        Text($r('app.string.forum_order_error')).fontColor(Palette.negative).fontSize(14)
      }
      Row({ space: 12 }) {
        ActionButton({ label: $r('app.string.forum_reset'), primary: false, onPress: () => this.apply({}) }).layoutWeight(1)
        ActionButton({ label: $r('app.string.forum_done'), active: !this.reversed,
          onPress: () => this.apply({ start: this.start, end: this.end }) })
          .layoutWeight(1)
      }
    }.width('100%').padding({ left: 16, right: 16, bottom: 22 })
  }

  private pick(selected: Day | undefined, choose: (day: Day) => void): void {
    const today = campusDay()
    this.getUIContext().showDatePickerDialog({
      enableHapticFeedback: touch.enabled, end: pickerDate(today), selected: pickerDate(selected ?? today),
      onDateAccept: (value: Date) => choose(pickedDay(value))
    })
  }
}
