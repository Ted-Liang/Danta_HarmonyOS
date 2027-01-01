import { HdsNavDestination } from '@kit.UIDesignKit'
import { LoadNotice, Palette, pageTitle } from 'design'
import { brief, Hole, Location } from '../reading/Post'
import { Division, Divisions } from './Divisions'

@Builder
function pinned(holes: Hole[], open: (where: Location) => void) {
  ForEach(holes, (hole: Hole) => {
    Row({ space: 8 }) {
      Text($r('app.string.forum_pinned')).fontColor(Palette.accent).fontSize(13).fontWeight(FontWeight.Medium)
      Text(brief(hole.root)).fontColor(Palette.ink).fontSize(15).layoutWeight(1)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14).fontColor([Palette.secondary])
    }.width('100%').constraintSize({ minHeight: 44 }).onClick(() => open({ id: hole.holeId }))
  }, (hole: Hole) => String(hole.holeId))
}

@ComponentV2
export struct DivisionNotice {
  @Require @Param division: Division | undefined
  @Param @Require divisions: Divisions
  @Event open: (where: Location) => void
  @Event more: () => void
  @Local private expanded: boolean = false

  build() {
    Column() {
      Row({ space: 9 }) {
        SymbolGlyph($r('sys.symbol.speaker_wave_2')).fontSize(17).fontColor([Palette.accent])
        Text($r('app.string.forum_guide')).layoutWeight(1).fontSize(14).fontColor(Palette.ink)
        SymbolGlyph(this.expanded ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'))
          .fontSize(14).fontColor([Palette.secondary])
      }.width('100%').height(42).onClick(() => {
        this.getUIContext().animateTo({ duration: 220, curve: Curve.EaseOut }, () => this.expanded = !this.expanded)
      })
      if (this.expanded) {
        Text(this.divisions.introduction(this.division)).fontColor(Palette.secondary)
          .fontSize(14).lineHeight(22).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        pinned(this.division?.pinned ?? [], this.open)
        Text($r('app.string.forum_all_notices')).fontSize(14).fontColor(Palette.accent).height(42).onClick(() => this.more())
      }
    }.width('100%').padding({ left: 14, right: 14 }).borderRadius(20).backgroundColor(Palette.surface)
  }
}

@ComponentV2
export struct ForumNotices {
  @Param @Require divisions: Divisions
  @Event open: (where: Location) => void
  private readonly list = new ListScroller()

  build() {
    HdsNavDestination() {
      List({ space: 12, scroller: this.list }) {
        if (this.divisions.problem) {
          ListItem() {
            LoadNotice({ text: this.divisions.problem, action: $r('app.string.forum_retry'),
              onPress: () => this.divisions.refresh() })
          }
        }
        ForEach(this.divisions.items, (division: Division) => {
          ListItem() {
            Column({ space: 8 }) {
              Text(this.divisions.name(division.divisionId)).fontWeight(FontWeight.Bold).fontSize(18)
                .fontColor(Palette.ink)
              Text(this.divisions.introduction(division))
                .fontSize(16).lineHeight(25).fontColor(Palette.ink).copyOption(CopyOptions.LocalDevice)
              pinned(division.pinned ?? [], this.open)
            }.width('100%').padding(16).alignItems(HorizontalAlign.Start).borderRadius(20).backgroundColor(Palette.surface)
          }
        }, (d: Division) => String(d.divisionId) + d.description)
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentStartOffset(8).width('100%').height('100%').padding({ left: 16, right: 16 }).contentEndOffset(24)
    }
    .titleBar(pageTitle({ title: { mainTitle: $r('app.string.forum_announcements') } }))
    .bindToScrollable([this.list]).backgroundColor(Palette.background)
  }
}
