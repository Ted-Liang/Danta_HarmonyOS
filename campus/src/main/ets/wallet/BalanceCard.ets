import { clockAt } from 'core'
import { Caption, CardStatus, Metric } from '../board/CardContent'
import { signedAmount } from './Statement'
import { Wallet } from './Wallet'

@ComponentV2
export struct BalanceCard {
  @Require @Param wallet: Wallet

  @Computed
  get latest(): ResourceStr {
    const charge = this.wallet.ledger.value?.latest
    const balance = this.wallet.balance.value
    if (charge && !this.wallet.balance.problem) {
      return (charge.merchant || charge.type) + '  ' + signedAmount(charge.cents)
    }
    return balance ? $r('app.string.campus_last_read', clockAt(balance.readAt)) : ''
  }

  build() {
    Column() {
      if (this.wallet.balance.value) {
        Metric({ valueText: this.wallet.balance.value.amount, unit: $r('app.string.campus_yuan') })
        Caption({ text: this.latest })
      } else {
        CardStatus({ loading: this.wallet.balance.loading, problem: this.wallet.balance.problem })
      }
    }.width('100%')
  }
}
