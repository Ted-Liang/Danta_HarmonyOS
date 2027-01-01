import { HdsNavDestination } from '@kit.UIDesignKit'
import { util } from '@kit.ArkTS'
import { phrase, failureText, weekdayName } from 'core'
import { ActionButton, IconButton, pageTitle, Palette, SettingsGroup, sheet, TitleActions } from 'design'
import { weekCount } from '../semester/Semester'
import { Conflict, conflicts } from './Conflicts'
import { classHours, ranges, sequence, slotName } from './Course'
import { ManualCourse, Meeting } from './ManualCourses'
import { MeetingPicker } from './MeetingPicker'
import { SemesterSchedule } from './TimetableRepository'

export interface EditCourse {
  schedule: SemesterSchedule
  weekday: number
  original?: ManualCourse
}

@ComponentV2
export struct CourseEditor {
  @Require @Param target: EditCourse
  @Event close: () => void
  private readonly list = new Scroller()
  private readonly all = sequence(1, Math.max(weekCount(this.target.schedule.term), ...(this.target.original?.weeks ?? [])))
  @Local private name: string = this.target.original?.name ?? ''
  @Local private room: string = this.target.original?.room ?? ''
  @Local private weeks: number[] = this.target.original?.weeks ?? this.all
  @Local private times: Meeting[] = this.target.original?.times ?? [this.defaultMeeting()]
  @Local private editing?: number
  @Local private overlaps: Conflict[] = []
  @Local private saving: boolean = false

  private defaultMeeting(): Meeting {
    return { weekday: this.target.weekday, first: 1, last: 2 }
  }

  @Computed
  get preset(): number {
    if (this.weeks.length === this.all.length) {
      return 0
    }
    if (this.weeks.length === Math.ceil(this.all.length / 2) && this.weeks.every((n: number) => n % 2 === 1)) {
      return 1
    }
    if (this.weeks.length === Math.floor(this.all.length / 2) && this.weeks.every((n: number) => n % 2 === 0)) {
      return 2
    }
    return -1
  }

  build() {
    HdsNavDestination() {
      Scroll(this.list) {
        Column({ space: 18 }) {
          SettingsGroup() {
            ListItem() {
              this.field($r('app.string.academic_course'), this.name, $r('app.string.academic_enter'), (name: string) => this.name = name)
            }
            ListItem() {
              this.field($r('app.string.academic_place'), this.room, $r('app.string.academic_optional'), (room: string) => this.room = room)
            }
          }
          SettingsGroup({ label: $r('app.string.academic_meeting') }) {
            ForEach(this.times, (time: Meeting, index: number) => {
              ListItem() {
                this.time(time, index)
              }
            }, (time: Meeting, i: number) => i + '/' + time.weekday + '/' + time.first + '/' + time.last)
            ListItem() {
              Row({ space: 8 }) {
                SymbolGlyph($r('sys.symbol.plus')).fontColor([Palette.accent]).fontSize(18)
                Text($r('app.string.academic_add_meeting')).fontSize(16).fontColor(Palette.accent)
              }.height(50).width('100%').padding({ left: 16 }).onClick(() => this.editing = this.times.length)
            }
          }
          this.weeksPicker()
        }.width('100%').constraintSize({ maxWidth: 720 }).padding({ left: 16, right: 16, top: 10, bottom: 28 })
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%').align(Alignment.Top)
      .bindSheet(this.overlaps.length > 0, this.conflictingTimes,
        sheet($r('app.string.academic_conflict'), () => this.overlaps = [],
        this.overlaps.length > 4 ? SheetSize.LARGE : SheetSize.FIT_CONTENT))
    }
    .titleBar(pageTitle({ title: { mainTitle: this.target.original ?
      $r('app.string.academic_edit') : $r('app.string.academic_add') },
      stackBuilder: () => { this.action() } }))
    .backgroundColor(Palette.background).bindToScrollable([this.list])
    .bindSheet(this.editing !== undefined, this.picker,
      sheet($r('app.string.academic_meeting'), () => this.editing = undefined, SheetSize.FIT_CONTENT))
  }

  @Builder
  private action() {
    TitleActions() {
      Button($r('app.string.academic_done'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
        .enabled(!!this.name.trim() && this.weeks.length > 0 && !this.saving).onClick(() => this.confirm())
    }
  }

  @Builder
  private field(label: ResourceStr, value: string, placeholder: ResourceStr, change: (text: string) => void) {
    Row() {
      Text(label).fontColor(Palette.ink).fontSize(16)
      TextInput({ text: value, placeholder }).textAlign(TextAlign.End).layoutWeight(1)
        .fontSize(16).fontColor(Palette.ink).backgroundColor(Color.Transparent).onChange(change)
    }.width('100%').constraintSize({ minHeight: 54 }).padding({ left: 16 })
  }

  @Builder
  private time(time: Meeting, index: number) {
    Row({ space: 8 }) {
      Column({ space: 4 }) {
        Text(weekdayName(time.weekday)).fontSize(16).fontColor(Palette.ink)
        Text(classHours(time.first, time.last)).fontSize(14).fontColor(Palette.secondary)
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Text(slotName(time)).fontSize(15).fontColor(Palette.secondary)
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14).fontColor([Palette.secondary])
      if (this.times.length > 1) {
        IconButton({ icon: $r('sys.symbol.minus_circle'), label: $r('app.string.academic_remove_meeting'), plain: true,
          onPress: () => this.times = this.times.filter((t: Meeting, i: number) => i !== index) })
      }
    }.padding({ left: 16, right: 14, top: 10, bottom: 10 }).width('100%').onClick(() => this.editing = index)
  }

  @Builder
  private picker() {
    if (this.editing !== undefined) {
      this.editTime(this.editing)
    }
  }

  @Builder
  private editTime(index: number) {
    MeetingPicker({ meeting: this.times[index] ?? this.defaultMeeting(), save: (choice: Meeting) => {
      const times = this.times.slice()
      times[index] = choice
      this.times = times
      this.editing = undefined
    } })
  }

  @Builder
  private weeksPicker() {
    Column({ space: 8 }) {
      Row() {
        Text(this.target.original && this.target.schedule.manual.recurring(this.target.original.id)
          ? $r('app.string.academic_weeks_all') : $r('app.string.academic_weeks')).layoutWeight(1)
        Text($r('app.string.academic_selected', this.weeks.length))
      }.width('100%').padding({ left: 14, right: 14 }).foregroundColor(Palette.secondary)
      Column({ space: 12 }) {
        Row() {
          ForEach([$r('app.string.academic_every'), $r('app.string.academic_odd'), $r('app.string.academic_even')], (text: Resource, i: number) => {
            Button(text).layoutWeight(1).fontSize(15).height(34).fontColor(Palette.ink)
              .backgroundColor(this.preset === i ? Palette.surface : Color.Transparent)
              .onClick(() => this.weeks = this.all.filter((n: number) => !i || n % 2 === i % 2))
          })
        }.width('100%').padding(3).backgroundColor(Palette.field).borderRadius(24)
        GridRow({ columns: 5, gutter: 8 }) {
          ForEach(this.all, (week: number) => {
            GridCol() {
              Button(String(week)).width('100%').height(40).fontSize(15).accessibilityText($r('app.string.academic_week', week))
                .backgroundColor(this.weeks.includes(week) ? Palette.accent : Palette.field)
                .fontColor(this.weeks.includes(week) ? Palette.onAccent : Palette.ink)
                .onClick(() => this.toggle(week))
            }
          })
        }
      }.padding(14).width('100%').backgroundColor(Palette.surface).borderRadius(20)
    }.width('100%')
  }

  private toggle(week: number): void {
    this.weeks = this.weeks.includes(week) ? this.weeks.filter((n: number) => n !== week) :
      this.weeks.concat(week).sort((a: number, b: number) => a - b)
  }

  private confirm(): void {
    this.overlaps = conflicts(this.target.schedule.table, this.weeks, this.times, this.target.original?.id)
    if (!this.overlaps.length) {
      this.save()
    }
  }

  @Builder
  private conflictingTimes() {
    Column({ space: 16 }) {
      Scroll() {
        Column({ space: 10 }) {
          ForEach(this.overlaps, (item: Conflict) => {
            Column({ space: 5 }) {
              Text(item.name).fontSize(17).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
              Text(weekdayName(item.weekday) + '  ' + slotName(item) + '    ' +
                classHours(item.first, item.last)).fontSize(15).fontColor(Palette.ink)
              Text(phrase($r('app.string.academic_range'), ranges(item.weeks)) + '  ' + item.room)
                .fontSize(14).fontColor(Palette.secondary)
            }.width('100%').alignItems(HorizontalAlign.Start).padding(16).backgroundColor(Palette.surface).borderRadius(20)
          })
        }.width('100%')
      }.flexShrink(1).align(Alignment.Top)
      Row({ space: 12 }) {
        Button($r('app.string.academic_back')).fontColor(Palette.accent).backgroundColor(Palette.surface).height(48)
          .layoutWeight(1)
          .onClick(() => this.overlaps = [])
        ActionButton({ label: $r('app.string.academic_keep'), pending: this.saving, onPress: () => this.save() })
          .layoutWeight(1)
      }.width('100%')
    }.width('100%').padding({ left: 16, right: 16, bottom: 24 })
  }

  private async save(): Promise<void> {
    this.saving = true
    const course: ManualCourse = { id: this.target.original?.id ?? util.generateRandomUUID(),
      name: this.name.trim(), room: this.room.trim(), weeks: this.weeks, times: this.times,
      code: this.target.original?.code, teachers: this.target.original?.teachers }
    try {
      await this.target.schedule.save(course)
      this.overlaps = []
      this.close()
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
      this.saving = false
    }
  }
}
