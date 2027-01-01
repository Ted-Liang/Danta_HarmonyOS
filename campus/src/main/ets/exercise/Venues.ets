import { webview } from '@kit.ArkWeb'
import { Day, dateKey, FailureKind, phrase, Query, ServiceFailure } from 'core'

const origin = 'https://booking.fudan.edu.cn'
const booking = origin + '/reservation'
export const venueDirectory = booking + '/fe/site/special/special?id=48'
export const myBookings = booking + '/fe/site/m_myReservation'

export interface Venue {
  id: number
  name: string
}

interface Listing {
  base: Venue
}

interface VenuePage {
  total: number
  data: Listing[]
}

interface Result<T> {
  e: string | number
  m?: string
  d: T
}

interface TimeSlot {
  id: number
  str_time: string
  start_time: string
  end_time: string
}

interface Capacity {
  status: number
  num: string | number
}

export interface Schedule {
  time: TimeSlot[]
  resource: Venue[]
  data: Record<string, Record<string, Record<string, Capacity>>>
}

export interface Availability {
  period: string
  courts: string[]
}

export function freeCourts(schedule: Schedule, date: string): Availability[] {
  const day = schedule.data[date]
  const result: Availability[] = []
  for (const slot of schedule.time) {
    const courts: string[] = []
    for (const court of schedule.resource) {
      const place = day?.[String(court.id)]?.[String(slot.id)]
      if (place?.status === 0 && Number(place.num) > 0) {
        courts.push(court.name)
      }
    }
    if (courts.length) {
      result.push({ period: slot.str_time || slot.start_time + ' – ' + slot.end_time, courts })
    }
  }
  return result
}

export function bookingPage(venue: Venue): string {
  return booking + '/fe/site/m_launchReservation?id=' + venue.id
}

class DateRange {
  start_date: string
  end_date: string

  constructor(first: Day) {
    this.start_date = dateKey(first)
    this.end_date = dateKey(first + 2)
  }
}

export class Venues {
  readonly directory = new Query<Venue[]>(() => this.list())
  private readonly page: webview.WebviewController

  constructor(page: webview.WebviewController) {
    this.page = page
  }

  slots(venue: Venue, first: Day): Query<Schedule> {
    const range = encodeURIComponent(JSON.stringify(new DateRange(first)))
    const path = '/site/resource/calendar?resource_id=' + venue.id + '&id=' + venue.id + '&collective=0&date=' + range
    return new Query<Schedule>(() => this.read<Schedule>(path))
  }

  private async list(): Promise<Venue[]> {
    const venues: Venue[] = []
    let page = 1
    const path = '/api/topic/resource-list'
    while (true) {
      const query = '?p=' + page + '&attr=%7B%7D&pageSize=100&id=48&hideTime=1&date='
      const result = await this.read<VenuePage>(path + query, '/reservation' + path + 'get')
      venues.push(...result.data.map((row: Listing) => row.base))
      if (!result.data.length || venues.length >= result.total) {
        return venues
      }
      page++
    }
  }

  // 场馆查询沿用当前预约网页的会话。端口只接收本次查询结果，预约和取消由网页处理。
  private async read<T>(path: string, sign: string = ''): Promise<T> {
    const request = JSON.stringify('/reservation' + path)
    const headers = sign ? JSON.stringify({ 'sign-key': sign } as Record<string, string>) : '{}'
    await this.page.runJavaScript(`
      window.addEventListener('message', function receive(event) {
        if (event.data !== 'danxi-venues' || !event.ports.length) return
        window.removeEventListener('message', receive)
        const port = event.ports[0]
        fetch(${request}, { headers: ${headers} })
          .then(res => res.json())
          .then(data => port.postMessage(JSON.stringify(data)))
          .catch(() => port.postMessage(''))
      })
    `)
    const ports = this.page.createWebMessagePorts()
    const raw = await new Promise<string>((done) => {
      ports[0].onMessageEvent((body: webview.WebMessage) => done(body as string))
      this.page.postMessage('danxi-venues', [ports[1]], origin)
    })
    ports[0].close()
    if (!raw) {
      throw new ServiceFailure(FailureKind.Connection, phrase($r('app.string.campus_unavailable')))
    }
    const result = JSON.parse(raw) as Result<T>
    if (String(result.e) !== 'OK' && String(result.e) !== '0') {
      throw new ServiceFailure(FailureKind.Rejected, result.m || phrase($r('app.string.campus_unavailable')))
    }
    return result.d
  }
}
