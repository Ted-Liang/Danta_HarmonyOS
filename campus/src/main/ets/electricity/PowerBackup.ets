import { phrase, atTime, campusDay, FailureKind, ServiceFailure } from 'core'
import { PowerPoint, Room, roomKey } from './Electricity'
import { Archive, PowerData } from './ElectricityHistory'

export function exportPower(owner: string, room: Room, data: PowerData): string {
  const archive: Archive = { version: 1, owner, room, daily: data.daily, readings: data.readings }
  return JSON.stringify(archive)
}

function missing(items: PowerPoint[], known: PowerPoint[], daily: boolean): PowerPoint[] {
  const seen = new Set<number>(known.map((point: PowerPoint) => point.at))
  const extra: PowerPoint[] = []
  for (const point of items) {
    if (!Number.isSafeInteger(point?.at) || point.at <= 0 || point.at > Date.now() || !Number.isFinite(point.kWh) ||
      (daily && (point.at !== atTime(campusDay(point.at), 0) || point.kWh < 0))) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_invalid_backup')))
    }
    if (!seen.has(point.at)) {
      seen.add(point.at)
      extra.push(point)
    }
  }
  return extra
}

export function importPower(text: string, owner: string, room: Room, current: PowerData): PowerData {
  let archive: Archive
  try {
    archive = JSON.parse(text) as Archive
  } catch {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_choose_backup')))
  }
  if (archive?.version !== 1 || !archive.room || !Array.isArray(archive.daily) || !Array.isArray(archive.readings)) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_backup_format')))
  }
  if (archive.owner !== owner || roomKey(archive.room) !== roomKey(room)) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_backup_room')))
  }
  return { daily: missing(archive.daily, current.daily, true), readings: missing(archive.readings, current.readings, false) }
}
