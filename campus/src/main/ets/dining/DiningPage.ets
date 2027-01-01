import { CardTransition } from '../board/CardTransition'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { SegmentButtonV2ItemOptions, SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { Query } from 'core'
import { LoadNotice, pageTitle, Palette, SettingsGroup } from 'design'
import { Campus, campuses } from '../board/CampusChoice'
import { CardStatus } from '../board/CardContent'
import { DiningArea, DiningHall } from './Dining'

@ComponentV2
export struct DiningCard {
  @Require @Param campus: Campus
  @Require @Param traffic: Query<DiningArea[]>

  @Computed
  get halls(): DiningHall[] {
    return this.traffic.value?.[campuses.indexOf(this.campus)]?.halls.slice(0, 2) ?? []
  }

  build() {
    Column({ space: 8 }) {
      if (this.halls.length) {
        ForEach(this.halls, (hall: DiningHall) => {
          Row() {
            Text(hall.name).fontSize(15).fontColor(Palette.ink).layoutWeight(1)
            Text($r('app.string.campus_hall_count', String(hall.present), String(hall.capacity)))
              .fontSize(14).fontColor(Palette.secondary)
          }.width('100%')
        })
      } else {
        CardStatus({ problem: this.traffic.problem, loading: this.traffic.loading })
      }
    }.width('100%')
  }
}

@ComponentV2
export struct DiningPage {
  @Require @Param motion: CardTransition
  @Require @Param home: Campus
  @Require @Param traffic: Query<DiningArea[]>
  @Local private index: number = campuses.indexOf(this.home)
  private readonly list = new Scroller()
  private readonly tabs = new SegmentButtonV2Items(campuses.map((item: Campus): SegmentButtonV2ItemOptions => ({ text: item })))

  build() {
    HdsNavDestination() {
      Scroll(this.list) {
        Column({ space: 12 }) {
          TabSegmentButtonV2({ items: this.tabs, selectedIndex: this.index,
            $selectedIndex: (index: number) => this.index = index }).width('100%')
          if (this.traffic.value?.[this.index]?.halls.length) {
            SettingsGroup({ label: $r('app.string.campus_capacity') }) {
              ForEach(this.traffic.value[this.index].halls, (hall: DiningHall) => {
                ListItem() {
                  Column({ space: 10 }) {
                    Row() {
                      Text(hall.name).layoutWeight(1).fontSize(16).fontColor(Palette.ink)
                      Text($r('app.string.campus_hall_count', String(hall.present), String(hall.capacity)))
                        .fontColor(Palette.secondary)
                        .fontSize(14)
                    }.width('100%')
                    Progress({ value: hall.present, total: hall.capacity, type: ProgressType.Linear })
                      .color(Palette.accent).backgroundColor(Palette.field).width('100%')
                  }.padding(16)
                }
              })
            }
          } else {
            LoadNotice({ loading: this.traffic.loading, text: this.traffic.problem || $r('app.string.campus_no_meals'),
              action: this.traffic.needsVerification ? $r('app.string.campus_verify') : $r('app.string.campus_retry'),
              onPress: () => this.traffic.retry() })
          }
        }.padding(16).width('100%')
      }
      .clipContent(ContentClipMode.SAFE_AREA).height('100%').width('100%').align(Alignment.Top).contentEndOffset(24)
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_dining') } })).attributeModifier(this.motion.frame)
    .backgroundColor(Palette.background)
    .bindToScrollable([this.list])
  }
}
