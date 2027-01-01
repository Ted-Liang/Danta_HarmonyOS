import { campusLabel } from '../board/CampusChoice'
import { phrase, clockText } from 'core'
import { Palette } from 'design'
import { CardStatus } from '../board/CardContent'
import { Departure } from './Departure'
import { Shuttles } from './Shuttles'

@ComponentV2
export struct ShuttleCard {
  @Require @Param bus: Shuttles

  build() {
    Column({ space: 8 }) {
      if (this.bus.today.value) {
        Row({ space: 12 }) {
          Text(this.bus.upcoming.length ? clockText(this.bus.upcoming[0].at) :
            this.bus.trips(this.bus.today).length ?
              phrase($r('app.string.campus_last_bus')) : phrase($r('app.string.campus_no_bus')))
            .fontSize(41).maxFontSize(this.bus.upcoming.length ? 41 : 29).minFontSize(22)
            .fontWeight(FontWeight.Bold).fontColor(Palette.ink).maxLines(1).layoutWeight(1)
          Row({ space: 8 }) {
            Column() {
              Ellipse().width(7).height(7).fill(Palette.accent)
              Divider().vertical(true).height(13).strokeWidth(1).color(Palette.accent)
              Ellipse().width(7).height(7).fill(Palette.surface).stroke(Palette.accent).strokeWidth(1)
            }
            Column({ space: 3 }) {
              Text(campusLabel(this.bus.route.from)).fontSize(14).fontColor(Palette.ink)
              Text(campusLabel(this.bus.route.to)).fontSize(14).fontColor(Palette.ink)
            }
          }.layoutWeight(1)
        }.width('100%')
        if (this.bus.upcoming.length > 1) {
          Row({ space: 12 }) {
            Text($r('app.string.campus_later')).fontColor(Palette.secondary).fontSize(12)
            ForEach(this.bus.upcoming.slice(1, 4), (row: Departure) => {
              Text(clockText(row.at)).fontSize(14).fontWeight(FontWeight.Medium).fontColor(Palette.secondary)
            })
          }.width('100%')
        }
      } else {
        CardStatus({ loading: this.bus.today.loading, problem: this.bus.today.problem })
      }
    }.width('100%')
  }
}
