import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, ServiceFailure } from 'core'
import { Campus, campuses } from '../board/CampusChoice'
import { dataCenter } from '../StudentPortal'

export interface DiningHall {
  name: string
  present: number
  capacity: number
}

export interface DiningArea {
  campus: Campus
  halls: DiningHall[]
}

// 数据中心按校区顺序连续输出三列，分别为餐厅名、在场人数和容量。
export async function diningTraffic(client: CampusClient): Promise<DiningArea[]> {
  const response = await client.query(phrase($r('app.string.campus_dining')), new rcp.Request(dataCenter + 'simple_list/stqk'))
  const html = response.toString() ?? ''
  const scripts = html.match(/<script\b[^>]*>[\s\S]*?<\/script>/gi) ?? []
  for (const script of scripts) {
    const lists = script.replace(/\\n/g, '-').match(/\[[^\[\]]*\]/g) ?? []
    if (lists.length < 3 * campuses.length) {
      continue
    }
    return campuses.map((campus: Campus, index: number): DiningArea => {
      const start = index * 3
      const names = JSON.parse(lists[start].replace(/'/g, '"')) as string[]
      const present = JSON.parse(lists[start + 1].replace(/'/g, '"')) as string[]
      const capacity = JSON.parse(lists[start + 2].replace(/'/g, '"')) as string[]
      const halls = names.map((name: string, i: number): DiningHall =>
        ({ name, present: Number(present[i]), capacity: Number(capacity[i]) }))
      return { campus, halls: halls.filter((hall: DiningHall) => hall.capacity > 0 && hall.present >= 0) }
    })
  }
  throw new ServiceFailure(FailureKind.Response, html.includes('仅') ?
    phrase($r('app.string.campus_meal_time')) : phrase($r('app.string.campus_empty_halls')))
}
