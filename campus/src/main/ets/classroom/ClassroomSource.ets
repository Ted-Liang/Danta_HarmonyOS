import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, dateKey, Day, FailureKind, plainText, ServiceFailure } from 'core'

export interface Room {
  name: string
  seats?: number
  taken: boolean[]
}

interface RoomId {
  id: string
  room: string
}

export function readRooms(directory: string, detail: string): Room[] {
  const status = directory.match(/"status"\s*:\s*(\[[\s\S]*?\])/)
  if (!status) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_rooms_error')))
  }
  const ids = JSON.parse(status[1]) as RoomId[]
  const rooms: Room[] = []
  // 编号来自 daystatus，容量和各节占用在另一张表。按编号关联，两张表的行序可能不同。
  const rows = new Map<string, string>()
  for (const row of detail.split(/["']r\d+["']/)) {
    const cell = row.match(/["']c(\d+)["']/)
    if (cell) {
      rows.set(cell[1], row.slice(row.indexOf(cell[0])))
    }
  }
  for (const entry of ids) {
    const html = rows.get(String(entry.id))
    if (!html) {
      continue
    }
    const capacity = html.match(/>\s*(\d+)\s*</)
    const cells = html.match(/<td\b[^>]*background-color[^>]*>[\s\S]*?<\/td>/gi) ?? []
    // 最后一格是学校网页的操作栏。
    const taken = cells.slice(0, -1).map((cell: string) => plainText(cell).length > 0)
    if (taken.length) {
      rooms.push({ name: entry.room, seats: capacity ? Number(capacity[1]) : undefined, taken })
    }
  }
  if (ids.length && !rooms.length) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_busy_error')))
  }
  return rooms
}

export async function classrooms(client: CampusClient, code: string, day: Day): Promise<Room[]> {
  const source = 'http://10.64.130.6/'
  const query = '?b=' + code + '&day=' + dateKey(day)
  const directory = new rcp.Request(source + 'daystatus.asp' + query)
  const detail = new rcp.Request(source + query + '&c=&p=')
  const pages = await Promise.all([client.query(phrase($r('app.string.campus_room_list')), directory), client.query(phrase($r('app.string.campus_availability')), detail)])
  return readRooms(pages[0].toString() ?? '', pages[1].toString() ?? '')
}
