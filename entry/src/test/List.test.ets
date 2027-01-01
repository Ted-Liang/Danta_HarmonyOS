import { CalendarPlan } from 'academic'
import { Service } from 'campus'
import { atTime, dayOf, ThreadAddress } from 'core'
import { calendarManager } from '@kit.CalendarKit'
import { CampusReading, CampusSnapshot } from '../main/ets/widget/CampusSnapshot'
import { CalendarChanges } from '../main/ets/platform/StudyCalendar'
import { describe, expect, it } from '@ohos/hypium'
import { EntryLink, Shortcut } from '../main/ets/navigation/EntryLink'
import { Tab, visibleTabs } from '../main/ets/navigation/MainTabs'

export default function navigationTest() {
  describe('StudyCalendar', () => {
    it('updatesAClassAndKeepsOtherTermsAndPersonalEvents', 0, () => {
      const plan: CalendarPlan = { key: 'classes-1', title: '', name: '', skipped: [], events: [
        { uid: 'a', title: '数学', start: 100, end: 200, location: 'A', description: '' },
        { uid: 'b', title: '英语', start: 300, end: 400, location: 'B', description: '' }
      ] }
      const saved: calendarManager.Event[] = new CalendarChanges(plan, []).additions
      expect(saved.length).assertEqual(2)
      saved[0].id = 1
      saved[1].id = 2
      expect(new CalendarChanges(plan, saved).additions.length).assertEqual(0)
      saved.push({ id: 3, title: '自习', startTime: 1, endTime: 2, type: calendarManager.EventType.NORMAL })
      saved.push({ id: 4, identifier: 'danxi/classes-2/a', startTime: 5, endTime: 6, type: calendarManager.EventType.NORMAL })
      plan.events.pop()
      plan.events[0].location = 'C'
      const changes = new CalendarChanges(plan, saved)
      expect(changes.revisions[0].id).assertEqual(1)
      expect(changes.revisions[0].location?.location).assertEqual('C')
      expect(changes.obsolete.join()).assertEqual('2')
      plan.skipped.push('待定')
      expect(new CalendarChanges(plan, saved).obsolete.length).assertEqual(0)
    })
  })
  describe('Desktop', () => {
    it('showsRemainingBusesOnlyOnTheDayOfTheSchedule', 0, () => {
      const day = dayOf(2026, 12, 31)
      const data: CampusSnapshot = { bus: { route: 'A → B', day, departures: [480, 540] } }
      expect(new CampusReading('bus', data, atTime(day, 490)).value).assertEqual('09:00')
      expect(new CampusReading('bus', data, atTime(day, 541)).finished).assertTrue()
      expect(new CampusReading('bus', data, atTime(day + 1, 470)).value).assertEqual('')
    })
  })
  describe('Navigation', () => {
    it('choosesTabsByIdentityAndVisibility', 0, () => {
      const community = visibleTabs(false, false)
      expect(community.length).assertEqual(2)
      expect(community[0]).assertEqual(Tab.Forum)
      expect(visibleTabs(false, true)[0]).assertEqual(Tab.Reviews)
      expect(visibleTabs(true, true)[2]).assertEqual(Tab.Schedule)
    })

    it('routesEachDesktopCardToItsOwnService', 0, () => {
      const route = new EntryLink()
      route.receive({ parameters: { 'danxi.shortcut': 'timetable' } })
      expect(route.pending).assertEqual(Shortcut.Schedule)
      route.receive({ parameters: { 'danxi.shortcut': 'bus' } })
      expect(route.pending).assertEqual(Service.Shuttle)
      route.receive({ parameters: { 'danxi.shortcut': 'balance' } })
      expect(route.pending).assertEqual(Service.Balance)
      route.receive({ parameters: { 'danxi.shortcut': 'power' } })
      expect(route.pending).assertEqual(Service.Electricity)
    })

    it('opensTheSamePostFromSwiftAndFlutter', 0, () => {
      for (const uri of ['fduhole://navigation/forum-hole?hole-id=42', 'danxi://forum/hole/42',
        'danxi://hole/42', 'danxi:///hole/42']) {
        const route = new EntryLink()
        route.receive({ uri })
        const target = route.pending as ThreadAddress
        expect(target.id).assertEqual(42)
        expect(target.floor).assertUndefined()
      }
    })

    it('keepsTheGlobalReplyIdWhenAnotherLinkArrives', 0, () => {
      const route = new EntryLink()
      route.receive({ uri: 'danxi://forum/hole/42' })
      route.receive({ uri: 'fduhole://navigation/forum-floor?source=desktop&floor-id=105#reply' })
      expect((route.pending as ThreadAddress).id).assertEqual(0)
      expect((route.pending as ThreadAddress).floor).assertEqual(105)
      route.receive({ uri: 'danxi://forum/floor/106/?from=share' })
      expect((route.pending as ThreadAddress).floor).assertEqual(106)
    })

    it('keepsThePendingShortcutUntilThereIsAnotherValidTarget', 0, () => {
      const route = new EntryLink()
      route.receive({ parameters: { 'danxi.shortcut': 'fudan_qr' } })
      route.receive({ uri: 'danxi://floor/0' })
      expect(route.pending).assertEqual(Shortcut.Pass)
      route.receive({ uri: 'danxi://forum/floor/42' })
      expect((route.pending as ThreadAddress).floor).assertEqual(42)
    })
  })
}
