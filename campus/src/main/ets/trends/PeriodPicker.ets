import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { Day, pickedDay, pickerDate } from 'core'
import { touch, Palette } from 'design'
import { Period, Scale } from './Period'

@ComponentV2
export struct ScalePicker {
  @Require @Param selection: Scale
  @Event choose: (scale: Scale) => void
  private readonly scales = new SegmentButtonV2Items([
    { text: $r('app.string.campus_day') },
    { text: $r('app.string.campus_week') },
    { text: $r('app.string.campus_month') },
    { text: $r('app.string.campus_half') },
    { text: $r('app.string.campus_year') }
  ])

  build() {
    TabSegmentButtonV2({ items: this.scales, selectedIndex: this.selection,
      $selectedIndex: (index: number) => this.choose(index) }).width('100%')
  }
}

@ComponentV2
export struct PeriodPicker {
  @Require @Param period: Period
  @Require @Param first: Day
  @Require @Param today: Day
  @Param expanded: boolean = false
  @Param zoom: boolean = false
  @Event change: (day: Day) => void
  @Event enlarge: () => void

  build() {
    Row() {
      Row({ space: 4 }) {
        Text(this.period.title(this.today)).minFontSize(13).maxFontSize(16).heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)
          .fontWeight(FontWeight.Medium)
          .fontColor(Palette.secondary).maxLines(2).flexShrink(1)
        SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(12).fontColor([Palette.secondary])
      }.layoutWeight(1).height(48).onClick(() => this.pick()).accessibilityGroup(true)
      this.arrow(false)
      this.arrow(true)
      if (this.zoom) {
        Button({ type: ButtonType.Circle }) {
          SymbolGlyph(this.expanded ? $r('sys.symbol.arrow_down_right_and_arrow_up_left') :
            $r('sys.symbol.arrow_up_left_and_arrow_down_right')).fontSize(15).fontColor([Palette.secondary])
        }.width(30).height(30).margin({ left: 5 }).backgroundColor(Palette.field).onClick(() => this.enlarge())
          .accessibilityText(this.expanded ? $r('app.string.campus_zoom_out') : $r('app.string.campus_zoom_in'))
      }
    }.width('100%')
  }

  @Builder
  private arrow(next: boolean) {
    Button({ type: ButtonType.Circle }) {
      SymbolGlyph(next ? $r('sys.symbol.chevron_right') : $r('sys.symbol.chevron_left'))
        .fontSize(17).fontColor([Palette.ink])
    }.width(38).height(38).backgroundColor(Color.Transparent).enabled(next ? this.period.end <= this.today : this.period.start > this.first)
      .accessibilityText(next ? $r('app.string.campus_next_period') : $r('app.string.campus_prev_period'))
      .onClick(() => this.change(next ? this.period.end : this.period.start - 1))
  }

  private pick(): void {
    if (this.period.scale <= Scale.Week) {
      this.getUIContext().showDatePickerDialog({
        enableHapticFeedback: touch.enabled,
        start: pickerDate(this.first), end: pickerDate(this.today),
        selected: pickerDate(Math.max(this.first, this.period.start)),
        onDateAccept: (date: Date) => this.change(pickedDay(date))
      })
      return
    }
    const dates: Day[] = []
    const names: string[] = []
    let part = new Period(this.today, this.period.scale)
    while (part.end > this.first) {
      dates.push(Math.max(part.start, this.first))
      names.push(part.title(this.today))
      part = new Period(part.start - 1, this.period.scale)
    }
    this.getUIContext().showTextPickerDialog({
      range: names, selected: names.indexOf(this.period.title(this.today)), canLoop: false,
      onAccept: (result: TextPickerResult) => this.change(dates[result.index as number])
    })
  }
}
