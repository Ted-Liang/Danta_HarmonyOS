import { phrase } from 'core'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { pageTitle, Palette } from 'design'
import { Gpa, RankEntry, Standings } from './Gpa'

@ComponentV2
export struct GpaPage {
  @Require @Param gpa: Gpa
  @Local private major: boolean = false
  private readonly list = new Scroller()
  private readonly options = new SegmentButtonV2Items([
    { text: $r('app.string.academic_overall') },
    { text: $r('app.string.academic_major') }
  ])

  @Computed
  get table(): Standings {
    return this.major && this.gpa.withinMajor ? this.gpa.withinMajor : this.gpa.overall
  }

  @Computed
  get cohort(): string {
    const year = this.gpa.classYear ? phrase($r('app.string.academic_class_year'), this.gpa.classYear) : ''
    return [year, this.major ? this.table.mine?.major : this.gpa.department].join('  ').trim()
  }

  build() {
    HdsNavDestination() {
      Column({ space: 12 }) {
        if (this.gpa.withinMajor) {
          TabSegmentButtonV2({ items: this.options, selectedIndex: this.major ? 1 : 0,
            $selectedIndex: (index: number) => {
              this.major = index === 1
              this.list.scrollEdge(Edge.Top)
            } }).width('100%')
        }
        if (this.table.mine) {
          this.summary()
        } else if (this.cohort) {
          Text(this.cohort).fontColor(Palette.secondary).fontSize(15)
        }
        if (this.table.rows.length) {
          Column() {
            RankLine()
            List({ scroller: this.list }) {
              Repeat<RankEntry>(this.table.rows).each((item: RepeatItem<RankEntry>) => {
                ListItem() {
                  RankLine({ entry: item.item })
                }
              }).virtualScroll()
            }.divider({ strokeWidth: '1px', color: Palette.separator, startMargin: 12, endMargin: 12 })
              .width('100%').layoutWeight(1)
          }.width('100%').layoutWeight(1).backgroundColor(Palette.surface).borderRadius(20).clip(true)
        } else {
          Text($r('app.string.academic_rank_empty')).fontSize(15).fontColor(Palette.secondary).margin({ top: 32 })
        }
      }.width('100%').height('100%').padding({ left: 16, right: 16, top: 8, bottom: 16 })
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.academic_gpa_rank') } }))
      .backgroundColor(Palette.background)
  }

  @Builder
  private summary() {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 8 }) {
        if (this.cohort) {
          Text(this.cohort).fontSize(14).fontColor(Palette.secondary)
        }
        Row() {
          Metric({ label: $r('app.string.academic_gpa'), value: this.table.mine?.points?.toFixed(2) ?? '—' })
          Metric({ label: $r('app.string.academic_rank'), value: this.table.mine?.place ?
            this.table.mine.place + ' / ' + this.table.count : '—' })
          Metric({ label: $r('app.string.academic_percentile'), value: this.table.mine?.percentile ?? '—' })
        }.width('100%')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
    }.backgroundColor(Palette.surface).borderRadius(20).width('100%')
      .accessibilityDescription($r('app.string.academic_rank_jump'))
      .onClick(() => this.list.scrollToIndex(this.table.rows.findIndex((row: RankEntry) => row.mine), true, ScrollAlign.CENTER))
  }
}

@ComponentV2
struct Metric {
  @Require @Param label: Resource
  @Require @Param value: string

  build() {
    Column({ space: 3 }) {
      Text(this.value).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
        .maxFontSize(21).minFontSize(14).maxLines(1)
      Text(this.label).fontSize(13).fontColor(Palette.secondary)
    }.layoutWeight(1).alignItems(HorizontalAlign.Start)
  }
}

@Extend(Text) function rankField(entry: RankEntry | undefined, weight: number, major: boolean = false) {
  .fontColor(entry ? (entry.mine ? Palette.accent : Palette.ink) : Palette.secondary)
  .fontWeight(entry?.mine ? FontWeight.Bold : FontWeight.Regular)
  .textAlign(major ? TextAlign.Start : TextAlign.Center)
  .layoutWeight(weight).maxFontSize(entry ? 14 : 13).minFontSize(11).maxLines(major ? 3 : 1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@ComponentV2
struct RankLine {
  @Param entry: RankEntry | undefined = undefined

  build() {
    Row({ space: 4 }) {
      Text(this.entry ? (this.entry.place?.toString() ?? '—') : $r('app.string.academic_rank'))
        .rankField(this.entry, 0.9)
      Text() {
        if (this.entry?.mine) {
          Span($r('app.string.academic_rank_me'))
          Span(' · ')
        }
        Span(this.entry ? (this.entry.major || '—') : $r('app.string.academic_table_major'))
      }.rankField(this.entry, 2.25, true)
      Text(this.entry ? (this.entry.points?.toFixed(2) ?? '—') : $r('app.string.academic_table_points'))
        .rankField(this.entry, 1.1)
      Text(this.entry ? (this.entry.credits?.toString() ?? '—') : $r('app.string.academic_table_credits'))
        .rankField(this.entry, 1.1)
      Text(this.entry ? this.entry.percentile : $r('app.string.academic_percentile'))
        .rankField(this.entry, 1.55)
    }.width('100%').padding({ left: 10, right: 10, top: 11, bottom: 11 })
      .constraintSize({ minHeight: this.entry ? 48 : 42 })
      .backgroundColor(this.entry?.mine ? Palette.tint : Color.Transparent)
  }
}
