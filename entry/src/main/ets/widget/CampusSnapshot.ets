import { CampusHome, campusLabel } from 'campus'
import { campusDay, atTime, clockAt, clockText, dayLabel, Day } from 'core'

export interface Meter {
  amount: string
  at: number
}

export interface BusTimes {
  route: string
  day: Day
  departures: number[]
}

export interface CampusSnapshot {
  balance?: Meter
  power?: Meter
  bus?: BusTimes
}

export function campusSnapshot(home: CampusHome): CampusSnapshot {
  const result: CampusSnapshot = {}
  const card = home.wallet.balance.value
  if (card) {
    result.balance = { amount: card.amount, at: card.readAt }
  }
  const meter = home.power.meter.value
  if (meter) {
    result.power = { amount: meter.kWh.toFixed(1), at: meter.at }
  }
  const bus = home.bus
  if (bus.today.value) {
    const route = bus.route
    result.bus = {
      route: campusLabel(route.from) + ' → ' + campusLabel(route.to), day: home.clock.today,
      departures: bus.trips(bus.today).map((trip) => trip.at)
    }
  }
  return result
}

export class CampusReading {
  dimension: number = 2
  feature: string
  value: string = ''
  caption: string = ''
  later: string = ''
  finished: boolean = false

  constructor(name: string, data?: CampusSnapshot, now: number = Date.now()) {
    this.feature = name
    if (name === 'bus') {
      const bus = data?.bus
      const today = campusDay(now)
      if (bus && bus.day === today && bus.departures.length) {
        const times = bus.departures.filter((minute: number) => atTime(today, minute + 1) > now).map(clockText)
        this.caption = bus.route
        this.finished = !times.length
        this.value = times[0] ?? ''
        this.later = times.slice(1, 4).join('   ')
      }
    } else {
      const meter = name === 'power' ? data?.power : data?.balance
      if (meter) {
        this.value = meter.amount
        this.caption = dayLabel(campusDay(meter.at)) + '  ' + clockAt(meter.at)
      }
    }
  }
}
