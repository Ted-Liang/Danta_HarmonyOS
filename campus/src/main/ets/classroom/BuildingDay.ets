import { AccountStore, CampusClient, Day, Preference, Query } from 'core'
import { Campus, campuses } from '../board/CampusChoice'
import { classrooms, Room } from './ClassroomSource'

export interface Building {
  code: string
  name: Resource
}

const teaching: Record<string, Building[]> = {
  '邯郸': [{ code: 'H2', name: $r('app.string.campus_two') }, { code: 'H3', name: $r('app.string.campus_three') }, { code: 'H4', name: $r('app.string.campus_four') },
    { code: 'H5', name: $r('app.string.campus_five') }, { code: 'H6', name: $r('app.string.campus_six') }, { code: 'HGX', name: $r('app.string.campus_west') },
    { code: 'HGD', name: $r('app.string.campus_east') }],
  '枫林': [{ code: 'F1', name: $r('app.string.campus_one') }, { code: 'F2', name: $r('app.string.campus_two') }],
  '江湾': [{ code: 'JA', name: $r('app.string.campus_a') }, { code: 'JB', name: $r('app.string.campus_b') }],
  '张江': [{ code: 'Z2', name: $r('app.string.campus_two') }]
}

export class BuildingDay {
  readonly building: Building
  readonly day: Day
  readonly rooms: Query<Room[]>

  constructor(client: CampusClient, building: Building, day: Day) {
    this.building = building
    this.day = day
    this.rooms = new Query<Room[]>(() => classrooms(client, building.code, day))
  }
}

export class Classrooms {
  private readonly preferred: Record<string, Preference<string>> = {}
  private readonly client: CampusClient
  private readonly days = new Map<string, BuildingDay>()

  constructor(client: CampusClient, store: AccountStore) {
    this.client = client
    for (const campus of campuses) {
      this.preferred[campus] = new Preference<string>(store, 'building/' + campus, teaching[campus][0].code)
    }
  }

  buildings(campus: Campus): Building[] {
    return teaching[campus]
  }

  select(campus: Campus, building: Building): Promise<void> {
    return this.preferred[campus].set(building.code)
  }

  at(campus: Campus, day: Day): BuildingDay {
    const code = this.preferred[campus].value
    const options = teaching[campus]
    const building = options.find((item: Building) => item.code === code) ?? options[0]
    const key = building.code + '/' + day
    let table = this.days.get(key)
    if (!table) {
      table = new BuildingDay(this.client, building, day)
      this.days.set(key, table)
    }
    return table
  }

  startDay(today: Day): void {
    this.days.forEach((entry: BuildingDay, key: string) => {
      if (entry.day < today) {
        this.days.delete(key)
      }
    })
  }
}
