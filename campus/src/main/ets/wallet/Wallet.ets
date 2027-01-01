import { AccountStore, campusDay, CampusClient, Day, Query } from 'core'
import { Balance, currentBalance, transactions } from './Statement'
import { Ledger, WalletHistory } from './WalletHistory'

export class Wallet {
  readonly balance: Query<Balance>
  readonly ledger: Query<Ledger>
  readonly history: WalletHistory

  constructor(client: CampusClient, store: AccountStore) {
    this.history = new WalletHistory(store.records)
    this.balance = new Query<Balance>(async () => {
      const value = await currentBalance(client)
      const last = this.balance.value
      if (last && last.first === undefined) {
        await this.history.observe(last)
      }
      value.first = last?.first ?? campusDay(last?.readAt ?? value.readAt)
      await this.history.observe(value)
      await store.write('balance', value)
      return value
    }, store.read<Balance>('balance'))

    this.ledger = new Query<Ledger>(() => this.sync(client, campusDay()), store.records.read<Ledger>('wallet/ledger'))
  }

  // 最近同步的那天尚未结束。跨日后连同当天一起补齐，每段最多查 30 天。
  private async sync(client: CampusClient, today: Day): Promise<Ledger> {
    let ledger = this.ledger.value
    let start = ledger?.through ?? today - 29
    do {
      const last = Math.min(start + 29, today)
      const items = await transactions(client, start, last)
      ledger = await this.history.save(ledger, start, last, items)
      this.ledger.value = ledger
      start = last + 1
    } while (start <= today)
    return ledger
  }

  refresh(): Promise<void[]> {
    return Promise.all([this.balance.refresh(), this.ledger.refresh()])
  }
}
