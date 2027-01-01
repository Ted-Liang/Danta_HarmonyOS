import { ComponentContent } from '@kit.ArkUI'
import { hdsMaterial, HdsTabs } from '@kit.UIDesignKit'
import { Palette, tabHeight, tabMargin } from 'design'

export enum Tab {
  Campus = 'campus',
  Forum = 'forum',
  Reviews = 'reviews',
  Schedule = 'schedule'
}

const labels: Record<string, Resource> = {
  'campus': $r('app.string.entry_tab_campus'),
  'forum': $r('app.string.entry_tab_forum'),
  'reviews': $r('app.string.entry_tab_reviews'),
  'schedule': $r('app.string.entry_tab_schedule')
}

export function visibleTabs(school: boolean, hideForum: boolean): Tab[] {
  const tabs: Tab[] = []
  if (school) {
    tabs.push(Tab.Campus)
  }
  if (!hideForum) {
    tabs.push(Tab.Forum)
  }
  tabs.push(Tab.Reviews)
  if (school) {
    tabs.push(Tab.Schedule)
  }
  return tabs
}

@ComponentV2
struct DetailPrompt {
  build() {
    Column({ space: 12 }) {
      Image($r('app.media.mark')).width(56).height(56).borderRadius(17)
      Text($r('app.string.entry_select_detail')).fontSize(15).fontColor(Palette.secondary)
    }.width('100%').height('100%').justifyContent(FlexAlign.Center)
  }
}

@Builder
function emptyDetail() {
  DetailPrompt()
}

export function emptyPane(ui: UIContext): ComponentContent<object> {
  return new ComponentContent<object>(ui, wrapBuilder(emptyDetail))
}

@ComponentV2
export struct MainTabs {
  @Param @Require tabs: Tab[]
  @Param unread: number = 0
  @BuilderParam campus: () => void
  @BuilderParam forum: () => void
  @BuilderParam reviews: () => void
  @BuilderParam schedule: () => void
  @Param current: Tab = Tab.Campus
  @Param editing: boolean = false
  @Event select: (tab: Tab) => void

  build() {
    HdsTabs({ barPosition: BarPosition.End, index: this.tabs.indexOf(this.current) }) {
      ForEach(this.tabs, (tab: Tab) => {
        TabContent() {
          if (tab === Tab.Campus) {
            this.campus()
          } else if (tab === Tab.Forum) {
            this.forum()
          } else if (tab === Tab.Reviews) {
            this.reviews()
          } else {
            this.schedule()
          }
        }
        .clip(false)
        .tabBar(this.bar(tab))
      }, (tab: Tab) => tab)
    }
    .width('100%').height('100%')
    .barOverlap(true)
    .barHeight(this.editing ? 0 : tabHeight)
    .barFloatingStyle({
      barSideMargin: 24, barBottomMargin: tabMargin,
      gradientMask: { maskHeight: this.editing ? 0 : tabHeight + tabMargin + 8 },
      systemMaterialEffect: { materialType: hdsMaterial.MaterialType.ADAPTIVE }
    })
    .backgroundColor(Palette.background)
    .scrollable(false)
    .animationDuration(0)
    .onSelected((index: number) => this.select(this.tabs[index]))
  }

  @Builder
  private bar(tab: Tab) {
    Column({ space: 1 }) {
      Badge({ count: tab === Tab.Forum ? this.unread : 0, maxCount: 99, position: BadgePosition.RightTop,
        style: { badgeColor: Palette.negative, fontSize: 10, badgeSize: 15, color: Palette.onAccent } }) {
        SymbolGlyph(tabSymbol(tab)).fontSize(24)
          .fontColor([this.current === tab ? Palette.accent : Palette.ink])
      }
      Text(labels[tab]).fontSize(11).maxLines(1).minFontSize(9).maxFontSize(11).fontWeight(FontWeight.Medium)
        .fontColor(this.current === tab ? Palette.accent : Palette.ink)
    }.justifyContent(FlexAlign.Center).height('100%').width('100%')
  }
}

function tabSymbol(tab: Tab): Resource {
  switch (tab) {
    case Tab.Campus:
      return $r('sys.symbol.house_fill')
    case Tab.Forum:
      return $r('sys.symbol.message_fill')
    case Tab.Reviews:
      return $r('sys.symbol.book_pages_fill')
    case Tab.Schedule:
      return $r('sys.symbol.calendar_fill')
  }
}
