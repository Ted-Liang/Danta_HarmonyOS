import { CardTransition } from '../board/CardTransition'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { CampusClock, Day, dayLabel, pickedDay, pickerDate } from 'core'
import { touch, LoadNotice, pageTitle, Palette, sheet } from 'design'
import { Campus, CampusChoice } from '../board/CampusChoice'
import { Building, BuildingDay, Classrooms } from './BuildingDay'
import { Room } from './ClassroomSource'
import { available, currentPeriod } from './RoomAvailability'
import { RoomDetail, RoomRow } from './RoomRow'

const filterHeight = 174

@ComponentV2
export struct ClassroomsPage {
  @Require @Param motion: CardTransition
  @Require @Param home: Campus
  @Require @Param clock: CampusClock
  @Require @Param source: Classrooms
  @Local private campus: Campus = this.home
  @Local private date?: Day
  @Local private onlyFree: boolean = false
  @Local private selected?: Room
  private readonly list = new Scroller()
  private readonly buildings = new Scroller()

  @Computed
  get day(): Day {
    return this.date ?? this.clock.today
  }

  @Computed
  get table(): BuildingDay {
    return this.source.at(this.campus, this.day)
  }

  @Computed
  get slot(): number | undefined {
    return this.day === this.clock.today ?
      currentPeriod(this.table.rooms.value ?? [], this.day, this.clock.now) : undefined
  }

  @Computed
  get rooms(): Room[] {
    const rows = this.table.rooms.value ?? []
    return this.onlyFree && this.slot !== undefined ? available(rows, this.slot) : rows
  }

  aboutToAppear(): void {
    if (!this.table.rooms.value) {
      this.table.rooms.refresh()
    }
  }

  @Monitor('table')
  changed(): void {
    this.list.scrollEdge(Edge.Top)
    this.table.rooms.refresh()
  }

  private chooseDay(): void {
    this.getUIContext().showDatePickerDialog({
      enableHapticFeedback: touch.enabled,
      start: pickerDate(this.clock.today), end: pickerDate(this.clock.today + 14), selected: pickerDate(this.day),
      onDateAccept: (date: Date) => {
        const day = pickedDay(date)
        this.date = day === this.clock.today ? undefined : day
      }
    })
  }

  private async select(building: Building): Promise<void> {
    try {
      await this.source.select(this.campus, building)
    } catch {
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.campus_building_error') })
    }
  }

  build() {
    HdsNavDestination() {
      List({ space: 9, scroller: this.list }) {
        if (this.table.rooms.problem) {
          ListItem() {
            LoadNotice({ text: this.table.rooms.problem,
              action: this.table.rooms.needsVerification ? $r('app.string.campus_verify') : $r('app.string.campus_retry'),
              onPress: () => this.table.rooms.retry() })
          }
        } else if (this.table.rooms.loading && !this.table.rooms.value) {
          ListItem() { LoadNotice({ loading: true }) }
        } else if (!this.rooms.length) {
          ListItem() {
            LoadNotice({ text: this.table.rooms.value?.length ? $r('app.string.campus_all_busy') : $r('app.string.campus_no_rooms') })
          }
        } else {
          ForEach(this.rooms, (room: Room) => {
            ListItem() {
              RoomRow({ room, slot: this.slot, open: () => this.selected = room })
            }
          })
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentStartOffset(8).width('100%').height('100%').padding({ left: 16, right: 16 })
      .contentEndOffset(22)
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_rooms') },
      bottomBuilder: { builder: () => { this.controls() }, height: filterHeight } }))
    .attributeModifier(this.motion.frame)
    .backgroundColor(Palette.background).bindToScrollable([this.list])
    .bindSheet(!!this.selected, this.detail,
      sheet(this.selected?.name ?? $r('app.string.campus_room'), () => this.selected = undefined,
      SheetSize.FIT_CONTENT))
  }

  @Builder
  private detail() {
    if (this.selected) {
      RoomDetail({ room: this.selected, day: this.day })
    }
  }

  @Builder
  private controls() {
    Column() {
      Row({ space: 8 }) {
        CampusChoice({ campus: this.campus,
          label: this.home === this.campus ? $r('app.string.campus_here') : $r('app.string.campus_change_campus'),
          choose: (campus: Campus) => {
            this.campus = campus
            this.buildings.scrollEdge(Edge.Start)
          } }).layoutWeight(1)
        Column({ space: 4 }) {
          Text($r('app.string.campus_date')).fontColor(Palette.secondary).fontSize(13)
          Row() {
            Text(dayLabel(this.day)).fontColor(Palette.ink).fontWeight(FontWeight.Medium).fontSize(16)
            Blank()
            SymbolGlyph($r('sys.symbol.calendar')).fontColor([Palette.accent]).fontSize(16)
          }.width('100%')
        }.alignItems(HorizontalAlign.Start).backgroundColor(Palette.surface).borderRadius(20).layoutWeight(1)
        .padding({ left: 14, right: 14, top: 10, bottom: 10 }).constraintSize({ minHeight: 68 })
        .onClick(() => this.chooseDay())
      }.padding({ left: 16, right: 16 }).width('100%')
      Scroll(this.buildings) {
        Row({ space: 7 }) {
          ForEach(this.source.buildings(this.campus), (building: Building) => {
            Button(building.name).height(36).padding({ left: 16, right: 16 }).fontSize(14)
              .fontColor(this.table.building.code === building.code ? Palette.onAccent : Palette.ink)
              .backgroundColor(this.table.building.code === building.code ? Palette.accent : Palette.surface)
              .onClick(() => this.select(building))
          }, (building: Building) => building.code)
        }.padding({ left: 16, right: 16 })
      }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).align(Alignment.Start).width('100%').height(56)
      Row({ space: 9 }) {
        Text($r('app.string.campus_room')).fontWeight(FontWeight.Medium).fontSize(14).fontColor(Palette.ink)
        this.legend(false)
        this.legend(true)
        Blank()
        if (this.slot !== undefined) {
          Row({ space: 4 }) {
            SymbolGlyph(this.onlyFree ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.circle'))
              .fontSize(16).fontColor([Palette.accent])
            Text($r('app.string.campus_available_now')).fontColor(Palette.accent).fontSize(13)
          }.height(44).onClick(() => this.onlyFree = !this.onlyFree).accessibilityGroup(true)
            .accessibilityChecked(this.onlyFree)
        }
      }.width('100%').height(44).padding({ left: 18, right: 18 })
    }.width('100%').height(filterHeight).justifyContent(FlexAlign.End)
  }

  @Builder
  private legend(busy: boolean) {
    Row({ space: 4 }) {
      Rect().width(10).height(10).radius(busy ? 2 : 4).fill(busy ? Palette.negative : Palette.positive)
      Text(busy ? $r('app.string.campus_busy') : $r('app.string.campus_free')).fontSize(12).fontColor(Palette.secondary)
    }
  }
}
