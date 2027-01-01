import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { clockAt, Day, dayLabel, dayName } from 'core'
import { LoadNotice, Palette, SettingsGroup } from 'design'
import { Breakdown, groupByDay, LedgerDay, Merchant } from './LedgerReport'
import { signedAmount, Transaction } from './Statement'
import { Wallet } from './Wallet'

@ComponentV2
export struct MerchantList {
  @Require @Param summary: Breakdown
  @Require @Param heading: Resource

  build() {
    Column({ space: 14 }) {
      Row() {
        Text(this.heading).fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
        Blank()
        Text($r('app.string.campus_wallet_count', this.summary.count)).fontSize(14).fontColor(Palette.secondary)
      }.width('100%')
      ForEach(this.summary.merchants.slice(0, 3), (item: Merchant) => {
        Column({ space: 7 }) {
          Row({ space: 12 }) {
            Text(item.name).layoutWeight(1).fontSize(15).fontColor(Palette.ink)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text((item.cents / 100).toFixed(2)).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
          }.width('100%')
          Progress({ value: item.cents, total: this.summary.cents, type: ProgressType.Linear })
            .style({ strokeWidth: 5 }).color(Palette.accent).backgroundColor(Palette.field).width('100%')
        }
      })
    }.width('100%').padding(16).backgroundColor(Palette.surface).borderRadius(22)
  }
}

@ComponentV2
export struct DayCard {
  @Require @Param data: LedgerDay

  build() {
    SettingsGroup({ label: dayLabel(this.data.day) + ' ' + dayName(this.data.day) }) {
      ForEach(this.data.items, (item: Transaction) => {
        ListItem() {
          Row({ space: 10 }) {
            Column({ space: 4 }) {
              Text(item.merchant || item.type).fontSize(16).fontColor(Palette.ink)
              Text(clockAt(item.at) + (item.merchant ? '  ' + item.type : '')).fontSize(13).fontColor(Palette.secondary)
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Text(signedAmount(item.cents)).fontSize(17).fontWeight(FontWeight.Medium)
              .fontColor(item.cents > 0 ? Palette.positive : Palette.ink)
          }.padding({ left: 16, right: 16, top: 12, bottom: 12 }).width('100%')
        }
      })
    }
  }
}

@ComponentV2
export struct RecentPayments {
  @Require @Param wallet: Wallet
  @Require @Param today: Day
  @Local private selected: number = 0
  private readonly choices = new SegmentButtonV2Items([
    { text: $r('app.string.campus_recent') },
    { text: $r('app.string.campus_week_past') },
    { text: $r('app.string.campus_fortnight') },
    { text: $r('app.string.campus_month_past') }
  ])
  private readonly list = new ListScroller()

  @Computed
  get days(): LedgerDay[] {
    const end = Math.min(this.wallet.ledger.value?.through ?? this.today, this.today) + 1
    const start = this.today - [30, 7, 15, 30][this.selected] + 1
    const items = this.wallet.history.payments.between(start, end)
    return groupByDay(this.selected === 0 ? items.slice(-10) : items)
  }

  build() {
    Column() {
      TabSegmentButtonV2({ items: this.choices, selectedIndex: this.selected, $selectedIndex: (index: number) => {
        this.selected = index
        this.list.scrollEdge(Edge.Top)
      } }).width('100%')
      List({ scroller: this.list, space: 6 }) {
        if (!this.days.length) {
          ListItem() {
            LoadNotice({ loading: this.wallet.ledger.loading, text: this.wallet.ledger.loading ? '' :
              (this.wallet.ledger.problem || $r('app.string.campus_no_transactions')) })
          }
        }
        Repeat<LedgerDay>(this.days).each((row: RepeatItem<LedgerDay>) => {
          ListItem() {
            DayCard({ data: row.item })
          }
        }).virtualScroll()
      }.layoutWeight(1).width('100%').contentEndOffset(28)
    }.width('100%').height('100%').padding({ left: 16, right: 16 })
  }
}
