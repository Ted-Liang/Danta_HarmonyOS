import { phrase } from 'core'
import { Caption, CardStatus, Metric } from '../board/CardContent'
import { BuildingDay } from './BuildingDay'
import { Availability, summary } from './RoomAvailability'

@ComponentV2
export struct ClassroomCard {
  @Require @Param table: BuildingDay
  @Require @Param now: number

  @Computed
  get count(): Availability | undefined {
    return summary(this.table.rooms.value ?? [], this.table.day, this.now)
  }

  build() {
    Column() {
      if (this.count) {
        Metric({ valueText: String(this.count.free), unit: phrase($r('app.string.campus_room_unit')) })
        Caption({ text: $r('app.string.campus_free_in', phrase(this.table.building.name), this.count.slot + 1) })
        if (this.count.consecutive !== undefined) {
          Caption({ text: $r('app.string.campus_free_two', this.count.consecutive) })
        }
      } else {
        CardStatus({ loading: this.table.rooms.loading, problem: this.table.rooms.problem,
          empty: this.table.rooms.value?.length ? $r('app.string.campus_no_classes') : $r('app.string.campus_no_rooms') })
      }
    }.width('100%')
  }
}
