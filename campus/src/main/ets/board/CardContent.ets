import { LengthMetrics } from '@kit.ArkUI'
import { Palette } from 'design'
import { phrase } from 'core'
import { Card, Service, wideCard } from './CardOrder'

interface CardStyle {
  icon: Resource
  title: Resource
}

export function cardTitle(card: Card): string {
  return card.service === Service.Shortcut ? card.name : phrase(cardStyle(card.service).title)
}

export function cardStyle(service: Service): CardStyle {
  switch (service) {
    case Service.Shuttle:
      return { icon: $r('sys.symbol.bus_fill'), title: $r('app.string.campus_shuttle') }
    case Service.Balance:
      return { icon: $r('sys.symbol.wallet'), title: $r('app.string.campus_balance') }
    case Service.Electricity:
      return { icon: $r('sys.symbol.bolt'), title: $r('app.string.campus_power') }
    case Service.Classrooms:
      return { icon: $r('sys.symbol.building'), title: $r('app.string.campus_rooms') }
    case Service.Library:
      return { icon: $r('sys.symbol.books_vertical_fill'), title: $r('app.string.campus_library') }
    case Service.Notices:
      return { icon: $r('sys.symbol.horn_fill'), title: $r('app.string.campus_notices') }
    case Service.Today:
      return { icon: $r('sys.symbol.calendar'), title: $r('app.string.campus_lessons') }
    case Service.Dining:
      return { icon: $r('sys.symbol.fork_knife'), title: $r('app.string.campus_dining') }
    case Service.Venues:
      return { icon: $r('sys.symbol.calendar'), title: $r('app.string.campus_venues') }
    case Service.Exercise:
      return { icon: $r('sys.symbol.figure_run_viewfinder'), title: $r('app.string.campus_exercise') }
    case Service.Access:
      return { icon: $r('sys.symbol.person_badge_checkmark'), title: $r('app.string.campus_access') }
    case Service.Shortcut:
      return { icon: $r('sys.symbol.link'), title: $r('app.string.campus_shortcut') }
  }
}

@ComponentV2
export struct CardHeading {
  @Require @Param service: Service
  @Param detail: ResourceStr = ''
  @Param name: ResourceStr = ''

  build() {
    Row({ space: 5 }) {
      SymbolGlyph(cardStyle(this.service).icon).fontSize(18).fontColor([Palette.accent])
      Text(this.name || cardStyle(this.service).title).fontSize(15).fontWeight(FontWeight.Medium)
        .fontColor(Palette.ink).layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (wideCard(this.service)) {
        Text(this.detail).fontSize(12).fontColor(Palette.secondary)
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(12).fontColor([Palette.secondary])
      }
    }.width('100%').constraintSize({ minHeight: 26 }).margin({ bottom: 7 })
  }
}

@ComponentV2
export struct Metric {
  @Require @Param valueText: ResourceStr
  @Param unit: ResourceStr = ''
  @Param digits: number = 31

  build() {
    Flex({ alignItems: ItemAlign.Baseline, space: { main: LengthMetrics.vp(5) } }) {
      Text(this.valueText).fontSize(this.digits).maxFontSize(this.digits).minFontSize(17)
        .maxLines(1).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
        .flexShrink(1)
      if (this.unit) {
        Text(this.unit).fontSize(13).fontColor(Palette.secondary).maxLines(1).flexShrink(0)
      }
    }.width('100%').constraintSize({ minHeight: 41 })
  }
}

@ComponentV2
export struct Caption {
  @Require @Param text: ResourceStr

  build() {
    Text(this.text).fontSize(12).fontColor(Palette.secondary).maxLines(2)
      .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').lineHeight(18)
  }
}

@ComponentV2
export struct CardStatus {
  @Param problem: string = ''
  @Param loading: boolean = false
  @Param empty: ResourceStr = $r('app.string.campus_empty')

  build() {
    Row() {
      if (this.loading) {
        LoadingProgress().width(24).height(24).color(Palette.accent)
      } else {
        Text(this.problem || this.empty).fontSize(14).fontColor(Palette.secondary).maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }.constraintSize({ minHeight: 58 }).width('100%')
  }
}
