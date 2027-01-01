import { phrase, classHours, consecutive, Day, dayLabel, periods, ranges, Run } from 'core'
import { Palette, SettingsGroup, SettingsRow } from 'design'
import { Room } from './ClassroomSource'

function freePeriods(room: Room): number[] {
  return room.taken.map((taken: boolean, index: number) => taken ? 0 : index + 1)
    .filter((slot: number) => slot > 0 && slot <= periods.length)
}

@ComponentV2
export struct RoomRow {
  @Require @Param room: Room
  @Param slot: number | undefined = undefined
  @Event open: () => void

  @Computed
  get summary(): string {
    const periods = ranges(freePeriods(this.room))
    const seats = this.room.seats ? phrase($r('app.string.campus_seats'), this.room.seats) : ''
    const availability = periods ?
      phrase($r('app.string.campus_free_period'), periods) : phrase($r('app.string.campus_fully_booked'))
    return [this.room.name, seats, availability].filter((label: string) => !!label).join(' ')
  }

  build() {
    Column({ space: 9 }) {
      Row({ space: 8 }) {
        Text(this.room.name).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
        if (this.room.seats) {
          Text($r('app.string.campus_seats', this.room.seats)).fontSize(13).fontColor(Palette.secondary)
        }
      }.width('100%')
      Row({ space: 3 }) {
        ForEach(this.room.taken, (taken: boolean, index: number) => {
          Text(String(index + 1)).fontSize(12).minFontSize(9).maxFontSize(13).maxLines(1)
            .fontWeight(taken ? FontWeight.Regular : FontWeight.Medium)
            .fontColor(taken ? Palette.negative : Palette.positive)
            .backgroundColor(taken ? Palette.occupied : Palette.available)
            .height(26).layoutWeight(1).borderRadius(taken ? 3 : 13).textAlign(TextAlign.Center)
            .borderWidth(this.slot === index ? 1.5 : 0).borderColor(taken ? Palette.negative : Palette.positive)
        })
      }.width('100%')
    }.padding(12).width('100%').backgroundColor(Palette.surface).borderRadius(18)
    .accessibilityGroup(true).accessibilityText(this.summary).onClick(() => this.open())
  }
}

@ComponentV2
export struct RoomDetail {
  @Require @Param room: Room
  @Require @Param day: Day

  @Computed
  get runs(): Run[] {
    return consecutive(freePeriods(this.room))
  }

  build() {
    Column() {
      SettingsGroup({ label: dayLabel(this.day) + (this.room.seats ?
        '   ' + phrase($r('app.string.campus_seats'), this.room.seats) : '') }) {
        if (!this.runs.length) {
          SettingsRow({ label: phrase($r('app.string.campus_fully_booked')), arrow: false })
        }
        ForEach(this.runs, (run: Run) => {
          SettingsRow({ label: $r('app.string.campus_period', run.first === run.last ?
            String(run.first) : run.first + '–' + run.last),
            valueText: classHours(run.first, run.last), arrow: false })
        })
      }
    }.padding({ left: 16, right: 16, bottom: 28 })
  }
}
