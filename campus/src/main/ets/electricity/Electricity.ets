import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, atTime, CampusClient, dateKey, dayFrom, FailureKind, readJson, ServiceFailure } from 'core'
import { dataCenter } from '../StudentPortal'

export interface Room {
  id: string
  campus: string
  building: string
  number: string
}

export function roomKey(room: Room): string {
  return JSON.stringify([room.campus, room.building, room.number, room.id])
}

export function roomName(room: Room): string {
  return room.campus + room.building + room.number
}

export interface PowerPoint {
  at: number
  kWh: number
}

export interface Reading extends PowerPoint {
  room: Room
}

interface RoomData {
  roomid: string | number
  xq: string
  ssmc: string
  fjmc: string | number
  fj_surplus: string | number
  fj_update_time?: string
}

interface MeterResponse {
  d?: RoomData
  m?: string
}

interface Bills {
  data: (string | number)[][]
  recordsTotal?: number
  recordsFiltered?: number
}

export interface BillingPage {
  daily: PowerPoint[]
  length: number
  total?: number
  first?: string
}

function value(text: string | number): number {
  if (text == null || !String(text).trim() || !Number.isFinite(Number(text))) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_invalid_power')))
  }
  return Number(text)
}

export async function currentReading(client: CampusClient): Promise<Reading> {
  const url = 'https://zlapp.fudan.edu.cn/fudanelec/wap/default/info'
  const result = readJson<MeterResponse>(await client.query(phrase($r('app.string.campus_power')), new rcp.Request(url)))
  const row = result.d
  if (!row || row.roomid == null || !row.xq || !row.ssmc || row.fjmc == null) {
    throw new ServiceFailure(FailureKind.Rejected, result.m || phrase($r('app.string.campus_no_room')))
  }
  const room: Room = { id: String(row.roomid), campus: row.xq.trim(), building: row.ssmc.trim(),
    number: String(row.fjmc).trim() }
  return { room, at: readingTime(row.fj_update_time, Date.now()), kWh: value(row.fj_surplus) }
}

// 部分电表只返回余额。此时保存本机读到余电的时间，同一分钟内刷新只留最新值。
export function readingTime(stamp: string | undefined, now: number): number {
  if (!stamp?.trim()) {
    return Math.floor(now / 60000) * 60000
  }
  const at = Date.parse(stamp.trim().replace(' ', 'T') + '+08:00')
  if (!Number.isFinite(at)) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_invalid_meter_time')))
  }
  return at
}

export const pageSize = 60

export async function usagePage(client: CampusClient, room: Room, offset: number): Promise<BillingPage> {
  const url = 'https://my.fudan.edu.cn/data_tables/ykt_xszsqyydqk.json'
  const form = new rcp.MultipartForm({ draw: '2', start: String(offset), length: String(pageSize) })
  const response = await client.query(phrase($r('app.string.campus_history')),
    new rcp.Request(url, 'POST', {}, form), dataCenter)
  const bills = readJson<Bills>(response)
  if (!bills.data) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_history_error')))
  }
  const daily: PowerPoint[] = []
  // 历史接口不带 roomid，三个地址字段都相符的记录才能并入这块电表。
  for (const row of bills.data) {
    if (String(row[1]).trim() === room.campus && String(row[2]).trim() === room.building &&
      String(row[3]).trim() === room.number) {
      const stamp = String(row[4]).trim().slice(0, 10)
      const day = dayFrom(stamp)
      if (!Number.isFinite(day) || dateKey(day) !== stamp) {
        throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_invalid_bill')))
      }
      daily.push({ at: atTime(day, 0), kWh: value(row[5]) })
    }
  }
  return { daily, length: bills.data.length, total: bills.recordsFiltered ?? bills.recordsTotal,
    first: bills.data.length ? JSON.stringify(bills.data[0]) : undefined }
}
