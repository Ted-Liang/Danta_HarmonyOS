import { Campus, Card, cardFor, Layout, Route, Service, shortcut } from 'campus'
import { AccountStore } from 'core'
import { LegacyPreferences } from './LegacyPreferences'

interface DashboardCard {
  internalString: string
  title?: string
  link?: string
  enabled: boolean
}

const services: Record<string, Service> = {
  'bus_feature': Service.Shuttle,
  'ecard_balance_feature': Service.Balance,
  'dorm_electricity_feature': Service.Electricity,
  'empty_classroom_feature': Service.Classrooms,
  'fudan_library_crowdedness_feature': Service.Library,
  'aao_notice_feature': Service.Notices,
  'next_course_feature': Service.Today,
  'dining_hall_crowdedness_feature': Service.Dining,
  'pe_feature': Service.Exercise,
  'welcome_feature': Service.Access
}

function board(source: DashboardCard[]): Layout {
  const cards: Card[] = []
  const shortcuts: Card[] = []
  source.forEach((item: DashboardCard, index: number) => {
    const service = services[item.internalString]
    if (item.internalString === 'custom_card' && item.link && item.title) {
      const link = shortcut(item.title, item.link, 'link-' + index)
      shortcuts.push(link)
      if (item.enabled) {
        cards.push(link)
      }
    } else if (service && item.enabled && !cards.some((card: Card) => card.service === service)) {
      cards.push(cardFor(service))
    }
  })
  return { cards, shortcuts }
}

const campuses: Record<string, Campus> = {
  'HANDAN_CAMPUS': Campus.Handan, 'FENGLIN_CAMPUS': Campus.Fenglin,
  'JIANGWAN_CAMPUS': Campus.Jiangwan, 'ZHANGJIANG_CAMPUS': Campus.Zhangjiang
}

// 旧版保存的是 getTeachingBuildings 的下标。二教排在界面首位，写入时仍是 2。
const buildings: Record<string, string[]> = {
  'HANDAN_CAMPUS': ['HGD', 'HGX', 'H2', 'H3', 'H4', 'H5', 'H6'],
  'FENGLIN_CAMPUS': ['F1', 'F2'], 'JIANGWAN_CAMPUS': ['JA', 'JB'], 'ZHANGJIANG_CAMPUS': ['Z2']
}

interface CampusSelection {
  campus: Campus
  route?: Route
}

export async function importBoard(source: LegacyPreferences, store: AccountStore): Promise<void> {
  const layout = source.json<DashboardCard[]>('dashboard_widgets_json')
  if (layout && !store.read<Layout>('board')) {
    await store.write('board', board(layout))
  }
  const selected = source.read('campus')?.replace('Campus.', '') ?? 'HANDAN_CAMPUS'
  const campus = campuses[selected] ?? Campus.Handan
  const choice: CampusSelection = { campus }
  const route = source.read('harmony_shuttle_route')?.split('/')
  if (route) {
    const from = campuses[route[0]] ?? campus
    const to = campuses[route[1]]
    if (to && from !== to) {
      choice.route = { from, to }
    }
  }
  await store.write('campus', choice)
  for (const name of Object.keys(campuses)) {
    const index = source.read('ec_last_choice.Campus.' + name) ?? (name === selected ? source.read('ec_last_choice') : undefined)
    const code = buildings[name][Number(index)]
    if (code) {
      await store.write('building/' + campuses[name], code)
    }
  }
}
