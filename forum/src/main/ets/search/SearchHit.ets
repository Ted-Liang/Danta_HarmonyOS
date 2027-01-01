import { phrase } from 'core'
import { Palette } from 'design'
import { ForumPreferences } from '../account/ForumPreferences'
import { author, Floor, Location, relativeTime } from '../reading/Post'

// 奇数项是命中的原文。长楼层从第一次命中前一小段开始显示。
export function excerpts(text: string, query: string, exact: boolean): string[] {
  const term = query.trim()
  if (!term) {
    return [text]
  }
  const words = exact ? [term] : term.split(/\s+/)
  const pattern = words.map((word: string) => word.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|')
  const matches = new RegExp('(' + pattern + ')', 'iu')
  const first = text.search(matches)
  const passage = first > 34 ? '…' + text.slice(first - 25) : text
  return passage.split(matches)
}

@ComponentV2
export struct SearchHit {
  @Require @Param prefs: ForumPreferences
  @Require @Param floor: Floor
  @Param root: Floor | undefined = undefined
  @Param query: string = ''
  @Param exact: boolean = false
  @Event open: (target: Location) => void

  @Computed
  get parts(): string[] {
    return excerpts(this.prefs.preview(this.floor), this.query, this.exact)
  }

  build() {
    Column({ space: 9 }) {
      Row({ space: 9 }) {
        Text('#' + this.floor.holeId).fontSize(14).fontWeight(FontWeight.Medium).fontColor(Palette.accent)
        Text(this.floor.ranking ?
          this.floor.number + 'F  ' + author(this.floor, this.root) : phrase($r('app.string.forum_original')))
          .fontSize(14).fontColor(Palette.secondary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(relativeTime(this.floor.created)).fontSize(13).fontColor(Palette.secondary)
      }.width('100%')
      Text() {
        ForEach(this.parts, (value: string, index: number) => {
          Span(value).fontColor(index % 2 ? Palette.accent : Palette.ink)
            .fontWeight(index % 2 ? FontWeight.Medium : FontWeight.Regular)
        })
      }.width('100%').fontSize(16).lineHeight(24).maxLines(5).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.root && this.floor.ranking) {
        Text(phrase($r('app.string.forum_original')) + '  ' + this.prefs.preview(this.root))
          .fontSize(13).fontColor(Palette.secondary)
          .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width('100%').padding(16).borderRadius(20).backgroundColor(Palette.surface)
    .onClick(() => this.open({ id: this.floor.holeId, floor: this.floor.floorId }))
  }
}
