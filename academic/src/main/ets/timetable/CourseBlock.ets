import { Palette } from 'design'
import { classHours, roomLabel } from './Course'
import { Lesson } from './Lesson'

const hues = ['#354D88EC', '#358872CE', '#352B9D93', '#35D38C46', '#35C57594', '#3568A460', '#358291A4']

export function courseColor(id: string): string {
  let index = 0
  for (const ch of id) {
    index = (index * 31 + ch.charCodeAt(0)) % hues.length
  }
  return hues[index]
}

@ComponentV2
export struct CourseBlock {
  @Require @Param lessons: Lesson[]
  @Require @Param slotCount: number
  @Event open: (lessons: Lesson[]) => void

  @Computed
  get main(): Lesson {
    return this.lessons[0]
  }

  @Computed
  get description(): string {
    return this.lessons.map((lesson: Lesson) => lesson.course.name + '，' + classHours(lesson.first, lesson.last) +
      '，' + roomLabel(lesson.course)).join('。')
  }

  build() {
    Column({ space: 3 }) {
      Text(this.main.course.name).fontSize(12).lineHeight(15).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
        .width('100%').lineBreakStrategy(LineBreakStrategy.BALANCED).wordBreak(WordBreak.BREAK_ALL)
        .maxLines(this.slotCount * 2 - 1).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.lessons.length > 1) {
        Text($r('app.string.academic_classes', this.lessons.length)).fontSize(10).fontColor(Palette.accent).maxLines(1)
      } else if (roomLabel(this.main.course)) {
        Text(roomLabel(this.main.course)).width('100%').fontColor(Palette.ink).opacity(0.78)
          .maxLines(this.slotCount > 1 && /[\u4e00-\u9fff]/.test(this.main.course.room) ? 2 : 1)
          .minFontSize(8).maxFontSize(10).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }.padding(3).width('100%').height('100%').borderRadius(9).clip(true)
    .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Start)
    .backgroundColor(this.lessons.length > 1 ? Palette.tint : courseColor(this.main.course.id))
    .accessibilityText(this.description).onClick(() => this.open(this.lessons))
  }
}
