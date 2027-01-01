import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, readJson, ServiceFailure } from 'core'
import { campusNamed, Route } from '../board/CampusChoice'

export interface Departure extends Route {
  at: number
  opposite?: number
}

interface PublishedRow {
  start: string
  end: string
  stime: string
  etime: string
  arrow: string
}

interface Line {
  lists?: PublishedRow[]
}

interface Schedule {
  data: Line[]
}

interface ScheduleResponse {
  d: Schedule
}

function minute(value: string): number | undefined {
  const time = value?.match(/^(\d{1,2})[:.](\d{2})/)
  return time ? Number(time[1]) * 60 + Number(time[2]) : undefined
}

// 校方时刻表的一行最多给出两次发车。右栏是反向发车，不能当作左栏的到站时间。
export function departures(lines: Line[]): Departure[] {
  const rows: Departure[] = []
  for (const line of lines) {
    if (!Array.isArray(line.lists)) {
      continue
    }
    for (const trip of line.lists) {
      const from = campusNamed(trip.start)
      const to = campusNamed(trip.end)
      if (!from || !to || from === to) {
        continue
      }
      const direction = Number(trip.arrow)
      const forward = direction === 1 || direction === 3 ? minute(trip.stime) : undefined
      const reverse = direction === 1 || direction === 2 ? minute(trip.etime) : undefined
      if (forward !== undefined) {
        rows.push({ from, to, at: forward, opposite: reverse })
      }
      if (reverse !== undefined) {
        rows.push({ from: to, to: from, at: reverse, opposite: forward })
      }
    }
  }
  return rows.sort((a: Departure, b: Departure) => a.at - b.at)
}

export async function loadBuses(client: CampusClient, restDay: boolean): Promise<Departure[]> {
  const url = 'https://zlapp.fudan.edu.cn/fudanbus/wap/default/lists'
  const form = new rcp.MultipartForm({ holiday: restDay ? '1' : '0' })
  const response = await client.query(phrase($r('app.string.campus_buses')), new rcp.Request(url, 'POST', {}, form))
  const data = readJson<ScheduleResponse>(response).d?.data
  if (!data) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_bus_error')))
  }
  return departures(data)
}
