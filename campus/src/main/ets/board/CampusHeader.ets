import { phrase, atTime, dayLabel, dayName } from 'core'
import { IconButton, Palette, titleInset } from 'design'
import { Campus, CampusChoice } from './CampusChoice'
import { CampusHome } from './CampusHome'

function headingChange(shift: number): TransitionEffect {
  return TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: shift }))
    .animation({ duration: 160, curve: Curve.EaseOut })
}

@ComponentV2
export struct CampusHeading {
  @Require @Param home: CampusHome
  @Param compact: boolean = false
  @Event pass: () => void
  @Event settings: () => void

  private greeting(): string {
    const hour = (this.home.clock.now - atTime(this.home.clock.today, 0)) / 3600000
    const time = phrase(hour < 5 ? $r('app.string.campus_night') :
      hour < 11 ? $r('app.string.campus_morning') :
      hour < 14 ? $r('app.string.campus_noon') :
      hour < 18 ? $r('app.string.campus_afternoon') : $r('app.string.campus_evening'))
    return this.home.name ? phrase($r('app.string.campus_greeting'), time, this.home.name) : time
  }

  build() {
    Row({ space: 8 }) {
      Stack({ alignContent: Alignment.Start }) {
        if (!this.compact) {
          Text(this.greeting()).fontColor(Palette.ink).fontWeight(FontWeight.Bold)
            .maxFontSize(26).minFontSize(18).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .transition(headingChange(-10))
        } else {
          Text($r('app.string.campus_title')).fontSize(22).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
            .transition(headingChange(10))
        }
      }.layoutWeight(1)
      IconButton({ icon: $r('sys.symbol.qrcode'),
        label: $r('app.string.campus_qr'), highlight: true, onPress: () => this.pass() })
      IconButton({ icon: $r('sys.symbol.gearshape'), label: $r('app.string.campus_settings'), onPress: () => this.settings() })
    }.width('100%').height(titleInset).padding({ left: 20, right: 16 })
  }
}

@ComponentV2
export struct CampusDetails {
  @Require @Param home: CampusHome
  @Param week: number | undefined = undefined
  @Event exams: () => void

  build() {
    Row({ space: 6 }) {
      Column({ space: 2 }) {
        Text(dayLabel(this.home.clock.today) + ' ' + dayName(this.home.clock.today) +
          (this.week ? '　' + phrase($r('app.string.campus_week_number'), this.week) : '')).fontColor(Palette.secondary).fontSize(14)
        Row({ space: 12 }) {
          CampusChoice({ campus: this.home.campus, choose: (campus: Campus) => this.home.choose(campus) })
          Text($r('app.string.campus_exams')).fontSize(14).maxLines(1).fontColor(Palette.accent).fontWeight(FontWeight.Medium)
            .height(40).onClick(() => this.exams())
        }
      }.alignItems(HorizontalAlign.Start)
      Image($r('app.media.guanghua')).fillColor(Palette.accent).objectFit(ImageFit.Contain).layoutWeight(1).height(63)
        .constraintSize({ maxWidth: 148 }).accessibilityLevel('no')
    }.width('100%').padding({ left: 4, top: 5, bottom: 2 })
      .justifyContent(FlexAlign.SpaceBetween)
  }
}
