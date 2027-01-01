import { campusDay, dateKey, Day, failureText, pickedDay, pickerDate, Query } from 'core'
import { ActionButton, LoadNotice, SettingsGroup, SettingsRow, touch } from 'design'
import { HoldTarget, Pickup, PickupOptions, Reader } from './Reader'

@ComponentV2
export struct HoldForm {
  @Require @Param target: HoldTarget
  @Require @Param reader: Reader
  @Event done: () => void
  @Local private options: Query<PickupOptions> = new Query<PickupOptions>(() =>
    this.reader.pickupOptions(this.target.copy))
  @Local private place?: Pickup
  @Local private date?: Day
  @Local private replace: boolean = false
  @Local private submitting: boolean = false

  aboutToAppear(): void {
    this.options.refresh()
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        SettingsGroup() {
          SettingsRow({ label: this.target.title, description: [this.target.copy.temporaryLocationName,
            this.target.copy.callNo].filter(Boolean).join('  '), arrow: false })
        }
        if (this.options.value?.locations.length) {
          this.form(this.options.value)
        } else {
          LoadNotice({ loading: this.options.loading,
            text: this.options.problem || $r('app.string.campus_no_pickup'),
            action: this.options.needsLogin ? $r('app.string.campus_verify') :
              this.options.problem ? $r('app.string.campus_retry') : '',
            onPress: () => this.options.needsLogin ? this.reader.signInAgain() : this.options.refresh() })
        }
      }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 24 })
    }.width('100%').height('100%').align(Alignment.Top)
  }

  @Builder
  private form(options: PickupOptions) {
    SettingsGroup({ label: $r('app.string.campus_pickup') }) {
      ForEach(options.locations, (place: Pickup) => {
        SettingsRow({ label: place.name, chosen: place.code === this.place?.code,
          onPress: () => this.place = place })
      }, (place: Pickup) => place.code)
    }
    SettingsGroup() {
      SettingsRow({ label: $r('app.string.campus_pickup_date'), valueText: dateKey(this.date ?? options.lastDay),
        onPress: () => this.chooseDate(options.lastDay) })
      SettingsRow({ label: $r('app.string.campus_allow_replace'), checked: this.replace,
        change: (value: boolean) => this.replace = value })
    }
    ActionButton({ label: $r('app.string.campus_submit_hold'), pending: this.submitting, active: !!this.place,
      onPress: () => this.submit(options.lastDay) })
  }

  private chooseDate(last: Day): void {
    this.getUIContext().showDatePickerDialog({
      enableHapticFeedback: touch.enabled, start: pickerDate(campusDay()),
      end: pickerDate(last), selected: pickerDate(this.date ?? last),
      onDateAccept: (date: Date) => this.date = pickedDay(date)
    })
  }

  private async submit(last: Day): Promise<void> {
    if (!this.place) {
      return
    }
    this.submitting = true
    const prompt = this.getUIContext().getPromptAction()
    try {
      await this.reader.reserve(this.target.copy, this.place, this.date ?? last, this.replace)
      prompt.showToast({ message: $r('app.string.campus_hold_done') })
      this.done()
    } catch (error) {
      prompt.showToast({ message: failureText(error as Error) })
    } finally {
      this.submitting = false
    }
  }
}
