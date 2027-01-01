import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, campusDay, ServiceFailure } from 'core'
import { LoadNotice, pageTitle, Palette, SettingsGroup, SettingsRow } from 'design'
import { roomName } from './Electricity'
import { PowerData } from './ElectricityHistory'
import { RoomLog } from './PowerAccount'
import { exportPower, importPower } from './PowerBackup'
import { fullDate } from '../trends/Period'

@ComponentV2
export struct PowerStorage {
  @Require @Param log: RoomLog
  @Require @Param write: (text: string) => Promise<boolean>
  @Require @Param read: () => Promise<string | undefined>
  private readonly scroll = new Scroller()

  build() {
    HdsNavDestination() {
      Scroll(this.scroll) {
        if (this.log.records.value) {
          this.storage()
        } else {
          LoadNotice({ loading: this.log.records.loading, text: this.log.records.problem,
            action: $r('app.string.campus_read_again'), onPress: () => this.log.records.refresh() })
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).contentEndOffset(24)
        .width('100%').height('100%').align(Alignment.Top)
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_local') } }))
      .backgroundColor(Palette.background).bindToScrollable([this.scroll])
  }

  @Builder
  private storage() {
    Column({ space: 12 }) {
      SettingsGroup({ label: roomName(this.log.room) }) {
        SettingsRow({ label: $r('app.string.campus_earliest'), valueText: this.earliest, arrow: false })
        SettingsRow({ label: $r('app.string.campus_latest'), valueText: this.latest, arrow: false })
        SettingsRow({ label: $r('app.string.campus_daily'),
          valueText: $r('app.string.campus_days', this.log.records.value?.daily.length), arrow: false })
        SettingsRow({ label: $r('app.string.campus_readings'),
          valueText: $r('app.string.campus_read_count', this.log.records.value?.readings.length), arrow: false })
      }
      Text($r('app.string.campus_stored'))
        .fontSize(13).fontColor(Palette.secondary).padding({ left: 14, right: 14 })
      SettingsGroup({ label: $r('app.string.campus_backup') }) {
        SettingsRow({ label: $r('app.string.campus_export'), onPress: () => this.backup() })
        SettingsRow({ label: $r('app.string.campus_merge_from'),
          description: $r('app.string.campus_fill'), onPress: () => this.choose() })
      }
    }.width('100%').padding({ left: 16, right: 16 })
  }

  @Computed
  get earliest(): string {
    const data = this.log.records.value
    const at = Math.min(data?.daily[0]?.at ?? Infinity, data?.readings[0]?.at ?? Infinity)
    return Number.isFinite(at) ? fullDate(campusDay(at)) : '—'
  }

  @Computed
  get latest(): string {
    const bills = this.log.records.value?.daily
    return bills?.length ? fullDate(campusDay(bills[bills.length - 1].at)) : '—'
  }

  private async backup(): Promise<void> {
    const log = this.log
    try {
      const data = await log.history.read(log.room)
      if (await this.write(exportPower(log.history.owner, log.room, data))) {
        this.message(phrase($r('app.string.campus_saved')))
      }
    } catch {
      this.message(phrase($r('app.string.campus_save_error')))
    }
  }

  private async choose(): Promise<void> {
    try {
      const text = await this.read()
      if (text === undefined) {
        return
      }
      const log = this.log
      const extra = importPower(text, log.history.owner, log.room, await log.history.read(log.room))
      if (!extra.daily.length && !extra.readings.length) {
        this.message(phrase($r('app.string.campus_all_here')))
        return
      }
      this.getUIContext().showAlertDialog({
        title: $r('app.string.campus_confirm'),
        message: $r('app.string.campus_new_records', extra.daily.length, extra.readings.length),
        primaryButton: { value: $r('app.string.campus_cancel'), action: () => {} },
        secondaryButton: { value: $r('app.string.campus_merge'), action: () => this.merge(extra) }
      })
    } catch (error) {
      this.message(error instanceof ServiceFailure ? error.message : phrase($r('app.string.campus_read_failure')))
    }
  }

  private async merge(extra: PowerData): Promise<void> {
    try {
      await this.log.history.restore(this.log.room, extra)
      await this.log.records.refresh()
      this.message(phrase($r('app.string.campus_merged')))
    } catch {
      this.message(phrase($r('app.string.campus_merge_error')))
    }
  }

  private message(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message })
  }
}
