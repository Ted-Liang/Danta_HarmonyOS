import { dayLabel, dayName, failureText } from 'core'
import { ActionButton, Palette, SettingsGroup, SettingsRow } from 'design'
import { classHours, ranges, roomLabel, slotName } from './Course'
import { EditCourse } from './CourseEditor'
import { Lesson } from './Lesson'
import { SemesterSchedule } from './TimetableRepository'

@ComponentV2
export struct LessonSheet {
  @Require @Param selection: Lesson[]
  @Require @Param schedule: SemesterSchedule
  @Event show: (lessons: Lesson[]) => void
  @Event edit: (target: EditCourse) => void
  @Event close: () => void

  build() {
    Column({ space: 18 }) {
      if (this.selection.length === 1) {
        this.details(this.selection[0])
      } else {
        SettingsGroup() {
          ForEach(this.selection, (lesson: Lesson) => {
            SettingsRow({ label: lesson.course.name,
              description: classHours(lesson.first, lesson.last) + '　' + roomLabel(lesson.course),
              onPress: () => this.show([lesson]) })
          })
        }
      }
    }.width('100%').padding({ left: 16, right: 16, bottom: 24 })
  }

  @Builder
  private details(lesson: Lesson) {
    SettingsGroup({ label: dayLabel(lesson.day) + ' ' + dayName(lesson.day) }) {
      SettingsRow({ label: $r('app.string.academic_time'), valueText: classHours(lesson.first, lesson.last),
        description: slotName(lesson), arrow: false })
      if (roomLabel(lesson.course)) {
        SettingsRow({ label: $r('app.string.academic_room'), valueText: roomLabel(lesson.course), arrow: false })
      }
      if (lesson.course.teachers.length) {
        SettingsRow({ label: $r('app.string.academic_teachers'), description: lesson.course.teachers.join('、'), arrow: false })
      }
      SettingsRow({ label: $r('app.string.academic_weeks'),
        description: $r('app.string.academic_range', ranges(lesson.course.weeks)), arrow: false })
    }
    if (lesson.course.manual) {
      Row({ space: 12 }) {
        Button($r('app.string.academic_delete')).fontSize(16)
          .fontColor(Palette.negative).backgroundColor(Palette.surface).height(48)
          .layoutWeight(1).onClick(() => this.confirm(lesson))
        ActionButton({ label: $r('app.string.academic_change'), onPress: () => this.edit({
          schedule: this.schedule, weekday: lesson.course.weekday, original: this.schedule.manual.find(lesson.course.id)
        }) }).layoutWeight(1)
      }.width('100%')
    }
  }

  private confirm(lesson: Lesson): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.academic_confirm', lesson.course.name),
      message: this.schedule.manual.recurring(lesson.course.id) ?
        $r('app.string.academic_remove_all') : $r('app.string.academic_remove_term'),
      primaryButton: { value: $r('app.string.academic_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.academic_delete'), fontColor: Palette.negative,
        action: () => this.remove(lesson) }
    })
  }

  private async remove(lesson: Lesson): Promise<void> {
    try {
      await this.schedule.remove(lesson.course.id)
      this.close()
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    }
  }
}
