import { atTime, classLength, Day, periods } from 'core'
import { Room } from './ClassroomSource'

function nextOrCurrent(rooms: Room[], day: Day, instant: number): number | undefined {
  const slot = periods.findIndex((start: number) => atTime(day, start + classLength) > instant)
  return slot >= 0 && rooms.some((room: Room) => slot < room.taken.length) ? slot : undefined
}

export function currentPeriod(rooms: Room[], day: Day, instant: number): number | undefined {
  const slot = nextOrCurrent(rooms, day, instant)
  return slot !== undefined && instant >= atTime(day, periods[slot]) ? slot : undefined
}

export function available(rooms: Room[], slot: number): Room[] {
  return rooms.filter((room: Room) => room.taken[slot] === false)
}

export interface Availability {
  slot: number
  free: number
  consecutive?: number
}

export function summary(rooms: Room[], day: Day, instant: number): Availability | undefined {
  const slot = nextOrCurrent(rooms, day, instant)
  if (slot === undefined) {
    return undefined
  }
  const free = available(rooms, slot)
  const next = rooms.some((room: Room) => room.taken.length > slot + 1)
  return { slot, free: free.length, consecutive: next ? available(free, slot + 1).length : undefined }
}
