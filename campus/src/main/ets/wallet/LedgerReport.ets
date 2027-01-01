import { atTime, campusDay, Day } from 'core'
import { Period, Scale } from '../trends/Period'
import { IntervalValue, TrendSeries } from '../trends/TrendSeries'
import { Balance, MoneyPoint, Transaction } from './Statement'
import { Ledger } from './WalletHistory'

export enum Measure {
  Spending,
  Income,
  Balance
}

export interface LedgerDay {
  day: Day
  items: Transaction[]
}

export interface Merchant {
  name: string
  cents: number
}

export function groupByDay(payments: Transaction[]): LedgerDay[] {
  const days: LedgerDay[] = []
  let group: LedgerDay | undefined
  for (let i = payments.length - 1; i >= 0; i--) {
    const item = payments[i]
    const day = campusDay(item.at)
    if (!group || group.day !== day) {
      group = { day, items: [] }
      days.push(group)
    }
    group.items.push(item)
  }
  return days
}

export class Breakdown {
  readonly count: number
  readonly cents: number = 0
  readonly merchants: Merchant[]

  constructor(items: Transaction[]) {
    this.count = items.length
    const totals = new Map<string, Merchant>()
    for (const item of items) {
      const name = item.merchant || item.type
      const merchant: Merchant = totals.get(name) ?? { name, cents: 0 }
      merchant.cents += Math.abs(item.cents)
      totals.set(name, merchant)
      this.cents += Math.abs(item.cents)
    }
    this.merchants = Array.from(totals.values()).sort((a: Merchant, b: Merchant) => b.cents - a.cents)
  }
}

export class LedgerReport {
  readonly days: LedgerDay[]
  readonly spending: Breakdown
  readonly income: Breakdown
  readonly payments: Transaction[]
  readonly readings: MoneyPoint[]
  readonly balance?: MoneyPoint
  readonly period: Period
  readonly first: Day
  readonly last: Day

  constructor(period: Period, payments: Transaction[], readings: MoneyPoint[], ledger?: Ledger, balance?: Balance) {
    this.period = period
    this.first = Math.max(period.start, ledger?.first ?? period.end)
    this.last = Math.min(period.end - 1, ledger?.through ?? period.start - 1)
    this.payments = payments
    this.readings = readings
    this.balance = readings[readings.length - 1]
    if (balance && campusDay(balance.readAt) >= period.start && campusDay(balance.readAt) < period.end) {
      this.balance = { at: balance.readAt, cents: Math.round(Number(balance.amount) * 100) }
    }
    this.days = groupByDay(payments)
    this.spending = new Breakdown(payments.filter((item: Transaction) => item.cents < 0))
    this.income = new Breakdown(payments.filter((item: Transaction) => item.cents > 0))
  }

  get covered(): boolean {
    return this.first <= this.last
  }

  total(measure: Measure): number | undefined {
    if (!this.covered) {
      return undefined
    }
    if (measure === Measure.Balance) {
      return this.income.cents - this.spending.cents
    }
    return measure === Measure.Spending ? this.spending.cents : this.income.cents
  }
}

export class LedgerSeries extends TrendSeries {
  constructor(report: LedgerReport, measure: Measure, now: number) {
    super(report.period, measure === Measure.Balance)
    const start = report.period.start
    if (this.scale === Scale.Day && this.levels) {
      for (const item of report.readings) {
        this.samples.push({ at: item.at, value: item.cents / 100, x: (item.at - atTime(start, 0)) / 86400000 })
      }
      return
    }

    // 流水按时刻升序保存。消费、入账分段求和，余额取区间内最后的实测值。
    const source: MoneyPoint[] = this.levels ? report.readings : report.payments
    let index = 0
    const read = (until: number): IntervalValue => {
      let sum = 0
      let latest: MoneyPoint | undefined
      while (index < source.length && source[index].at < until) {
        const item = source[index++]
        if (this.levels) {
          latest = item
        } else {
          sum += measure === Measure.Spending ? Math.max(0, -item.cents) : Math.max(0, item.cents)
        }
      }
      if (this.levels) {
        return { at: latest?.at, value: latest ? latest.cents / 100 : undefined }
      }
      return { value: sum / 100 }
    }

    if (this.scale === Scale.Day) {
      if (report.covered) {
        for (let hour = 0; hour < 24 && atTime(start, hour * 60) <= now; hour++) {
          const part = read(atTime(start, (hour + 1) * 60))
          this.samples.push({ x: hour / 24, at: atTime(start, hour * 60), value: part.value })
        }
      }
    } else {
      this.intervals(report.period, (day: Day, end: Day): IntervalValue => {
        const part = read(atTime(end, 0))
        if (!this.levels) {
          const count = Math.min(end, report.last + 1) - Math.max(day, report.first)
          if (count <= 0) {
            return {}
          }
          if (count < Math.min(end, campusDay(now) + 1) - day) {
            part.days = count
          }
        }
        return part
      })
    }
  }
}
