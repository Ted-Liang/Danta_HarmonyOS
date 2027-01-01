import { clockAt } from 'core'
import { Palette } from 'design'
import { Caption, CardStatus } from './CardContent'

interface Subject {
  name: string
  room: string
  teachers: string[]
}

export interface TodayLesson {
  course: Subject
  start: number
  end: number
}

@ComponentV2
export struct TodayCard {
  @Param lesson: TodayLesson | undefined = undefined
  @Param summary: string = ''

  build() {
    if (this.lesson) {
      Row({ space: 24 }) {
        Column() {
          Text(clockAt(this.lesson.start)).fontWeight(FontWeight.Bold).fontSize(24).fontColor(Palette.ink)
          Text(clockAt(this.lesson.end)).fontColor(Palette.secondary).fontSize(13)
        }.alignItems(HorizontalAlign.Start)
        Column({ space: 4 }) {
          Text(this.lesson.course.name).fontSize(17).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
          Caption({ text: this.lesson.course.room + '　' + this.lesson.course.teachers.join('、') })
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%')
    } else {
      CardStatus({ empty: this.summary })
    }
  }
}
