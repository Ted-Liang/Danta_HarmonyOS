import { phrase, clockText, weekdayName } from 'core'
import { ActionButton, Palette } from 'design'
import { classHours, periods, sequence, slotName } from './Course'
import { Meeting } from './ManualCourses'

@ComponentV2
export struct MeetingPicker {
  @Param @Require meeting: Meeting
  @Event save: (time: Meeting) => void
  @Local private day: number = this.meeting.weekday
  @Local private start: number = this.meeting.first
  @Local private end: number = this.meeting.last
  @Local private pickingEnd: boolean = false

  @Computed
  get choice(): Meeting {
    return { weekday: this.day, first: this.start, last: this.end }
  }

  private select(slot: number): void {
    if (this.pickingEnd) {
      this.end = Math.max(this.start, slot)
      this.start = Math.min(this.start, slot)
    } else {
      this.start = slot
      this.end = slot
    }
    this.pickingEnd = !this.pickingEnd
  }

  build() {
    Column({ space: 12 }) {
      Text($r('app.string.academic_weekday')).fontSize(14).fontColor(Palette.secondary).margin({ left: 8 })
      Row({ space: 4 }) {
        ForEach(sequence(1, 7), (n: number) => {
          Button(weekdayName(n, true)).layoutWeight(1).height(40).fontSize(16)
            .backgroundColor(n === this.day ? Palette.accent : Palette.surface)
            .fontColor(n === this.day ? Palette.onAccent : Palette.ink)
            .accessibilityText(weekdayName(n)).onClick(() => this.day = n)
        })
      }.width('100%')
      Row() {
        Text($r('app.string.academic_period')).fontSize(14).fontColor(Palette.secondary).layoutWeight(1)
        Button($r('app.string.academic_reset'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(14).fontColor(Palette.accent)
          .onClick(() => {
            this.start = 0
            this.end = 0
            this.pickingEnd = false
          })
      }.width('100%').padding({ left: 8 })
      GridRow({ columns: 5, gutter: 6 }) {
        ForEach(periods, (time: number, index: number) => {
          GridCol() {
            this.slot(index + 1, time)
          }
        })
      }
      Text(this.start ? weekdayName(this.day) + '　' + slotName(this.choice) + '　' +
        classHours(this.start, this.end) : phrase($r('app.string.academic_pick_period')))
        .fontSize(14).fontColor(Palette.secondary).padding({ top: 6, bottom: 6, left: 8 })
      ActionButton({ label: $r('app.string.academic_done'), active: this.start > 0, onPress: () => this.save(this.choice) })
    }.width('100%').padding({ left: 16, right: 16, bottom: 24 }).alignItems(HorizontalAlign.Start)
  }

  @Builder
  private slot(n: number, time: number) {
    Column({ space: 2 }) {
      Text(String(n)).fontWeight(FontWeight.Medium).fontSize(16)
        .fontColor(n >= this.start && n <= this.end ? Palette.onAccent : Palette.ink)
      Text(clockText(time)).fontSize(12).fontColor(n >= this.start && n <= this.end ? Palette.onAccent : Palette.secondary)
    }.justifyContent(FlexAlign.Center).height(54).width('100%').borderRadius(14)
    .backgroundColor(n >= this.start && n <= this.end ? Palette.accent : Palette.surface)
    .accessibilityText($r('app.string.academic_period_start', n, clockText(time))).onClick(() => this.select(n))
  }
}
