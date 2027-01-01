import { AccountRecords, atTime, campusDay, Day } from 'core'
import { monthStart } from '../trends/Period'
import { Balance, MoneyPoint, Transaction } from './Statement'

export interface Ledger {
  first: Day
  through: Day
  latest?: Transaction
}

// 本月流水和余额分开存储，两项请求可独立完成。翻到往月时再读取对应月份。
class Months<T extends MoneyPoint> {
  private readonly records: AccountRecords
  private readonly prefix: string
  private readonly loaded = new Map<Day, T[]>()

  constructor(records: AccountRecords, prefix: string) {
    this.records = records
    this.prefix = prefix
  }

  read(month: Day): T[] {
    let items = this.loaded.get(month)
    if (!items) {
      items = this.records.read<T[]>(this.prefix + month) ?? []
      this.loaded.set(month, items)
    }
    return items
  }

  async save(month: Day, items: T[]): Promise<void> {
    await this.records.write(this.prefix + month, items)
    this.loaded.set(month, items)
  }

  between(first: Day, end: Day): T[] {
    const from = atTime(first, 0)
    const until = atTime(end, 0)
    const items: T[] = []
    for (let month = monthStart(first); month < end; month = monthStart(month, 1)) {
      items.push(...this.read(month).filter((item: T) => item.at >= from && item.at < until))
    }
    return items
  }
}

export function replaceDays(existing: Transaction[], start: Day, last: Day, fresh: Transaction[]): Transaction[] {
  const from = atTime(start, 0)
  const until = atTime(last + 1, 0)
  return existing.filter((item: Transaction) => item.at < from)
    .concat(fresh, existing.filter((item: Transaction) => item.at >= until))
}

export class WalletHistory {
  readonly balances: Months<MoneyPoint>
  readonly payments: Months<Transaction>
  private readonly records: AccountRecords

  constructor(records: AccountRecords) {
    this.records = records
    this.balances = new Months<MoneyPoint>(records, 'wallet/balances/')
    this.payments = new Months<Transaction>(records, 'wallet/payments/')
  }

  async observe(balance: Balance): Promise<void> {
    const day = campusDay(balance.readAt)
    const month = monthStart(day)
    const readings = this.balances.read(month)
    const last = readings[readings.length - 1]
    const cents = Math.round(Number(balance.amount) * 100)
    if (!last || campusDay(last.at) !== day || last.cents !== cents) {
      const point: MoneyPoint = { at: balance.readAt, cents }
      await this.balances.save(month, readings.concat(point))
    }
  }

  async save(previous: Ledger | undefined, start: Day, last: Day, fresh: Transaction[]): Promise<Ledger> {
    for (let month = monthStart(start); month <= last; month = monthStart(month, 1)) {
      const changes = fresh.filter((item: Transaction) => monthStart(campusDay(item.at)) === month)
      const items = replaceDays(this.payments.read(month), start, last, changes)
      await this.payments.save(month, items)
    }
    const prior = previous?.latest
    const latest = fresh[fresh.length - 1] ?? (prior && campusDay(prior.at) < start ? prior : undefined)
    const result: Ledger = { first: previous?.first ?? start, through: last, latest }
    await this.records.write('wallet/ledger', result)
    return result
  }
}
