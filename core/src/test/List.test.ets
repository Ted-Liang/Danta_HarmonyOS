import { describe, expect, it } from '@ohos/hypium'
import { atTime, campusDay, dateKey, dayOf, weekday } from '../main/ets/CampusTime'
import { threadLink, threadReference } from '../main/ets/ThreadLink'
import { Query } from '../main/ets/Query'
import { afterFailure, Delivery } from '../main/ets/Delivery'
import { FailureKind, ServiceFailure } from '../main/ets/ServiceFailure'

export default function campusTimeTest() {
  describe('CampusCalendar', () => {
    it('usesShanghaiMidnightAcrossYears', 0, () => {
      const midnight = Date.UTC(2026, 11, 31, 16)
      expect(dateKey(campusDay(midnight - 1))).assertEqual('2026-12-31')
      expect(dateKey(campusDay(midnight))).assertEqual('2027-01-01')
      expect(atTime(dayOf(2027, 1, 1), 0)).assertEqual(midnight)
    })

    it('countsSundayAsLastTeachingDay', 0, () => {
      const sunday = dayOf(2027, 1, 3)
      expect(weekday(sunday)).assertEqual(7)
      expect(weekday(sunday + 1)).assertEqual(1)
    })
  })

  describe('ThreadLink', () => {
    it('usesTheSameReferencesAsForumSearch', 0, () => {
      expect(threadReference(threadLink('danxi://forum/hole/23')!)).assertEqual('#23')
      expect(threadReference(threadLink('fduhole://navigation/forum-floor?floor-id=456')!)).assertEqual('##456')
    })

    it('acceptsOnlyPostAndReplyCodesWithTheMatchingId', 0, () => {
      for (const text of ['https://example.org/hole/23', 'danxi://timetable', 'danxi://forum/hole/0',
        'danxi://forum/floor/9007199254740993', 'fduhole://action/forum-hole?hole-id=23',
        'fduhole://navigation/forum-floor?hole-id=23', 'fduhole://navigation/forum-hole?hole-id=23abc']) {
        expect(threadLink(text)).assertUndefined()
      }
    })
  })

  describe('Query', () => {
    it('showsThePreviousReadingWhileRetryingOneSharedRequest', 0, async () => {
      let calls = 0
      const query = new Query<number>(async () => {
        if (++calls === 1) {
          throw new ServiceFailure(FailureKind.Connection, '连接中断')
        }
        return 2
      }, 1)
      await query.refresh()
      expect(query.problem).assertEqual('连接中断')
      const retry = query.retry()
      expect(query.loading).assertTrue()
      expect(query.problem).assertEqual('')
      expect(query.value).assertEqual(1)
      await Promise.all([retry, query.refresh()])
      expect(calls).assertEqual(2)
      expect(query.value).assertEqual(2)
      expect(query.loading).assertFalse()
    })
  })

  describe('Delivery', () => {
    it('distinguishesMissingReceiptFromRejection', 0, () => {
      const missing = new ServiceFailure(FailureKind.Connection, '连接中断')
      const rejected = new ServiceFailure(FailureKind.Rejected, '帖子已锁定')
      expect(afterFailure(missing as Error)).assertEqual(Delivery.Unconfirmed)
      expect(afterFailure(rejected as Error)).assertEqual(Delivery.Editing)
    })
  })
}
