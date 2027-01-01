import { barcode, canRenew, canRequest, Loan } from '../main/ets/library/Reader'
import { Book, Copy, edition, pageItems, titleOf } from '../main/ets/library/Catalog'
import { freeCourts, Schedule } from '../main/ets/exercise/Venues'
import { describe, expect, it } from '@ohos/hypium'
import { atTime, dayOf, moveItem } from 'core'
import { defaults, Service, wideCard } from '../main/ets/board/CardOrder'
import { Room } from '../main/ets/classroom/ClassroomSource'
import { currentPeriod, summary } from '../main/ets/classroom/RoomAvailability'
import { readingTime } from '../main/ets/electricity/Electricity'
import { readTransactions, signedAmount, Transaction } from '../main/ets/wallet/Statement'
import { LedgerReport, LedgerSeries, Measure } from '../main/ets/wallet/LedgerReport'
import { Ledger, replaceDays } from '../main/ets/wallet/WalletHistory'
import { Period, Scale } from '../main/ets/trends/Period'
import { PowerCalendar, PowerSeries, RecentUsage } from '../main/ets/electricity/PowerSeries'

export default function campusTest() {
  const day = dayOf(2026, 12, 28)

  describe('Library', () => {
    it('readsAnEmptyLoanPageAndTheHistoryFormat', 0, () => {
      expect(pageItems<string>({ list: null })).assertUndefined()
      expect(pageItems<string>({ list: null, total: 0 })?.length).assertEqual(0)
      expect(pageItems<string>({ records: ['高等数学'], totalCount: 1 })?.[0]).assertEqual('高等数学')
    })

    it('usesTheRequestStatusOfEachCopyOfATitle', 0, () => {
      const copy: Copy = { id: '1', barcode: 'B002', temporaryLibraryCode: 'A', temporaryLocationCode: 'A1',
        temporaryLibraryName: '图书馆', temporaryLocationName: '一楼', callNo: 'O13', itemStatusName: '在馆',
        requestFlag: false }
      expect(canRequest(copy)).assertFalse()
      copy.requestFlag = true
      expect(canRequest(copy)).assertTrue()
      copy.barcode = ''
      expect(canRequest(copy)).assertFalse()
    })

    it('offersRenewalForTheBorrowedCopyWithinTheLibraryLimit', 0, () => {
      const loan: Loan = {
        loanLog: { dueDate: '2027-01-06', renewalCount: 0, itemBarcode: 'copy' },
        circulationLoanPolicy: { renewalCount: 1 }
      }
      expect(barcode(loan)).assertEqual('copy')
      expect(canRenew(loan)).assertTrue()
      loan.loanLog.renewalCount++
      expect(canRenew(loan)).assertFalse()
    })

    it('showsTheTitleAndEditionWithoutSearchMarkup', 0, () => {
      const book: Book = { docId: '1', resource_ztm: '<em>高等</em>数学 上册',
        resource_zrz_arr: ['同济大学数学系'], publication_year_int: 2023 }
      expect(titleOf(book)).assertEqual('高等数学 上册')
      expect(edition(book)).assertEqual('同济大学数学系 · 2023')
    })
  })

  describe('Venues', () => {
    it('listsOnlyOpenCourtsWithPlacesOnTheChosenDay', 0, () => {
      const schedule: Schedule = {
        time: [{ id: 8, str_time: '08:00–09:00', start_time: '08:00', end_time: '09:00' }],
        resource: [{ id: 1, name: '甲' }, { id: 2, name: '乙' }, { id: 3, name: '丙' }],
        data: { '2027-01-01': {
          '1': { '8': { status: 0, num: '2' } },
          '2': { '8': { status: 0, num: 0 } },
          '3': { '8': { status: 1, num: 1 } }
        } }
      }
      expect(freeCourts(schedule, '2027-01-01')[0].courts).assertDeepEquals(['甲'])
      expect(freeCourts(schedule, '2027-01-02').length).assertEqual(0)
    })
  })

  describe('CampusBoard', () => {
    it('movesTheFullWidthShuttlePastTwoRowsWithoutChangingTheSavedOrder', 0, () => {
      const saved = defaults()
      const moved = moveItem(saved, 0, 4)
      expect(saved[0].service).assertEqual(Service.Shuttle)
      expect(moved[0].service).assertEqual(Service.Balance)
      expect(moved[3].service).assertEqual(Service.Library)
      expect(moved[4].service).assertEqual(Service.Shuttle)
      expect(moved.filter(card => wideCard(card.service)).length).assertEqual(2)
      expect(moveItem(moved, 4, 0)).assertDeepEquals(saved)
    })
  })

  describe('Classrooms', () => {
    const rooms: Room[] = [
      { name: '101', taken: [false, true] }, { name: '102', taken: [false, false] },
      { name: '103', taken: [true, false] }
    ]

    it('onlyCountsTheSameRoomAcrossPeriods', 0, () => {
      const current = summary(rooms, day, atTime(day, 480))
      expect(current?.free).assertEqual(2)
      expect(current?.consecutive).assertEqual(1)
    })

    it('keepsNextPeriodSeparateFromTheCurrentOne', 0, () => {
      const recess = atTime(day, 525)
      expect(currentPeriod(rooms, day, recess)).assertUndefined()
      expect(summary(rooms, day, recess)?.slot).assertEqual(1)
      expect(currentPeriod(rooms, day, atTime(day, 535))).assertEqual(1)
      expect(summary(rooms, day, atTime(day, 580))).assertUndefined()
    })
  })

  describe('Wallet', () => {
    const jan = dayOf(2027, 1, 1)
    const same = '<tr><td>2026-12-31 23:58:22</td><td>消费</td><td>超市</td><td>−0.10</td></tr>'
    const incoming = '<tr><td>2027-01-01 00:10</td><td>充值</td><td>充值点</td><td>￥1,000.5</td></tr>'
    const payments = readTransactions('<tbody>' + same + same + incoming + '</tbody>')
    const ledger: Ledger = { first: day + 2, through: jan }
    const week = new Period(jan, Scale.Week)
    const now = atTime(jan, 90)
    const report = new LedgerReport(week, payments, [], ledger)

    it('parsesCampusLocalTimeAndCountsEqualChargesInCents', 0, () => {
      expect(payments[0].at).assertEqual(atTime(jan - 1, 1438) + 22000)
      expect(payments[2].at).assertEqual(atTime(jan, 10))
      expect(signedAmount(payments[2].cents)).assertEqual('+1000.50')
      expect(report.spending.count).assertEqual(2)
      expect(report.spending.merchants[0].cents).assertEqual(20)
      expect(report.income.count).assertEqual(1)
      expect(report.total(Measure.Balance)).assertEqual(100030)
      expect(report.days[0].day).assertEqual(jan)
    })

    it('replacesAnOpenDayWithoutDuplicatingItOrLosingAdjacentHistory', 0, () => {
      const previous: Transaction = { at: atTime(jan - 2, 490), cents: -500, merchant: '食堂', type: '消费' }
      const fresh = payments.slice(0, 2)
      const initial = [previous, payments[0], payments[2]]
      const saved = replaceDays(initial, jan - 1, jan - 1, fresh)
      expect(saved).assertDeepEquals([previous, ...payments])
      expect(replaceDays(saved, jan - 1, jan - 1, fresh)).assertDeepEquals(saved)
      expect(replaceDays(saved, jan, jan, [])).assertDeepEquals([previous, ...fresh])
    })

    it('keepsUnrecordedDaysAndFutureDaysSeparateFromDaysWithNoPayments', 0, () => {
      const weekly = new LedgerSeries(report, Measure.Spending, now)
      expect(weekly.samples.map(item => item.value)).assertDeepEquals([undefined, undefined, 0, 0.2, 0, undefined, undefined])
      const dayReport = new LedgerReport(new Period(jan, Scale.Day), payments.slice(2), [], ledger)
      const hourly = new LedgerSeries(dayReport, Measure.Income, now)
      expect(hourly.samples.length).assertEqual(2)
      expect(hourly.samples[0].value).assertEqual(1000.5)
      expect(hourly.samples[1].value).assertEqual(0)
    })

    it('showsOnlyMeasuredBalancesAndMarksPartiallyRecordedMonths', 0, () => {
      const yearly = new LedgerReport(new Period(day, Scale.Year), payments.slice(0, 2),
        [{ at: atTime(day, 490), cents: 700 }, { at: atTime(day, 520), cents: 655 }], ledger)
      const totals = new LedgerSeries(yearly, Measure.Spending, now)
      const balances = new LedgerSeries(yearly, Measure.Balance, now)
      expect(totals.samples[11].days).assertEqual(2)
      expect(totals.samples[11].value).assertEqual(0.2)
      expect(balances.samples[11].value).assertEqual(6.55)
      expect(balances.samples[10].value).assertUndefined()
      expect(new LedgerSeries(report, Measure.Balance, now).nearest(0.5)).assertUndefined()
    })
  })

  describe('Electricity', () => {
    const today = day + 3
    const calendar = new PowerCalendar({
      daily: [{ at: atTime(day, 0), kWh: 0 }, { at: atTime(day + 2, 0), kWh: 3.2 }],
      readings: [{ at: atTime(day, 450), kWh: 5 }, { at: atTime(day, 560), kWh: 55 }]
    }, today)

    it('recordsTheQueryMinuteWhenTheMeterOmitsItsTimestamp', 0, () => {
      const now = atTime(day, 480) + 23000
      expect(readingTime('', now)).assertEqual(atTime(day, 480))
      expect(readingTime('2026-12-28 07:25:00', now)).assertEqual(atTime(day, 445))
    })

    it('keepsZeroBillsAndGapsDistinct', 0, () => {
      const week = new PowerSeries(calendar, new Period(day, Scale.Week), today, false)
      expect(week.samples[0].value).assertEqual(0)
      expect(week.samples[1].value).assertUndefined()
      expect(week.missing).assertEqual(1)
      const recent = new RecentUsage(calendar, today)
      expect(recent.bars[4]).assertEqual(0)
      expect(recent.bars[5]).assertUndefined()
      expect(recent.peak).assertEqual(3.2)
    })

    it('usesBillsForConsumptionAndTheLastReadingForBalance', 0, () => {
      const period = new Period(day, Scale.Year)
      const usage = new PowerSeries(calendar, period, today, false)
      const balance = new PowerSeries(calendar, period, today, true)
      expect(usage.samples[11].value).assertEqual(3.2)
      expect(balance.samples[11].value).assertEqual(55)
      expect(usage.samples[10].value).assertUndefined()
    })
  })
}
