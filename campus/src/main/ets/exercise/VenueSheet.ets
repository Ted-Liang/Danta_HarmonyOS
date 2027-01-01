import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { campusDay, dateKey, dayLabel, Query } from 'core'
import { LoadNotice, Palette, SettingsGroup, SettingsRow } from 'design'
import { Availability, bookingPage, freeCourts, Venue, Venues } from './Venues'

@ComponentV2
export struct VenueSheet {
  @Require @Param source: Venues
  @Event open: (address: string) => void
  @Local private keyword: string = ''
  @Local private selected?: Venue
  private readonly scroll = new Scroller()

  aboutToAppear(): void {
    this.source.directory.refresh()
  }

  @Computed
  get filtered(): Venue[] {
    const words = this.keyword.trim().split(/\s+/)
    return this.source.directory.value?.filter((venue: Venue) =>
      words.every((word: string) => venue.name.includes(word))) ?? []
  }

  build() {
    Scroll(this.scroll) {
      Column({ space: 12 }) {
        if (this.selected) {
          VenueTimes({ source: this.source, venue: this.selected, open: this.open,
            back: () => this.selected = undefined })
        } else {
          this.directory(this.source.directory)
        }
      }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 24 })
    }.width('100%').height('100%').align(Alignment.Top)
  }

  @Builder
  private directory(list: Query<Venue[]>) {
    Search({ value: this.keyword, placeholder: $r('app.string.campus_venue_search') })
      .fontColor(Palette.ink).height(40).backgroundColor(Palette.surface)
      .onChange((word: string) => this.keyword = word)
    if (list.problem || list.loading || !this.filtered.length) {
      LoadNotice({ loading: list.loading, text: list.problem || $r('app.string.campus_venue_empty'),
        action: list.problem ? $r('app.string.campus_retry') : '',
        onPress: () => list.retry() })
    }
    if (this.filtered.length) {
      SettingsGroup() {
        ForEach(this.filtered, (venue: Venue) => {
          SettingsRow({ label: venue.name, onPress: () => {
            this.getUIContext().getFocusController().clearFocus()
            this.selected = venue
            this.scroll.scrollEdge(Edge.Top)
          } })
        }, (venue: Venue) => String(venue.id))
      }
    }
  }
}

@ComponentV2
struct VenueTimes {
  @Require @Param venue: Venue
  @Require @Param source: Venues
  @Event back: () => void
  @Event open: (address: string) => void
  @Local private index: number = 0
  // 预约平台按三天开放场地，切换日期直接从这批时段里取。
  private readonly first = campusDay()
  private readonly times = this.source.slots(this.venue, this.first)
  private readonly days = new SegmentButtonV2Items([
    { text: dayLabel(this.first) }, { text: dayLabel(this.first + 1) }, { text: dayLabel(this.first + 2) }
  ])

  aboutToAppear(): void {
    this.times.refresh()
  }

  @Computed
  get available(): Availability[] {
    return this.times.value ? freeCourts(this.times.value, dateKey(this.first + this.index)) : []
  }

  build() {
    Column({ space: 12 }) {
      SettingsGroup() {
        SettingsRow({ label: this.venue.name, valueText: $r('app.string.campus_venue_list'), onPress: this.back })
      }
      TabSegmentButtonV2({ items: this.days, selectedIndex: this.index,
        $selectedIndex: (value: number) => this.index = value }).width('100%')
      if (this.available.length) {
        SettingsGroup() {
          ForEach(this.available, (row: Availability) => {
            SettingsRow({ label: row.period, description: row.courts.join(' · '), arrow: false })
          })
        }
      } else {
        LoadNotice({ loading: this.times.loading, text: this.times.problem || $r('app.string.campus_slots_empty'),
          action: $r('app.string.campus_retry'), onPress: () => this.times.refresh() })
      }
      Button($r('app.string.campus_venue_open')).backgroundColor(Palette.accent)
        .onClick(() => this.open(bookingPage(this.venue)))
    }.width('100%')
  }
}
