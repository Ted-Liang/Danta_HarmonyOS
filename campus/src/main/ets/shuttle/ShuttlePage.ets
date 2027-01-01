import { CardTransition } from '../board/CardTransition'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { clockText, Query } from 'core'
import { IconButton, LoadNotice, pageTitle, Palette, SettingsGroup } from 'design'
import { Campus, CampusChoice, campusLabel } from '../board/CampusChoice'
import { Departure } from './Departure'
import { Shuttles } from './Shuttles'

@ComponentV2
export struct ShuttlePage {
  @Require @Param motion: CardTransition
  @Require @Param bus: Shuttles
  @Local private rest: boolean = false
  @Local private all: boolean = false
  private readonly scroll = new Scroller()
  private readonly days = new SegmentButtonV2Items([
    { text: $r('app.string.campus_weekday') },
    { text: $r('app.string.campus_rest') }
  ])

  aboutToAppear(): void {
    this.changeDay(this.bus.restDay)
  }

  private changeDay(rest: boolean): void {
    this.rest = rest
    const query = rest ? this.bus.weekends : this.bus.weekdays
    if (!query.value) {
      query.refresh()
    }
  }

  @Computed
  get timetable(): Query<Departure[]> {
    return this.rest ? this.bus.weekends : this.bus.weekdays
  }

  @Computed
  get departures(): Departure[] {
    return this.bus.trips(this.timetable)
  }

  @Computed
  get next(): Departure | undefined {
    return this.departures.find((row: Departure) => row.at >= this.bus.minute)
  }

  @Computed
  get rows(): Departure[] {
    return this.all ? this.departures : this.departures.filter((row: Departure) => row.at >= this.bus.minute)
  }

  private async route(from: Campus, to: Campus): Promise<void> {
    try {
      await this.bus.selection.setRoute(from, to)
    } catch {
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.campus_direction') })
    }
  }

  private chooseOrigin(from: Campus): void {
    const options = this.bus.destinations(from)
    const route = this.bus.route
    const to = options.includes(route.to) ? route.to : options.includes(route.from) ? route.from : options[0]
    this.route(from, to)
  }

  build() {
    HdsNavDestination() {
      Scroll(this.scroll) {
        Column({ space: 14 }) {
          TabSegmentButtonV2({ items: this.days, selectedIndex: this.rest ? 1 : 0,
            $selectedIndex: (index: number) => this.changeDay(index === 1) }).width('100%')
          Row({ space: 8 }) {
            CampusChoice({ label: $r('app.string.campus_from'), campus: this.bus.route.from,
              choose: (campus: Campus) => this.chooseOrigin(campus) }).layoutWeight(1)
            IconButton({ icon: $r('sys.symbol.arrow_left_arrow_right'), label: $r('app.string.campus_swap'), selected: true,
              onPress: () => this.route(this.bus.route.to, this.bus.route.from) })
            CampusChoice({ label: $r('app.string.campus_to'), campus: this.bus.route.to,
              choices: this.bus.destinations(this.bus.route.from),
              choose: (campus: Campus) => this.route(this.bus.route.from, campus) }).layoutWeight(1)
          }.width('100%')
          if (this.timetable.problem) {
            LoadNotice({ text: this.timetable.problem,
              action: this.timetable.needsVerification ? $r('app.string.campus_verify') : $r('app.string.campus_reload'),
              onPress: () => this.timetable.retry() })
          } else if (this.timetable.loading) {
            LoadNotice({ loading: true })
          } else if (!this.departures.length) {
            LoadNotice({ text: $r('app.string.campus_no_trips') })
          } else {
            this.details()
          }
        }.width('100%').padding({ left: 16, right: 16, top: 10 })
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%').align(Alignment.Top).contentEndOffset(24)
    }.attributeModifier(this.motion.frame)
    .backgroundColor(Palette.background).bindToScrollable([this.scroll])
    .titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_buses') } }))
  }

  @Builder
  private details() {
    Row() {
      Text(this.all ? $r('app.string.campus_all_trips') : $r('app.string.campus_depart_after', clockText(this.bus.minute)))
        .fontColor(Palette.secondary)
        .fontSize(14)
      Blank()
      Button(this.all ? $r('app.string.campus_future') : $r('app.string.campus_all_trips'),
        { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor(Palette.accent)
        .fontSize(14).onClick(() => this.all = !this.all)
    }.width('100%').padding({ left: 12 })
    if (this.rows.length) {
      SettingsGroup() {
        ListItem() {
          Row() {
            Text($r('app.string.campus_leaving', campusLabel(this.bus.route.from))).width('50%').textAlign(TextAlign.Center)
              .fontColor(Palette.secondary)
              .fontSize(14)
            Text($r('app.string.campus_leaving', campusLabel(this.bus.route.to))).width('50%').textAlign(TextAlign.Center)
              .fontColor(Palette.secondary)
              .fontSize(14)
          }.width('100%').height(44)
        }
        ForEach(this.rows, (row: Departure) => {
          ListItem() {
            Row() {
              Text(clockText(row.at)).width('50%').textAlign(TextAlign.Center).fontSize(18)
                .fontColor(row === this.next && this.rest === this.bus.restDay ? Palette.accent : Palette.ink)
                .fontWeight(FontWeight.Medium)
              Text(row.opposite === undefined ? '—' : clockText(row.opposite)).width('50%')
                .textAlign(TextAlign.Center).fontColor(Palette.secondary).fontSize(17)
            }.width('100%').height(46)
          }
        })
      }
    } else {
      LoadNotice({ text: this.rest === this.bus.restDay ?
        $r('app.string.campus_trips_over') : $r('app.string.campus_empty_trips'),
        action: $r('app.string.campus_all_trips'), onPress: () => this.all = true })
    }
  }
}
