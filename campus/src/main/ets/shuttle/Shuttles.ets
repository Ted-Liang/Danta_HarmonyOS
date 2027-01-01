import { CampusClock, atTime, CampusClient, Query, weekday } from 'core'
import { Campus, campuses, CampusSelection, Route } from '../board/CampusChoice'
import { Departure, loadBuses } from './Departure'

@ObservedV2
export class Shuttles {
  readonly clock: CampusClock
  readonly selection: CampusSelection
  readonly weekdays: Query<Departure[]>
  readonly weekends: Query<Departure[]>

  constructor(client: CampusClient, clock: CampusClock, selection: CampusSelection) {
    this.clock = clock
    this.selection = selection
    this.weekdays = new Query<Departure[]>(() => loadBuses(client, false))
    this.weekends = new Query<Departure[]>(() => loadBuses(client, true))
  }

  get restDay(): boolean {
    return weekday(this.clock.today) >= 6
  }

  get today(): Query<Departure[]> {
    return this.restDay ? this.weekends : this.weekdays
  }

  @Computed
  get minute(): number {
    return Math.floor((this.clock.now - atTime(this.clock.today, 0)) / 60000)
  }

  @Computed
  get route(): Route {
    const saved = this.selection.route
    if (saved) {
      return saved
    }
    const from = this.selection.campus
    const options = this.today.value?.filter((row: Departure) => row.from === from) ?? []
    const next = options.find((row: Departure) => row.at >= this.minute)
    const usual = from === Campus.Handan ? Campus.Jiangwan : Campus.Handan
    return { from, to: next?.to ?? options[0]?.to ?? usual }
  }

  destinations(from: Campus): Campus[] {
    const rows = (this.weekdays.value ?? []).concat(this.weekends.value ?? [])
    const served = campuses.filter((campus: Campus) => rows.some((row: Departure) =>
      row.from === from && row.to === campus || row.from === campus && row.to === from))
    return served.length ? served : campuses.filter((campus: Campus) => campus !== from)
  }

  trips(source: Query<Departure[]>): Departure[] {
    const route = this.route
    return source.value?.filter((row: Departure) => row.from === route.from && row.to === route.to) ?? []
  }

  @Computed
  get upcoming(): Departure[] {
    return this.trips(this.today).filter((row: Departure) => row.at >= this.minute)
  }
}
