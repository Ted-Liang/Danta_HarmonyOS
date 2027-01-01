import { atTime, clockText, Day, dateOf, dayName } from 'core'
import { Palette } from 'design'
import { classLength, periods, sequence } from './Course'
import { CourseBlock } from './CourseBlock'
import { Lesson } from './Lesson'
import { Cluster, Placement, placeLessons } from './WeekLayout'

const axis = 36
const slot = 51
const days = sequence(0, 6)

@ComponentV2
export struct WeekDates {
  @Require @Param monday: Day
  @Require @Param today: Day
  @Require @Param selected: Day | undefined
  @Event choose: (day: Day) => void

  build() {
    Row() {
      if (this.selected === undefined) {
        Blank().width(axis).layoutWeight(0)
      }
      ForEach(days, (offset: number) => {
        this.date(this.monday + offset)
      }, (offset: number) => String(this.monday + offset))
    }.width('100%').padding({ left: 6, right: 6 })
  }

  @Builder
  private date(day: Day) {
    Column({ space: 2 }) {
      Text(dayName(day)).fontSize(12).fontColor(day === this.selected ? Palette.onAccent :
        day === this.today ? Palette.accent : Palette.secondary)
      Text(String(dateOf(day).getUTCDate())).fontSize(15).fontWeight(FontWeight.Medium)
        .fontColor(day === this.selected ? Palette.onAccent : day === this.today ? Palette.accent : Palette.ink)
    }.layoutWeight(1).height(43).justifyContent(FlexAlign.Center)
    .backgroundColor(day === this.selected ? Palette.accent : day === this.today ? Palette.tint : Color.Transparent)
    .borderRadius(14).onClick(() => this.choose(day))
  }
}

@ComponentV2
export struct WeekGrid {
  @Require @Param week: Lesson[][]
  @Require @Param today: Day
  @Require @Param monday: Day
  @Event open: (lessons: Lesson[]) => void
  @Local private dayWidth: number = 0

  @Computed
  get columns(): Cluster[][] {
    return this.week.map(placeLessons)
  }

  @Computed
  get current(): number {
    const now = Date.now()
    if (this.today < this.monday || this.today >= this.monday + 7) {
      return -1
    }
    return periods.findIndex((time: number) => atTime(this.today, time) <= now &&
      now < atTime(this.today, time + classLength))
  }

  build() {
    Row() {
      Column() {
        ForEach(periods, (time: number, index: number) => {
          Column({ space: 2 }) {
            Text(String(index + 1)).fontSize(13).fontWeight(FontWeight.Medium)
              .fontColor(index === this.current ? Palette.accent : Palette.ink)
            Text(clockText(time)).fontSize(10).fontColor(index === this.current ? Palette.accent : Palette.secondary)
          }.width('100%').height(slot).justifyContent(FlexAlign.Center)
        })
      }.width(axis)
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          ForEach(periods, (time: number) => {
            Row().width('100%').height(slot).backgroundColor(Palette.surface)
              .border({ width: { bottom: 0.5 }, color: Palette.separator })
          })
        }.borderRadius(10).clip(true).opacity(0.7)
        Row() {
          ForEach(days, (index: number) => {
            Stack({ alignContent: Alignment.TopStart }) {
              ForEach(this.columns[index], (group: Cluster) => {
                this.cluster(group)
              })
            }.layoutWeight(1).height(slot * periods.length)
            .backgroundColor(this.monday + index === this.today ? Palette.tint : Color.Transparent)
          })
        }.width('100%')
      }.layoutWeight(1).height(slot * periods.length)
      .onSizeChange((oldSize: SizeOptions, size: SizeOptions) => this.dayWidth = Number(size.width) / 7)
    }.width('100%').padding({ left: 6, right: 6 })
  }

  @Builder
  private cluster(group: Cluster) {
    if (this.dayWidth / group.columns < 40 && group.columns > 1) {
      Stack() {
        CourseBlock({ lessons: group.places.map((p: Placement) => p.lesson),
          slotCount: group.last - group.first + 1, open: this.open })
      }.position({ x: 1, y: slot * (group.first - 1) + 1 }).width(this.dayWidth - 2)
      .height(slot * (group.last - group.first + 1) - 2)
    } else {
      ForEach(group.places, (place: Placement) => {
        Stack() {
          CourseBlock({ lessons: [place.lesson], slotCount: place.lesson.last - place.lesson.first + 1, open: this.open })
        }
        .position({ x: this.dayWidth * place.column / group.columns + 1, y: slot * (place.lesson.first - 1) + 1 })
        .width(this.dayWidth / group.columns - 2).height(slot * (place.lesson.last - place.lesson.first + 1) - 2)
      })
    }
  }
}
