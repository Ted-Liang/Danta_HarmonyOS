import { phrase, clockAt } from 'core'
import { LoadNotice, Palette } from 'design'
import { roomLabel } from './Course'
import { courseColor } from './CourseBlock'
import { Lesson } from './Lesson'

@ComponentV2
export struct DayAgenda {
  @Require @Param lessons: Lesson[]
  @Event open: (lessons: Lesson[]) => void
  @Event add: () => void

  build() {
    Column({ space: 10 }) {
      if (!this.lessons.length) {
        LoadNotice({ text: $r('app.string.academic_unscheduled'), action: $r('app.string.academic_add'), onPress: this.add })
      }
      ForEach(this.lessons, (lesson: Lesson) => {
        Row({ space: 14 }) {
          Column({ space: 4 }) {
            Text(clockAt(lesson.start)).fontColor(Palette.ink).fontWeight(FontWeight.Medium).fontSize(17)
            Text(clockAt(lesson.end)).fontColor(Palette.secondary).fontSize(14)
          }
          Column({ space: 6 }) {
            Text(lesson.course.name).fontSize(17).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
            Text([roomLabel(lesson.course), lesson.course.manual ?
              phrase($r('app.string.academic_manual')) : lesson.course.teachers.join('、')]
              .filter((s: string) => !!s).join('　')).fontSize(14).fontColor(Palette.secondary)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(15).fontColor([Palette.secondary])
        }.width('100%').padding(16).backgroundColor(courseColor(lesson.course.id)).borderRadius(20)
        .onClick(() => this.open([lesson]))
      })
    }.width('100%').constraintSize({ maxWidth: 720 }).padding({ left: 16, right: 16, top: 6 })
  }
}
