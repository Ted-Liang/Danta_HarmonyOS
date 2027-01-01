import { CardTransition } from '../board/CardTransition'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, CampusClock, VerificationRequired } from 'core'
import { IconButton, LoadNotice, menuIcon, menuOptions, menuStyle, pageTitle, Palette,
  SettingsGroup, SettingsRow, TitleActions } from 'design'
import { roomName } from './Electricity'
import { PowerAccount, RoomLog } from './PowerAccount'
import { fullDate, Scale } from '../trends/Period'
import { ScalePicker } from '../trends/PeriodPicker'
import { PowerReport, RecentCard } from './PowerReport'
import { PowerView, RecordsTarget } from './PowerView'

@ComponentV2
export struct ElectricityPage {
  @Require @Param motion: CardTransition
  @Require @Param account: PowerAccount
  @Require @Param clock: CampusClock
  @Event open: (target: RecordsTarget) => void
  @Event storage: (room: RoomLog) => void
  @Local private view?: PowerView
  private readonly scroll = new Scroller()

  aboutToAppear(): void {
    this.openRoom()
    this.account.refresh()
  }

  @Monitor('account.log')
  private openRoom(): void {
    const log = this.account.log
    if (log) {
      this.view = new PowerView(log, this.clock)
      log.records.refresh()
    }
  }

  build() {
    HdsNavDestination() {
      Scroll(this.scroll) {
        if (this.view) {
          this.report(this.view)
        } else {
          LoadNotice({ loading: this.account.meter.loading, text: this.account.meter.problem,
            action: this.verification ? $r('app.string.campus_verify') : $r('app.string.campus_retry'),
              onPress: () => this.update() }).margin({ top: 8 })
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%')
        .contentEndOffset(26).scrollBar(BarState.Off).align(Alignment.Top)
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_energy') }, stackBuilder: () => { this.actions() } }))
    .attributeModifier(this.motion.frame)
    .backgroundColor(Palette.background).bindToScrollable([this.scroll])
    .onBackPressed(() => {
      if (this.view?.expanded) {
        this.zoom(this.view)
        return true
      }
      return false
    })
  }

  @Builder
  private report(view: PowerView) {
    Column({ space: 12 }) {
      ScalePicker({ selection: view.scale, choose: (scale: Scale) => {
        view.rescale(scale)
        this.scroll.scrollEdge(Edge.Top)
      } })
      if (this.verification) {
        Row({ space: 6 }) {
          Text(this.account.meter.needsVerification ?
            $r('app.string.campus_verify_power') : $r('app.string.campus_verify_history'))
            .fontSize(15).fontColor(Palette.ink).layoutWeight(1)
          Button($r('app.string.campus_verify'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
            .onClick(() => this.account.verify())
        }.width('100%').padding({ left: 16, right: 6, top: 4, bottom: 4 })
          .backgroundColor(Palette.surface).borderRadius(20)
      }
      if (view.log.records.value) {
        PowerReport({ view, enlarge: () => this.zoom(view), records: () => this.open({ view, recent: false }) })
        if (!view.expanded) {
          RecentCard({ view, open: () => this.open({ view, recent: true }) })
          SettingsGroup() {
            SettingsRow({ label: roomName(view.log.room), description: this.status,
              onPress: () => this.storage(view.log) })
          }
        }
      } else {
        LoadNotice({ loading: view.log.records.loading,
          text: view.log.records.problem, action: $r('app.string.campus_read_again'),
          onPress: () => view.log.records.refresh() })
      }
    }.width('100%').padding({ left: 16, right: 16, top: 8 })
  }

  @Computed
  get verification(): boolean {
    return this.account.failure instanceof VerificationRequired
  }

  @Computed
  get status(): string {
    const log = this.view?.log
    if (this.account.failure && !this.verification) {
      return this.account.problem
    }
    if (log?.syncing || this.account.meter.loading) {
      return phrase($r('app.string.campus_updating'))
    }
    return this.view ? phrase($r('app.string.campus_stored_since'), fullDate(this.view.calendar.first)) : ''
  }

  @Builder
  private actions() {
    TitleActions() {
      IconButton({ icon: $r('sys.symbol.dot_grid_2x2'),
        label: $r('app.string.campus_energy_actions') }).bindMenu(this.menu, menuOptions)
    }
  }

  @Builder
  private menu() {
    Menu() {
      MenuItem({ content: this.verification ? $r('app.string.campus_verify') : $r('app.string.campus_update'),
        symbolStartIcon: menuIcon($r('sys.symbol.arrow_clockwise')) })
        .enabled(!this.account.meter.loading && !this.account.log?.syncing).onClick(() => this.update())
      if (this.view) {
        this.links(this.view)
      }
    }.attributeModifier(menuStyle)
  }

  @Builder
  private links(view: PowerView) {
    MenuItem({ content: $r('app.string.campus_records'), symbolStartIcon: menuIcon($r('sys.symbol.list_bullet')) })
      .onClick(() => this.open({ view, recent: false }))
    MenuItem({ content: $r('app.string.campus_local'), symbolStartIcon: menuIcon($r('sys.symbol.externaldrive')) })
      .onClick(() => this.storage(view.log))
  }

  private async update(): Promise<void> {
    if (this.verification) {
      await this.account.verify()
      return
    }
    await this.account.refresh(true)
    const log = this.account.log
    const message = this.account.problem || log?.records.problem || phrase($r('app.string.campus_updated'))
    this.getUIContext().getPromptAction().showToast({ message })
  }

  private zoom(view: PowerView): void {
    view.expanded = !view.expanded
    this.scroll.scrollEdge(Edge.Top)
  }
}
