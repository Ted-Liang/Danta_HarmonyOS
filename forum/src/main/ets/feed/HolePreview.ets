import { LengthMetrics } from '@kit.ArkUI'
import { ForumPreferences } from '../account/ForumPreferences'
import { Palette } from 'design'
import { author, Floor, Hole, Location, relativeTime, Tag } from '../reading/Post'
import { Order, timestamp } from './HoleFeed'
import { nameColor, nameTint } from './TopicChip'

@ComponentV2
export struct HolePreview {
  @Param @Require hole: Hole
  @Param order: Order = Order.Reply
  @Require @Param prefs: ForumPreferences
  @Event open: (location: Location) => void
  @Event topic: (name: string) => void

  @Computed
  get covered(): boolean {
    return this.prefs.covers(this.hole.tags)
  }

  @Computed
  get latest(): Floor | undefined {
    const last = this.hole.last
    return last?.floorId === this.hole.root.floorId ? undefined : last
  }

  build() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(5), cross: LengthMetrics.vp(5) } }) {
          ForEach(this.hole.tags, (tag: Tag) => {
            Button({ type: ButtonType.Capsule }) {
              Text(tag.name).fontSize(12).fontColor(nameColor(tag.name)).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .padding({ left: 7, right: 7, top: 2, bottom: 2 })
            }
            .constraintSize({ minHeight: 20, maxWidth: '100%' }).backgroundColor(nameTint(tag.name))
            .responseRegion({ x: 0, y: -2, width: '100%', height: '120%' })
            .onClick(() => this.topic(tag.name))
          }, (tag: Tag) => tag.name)
        }.layoutWeight(1)
        Text('#' + this.hole.holeId).fontSize(12).fontColor(Palette.secondary)
        Text(relativeTime(timestamp(this.hole, this.order))).fontSize(12).fontColor(Palette.secondary)
      }.width('100%')
      Text(this.covered ? $r('app.string.forum_tap') : this.prefs.preview(this.hole.root))
        .fontSize(16).lineHeight(24).fontColor(this.covered ? Palette.secondary : Palette.ink)
        .maxLines(6).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      this.reply()
    }
    .width('100%').alignItems(HorizontalAlign.Start)
    .padding({ left: 15, right: 15, top: 14, bottom: 14 })
    .borderRadius(21).backgroundColor(Palette.surface)
    .onClick(() => this.open({ id: this.hole.holeId }))
  }

  @Builder
  private reply() {
    if (this.latest && this.prefs.showReply.value && !this.covered) {
      Row({ space: 6 }) {
        SymbolGlyph($r('sys.symbol.arrowshape_turn_up_left')).fontSize(15).fontColor([Palette.secondary])
        Text(author(this.latest, this.hole.root)).fontColor(Palette.secondary).fontSize(13)
          .maxLines(1).constraintSize({ maxWidth: '30%' }).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.prefs.preview(this.latest)).layoutWeight(1).fontSize(14).fontColor(Palette.secondary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text($r('app.string.forum_reply_count', this.hole.reply)).fontSize(13).fontColor(Palette.secondary)
      }
      .width('100%').constraintSize({ minHeight: 30 })
      .padding({ top: 6 })
      .border({ width: { top: 0.5 }, color: Palette.separator })
      .onClick(() => this.open({ id: this.hole.holeId, floor: this.latest?.floorId }))
    }
  }
}
