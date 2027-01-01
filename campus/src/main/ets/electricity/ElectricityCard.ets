import { phrase, campusDay, clockAt, dayLabel, Query } from 'core'
import { Caption, CardStatus, Metric } from '../board/CardContent'
import { Reading } from './Electricity'

@ComponentV2
export struct ElectricityCard {
  @Require @Param meter: Query<Reading>

  private stamp(reading: Reading): Resource {
    const day = campusDay(reading.at)
    const label = day === campusDay() ? phrase($r('app.string.campus_today')) : dayLabel(day)
    return $r('app.string.campus_read_at', label, clockAt(reading.at))
  }

  build() {
    Column() {
      if (this.meter.value) {
        Metric({ valueText: this.meter.value.kWh.toFixed(1), unit: 'kWh' })
        Caption({ text: this.stamp(this.meter.value) })
      } else {
        CardStatus({ loading: this.meter.loading, problem: this.meter.problem })
      }
    }.width('100%')
  }
}
