import { util } from '@kit.ArkTS'
import { AccountStore, Preference } from 'core'

export enum Service {
  Shuttle = '校园班车',
  Balance = '校园卡余额',
  Electricity = '寝室余电',
  Classrooms = '空教室',
  Library = '图书馆',
  Notices = '教务处通知',
  Today = '今日课程',
  Dining = '就餐情况',
  Venues = '体育场馆预约',
  Exercise = '体育锻炼',
  Access = '入校权限',
  Shortcut = '快捷方式'
}

export interface Card {
  key: string
  service: Service
  name: string
  link?: string
}

export function shortcut(name: string, link: string, key: string = util.generateRandomUUID()): Card {
  return { key, service: Service.Shortcut, name, link }
}

const initial: Service[] = [Service.Shuttle, Service.Balance, Service.Electricity,
  Service.Classrooms, Service.Library, Service.Notices]

export function services(): Service[] {
  return initial.concat([Service.Today, Service.Dining, Service.Exercise, Service.Venues, Service.Access])
}

export function cardFor(service: Service): Card {
  return { key: service, name: service, service }
}

export function defaults(): Card[] {
  return initial.map(cardFor)
}

export function wideCard(service: Service): boolean {
  return service === Service.Shuttle || service === Service.Notices || service === Service.Today || service === Service.Dining
}

export interface Layout {
  cards: Card[]
  shortcuts: Card[]
}

export function cardPreference(store: AccountStore): Preference<Layout> {
  return new Preference<Layout>(store, 'board', { cards: defaults(), shortcuts: [] })
}
