import { Want } from '@kit.AbilityKit'
import { Service } from 'campus'
import { threadLink, ThreadAddress } from 'core'

export enum Shortcut {
  Pass = 'fudan-qr',
  Schedule = 'timetable',
  Inbox = 'messages'
}

export type Destination = Shortcut | Service.Shuttle | Service.Balance | Service.Electricity | ThreadAddress

function decode(want: Want): Destination | undefined {
  const shortcut = want.parameters?.['danxi.shortcut']
  switch (shortcut) {
    case 'fudan_qr': return Shortcut.Pass
    case 'timetable': return Shortcut.Schedule
    case 'bus': return Service.Shuttle
    case 'balance': return Service.Balance
    case 'power': return Service.Electricity
  }
  const uri = want.uri ?? ''
  const path = uri.match(/^danxi:\/\/(?:forum\/)?([^?#]+?)(?:\/)?(?:[?#].*)?$/)?.[1]
  if (path === Shortcut.Pass || path === Shortcut.Schedule || path === Shortcut.Inbox) {
    return path as Shortcut
  }
  return threadLink(uri)
}

// 冷启动时窗口还未创建，先留下入口，等对应账号就绪再交给导航。
@ObservedV2
export class EntryLink {
  @Trace pending?: Destination

  receive(want: Want): void {
    const target = decode(want)
    if (target !== undefined) {
      this.pending = target
    }
  }
}

export const entryLink = new EntryLink()
