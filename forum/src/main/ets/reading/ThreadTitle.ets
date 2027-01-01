import { IconButton, Palette } from 'design'
import { Floor } from './Post'

@ComponentV2
export struct ThreadTitle {
  @Require @Param post: number
  @Param subtitle: string = ''
  @Param excerpt: string = ''
  @Require @Param resume: Floor | undefined
  @Event search: () => void
  @Event jump: () => void
  @BuilderParam more: () => void

  build() {
    Row({ space: 8 }) {
      Column({ space: 1 }) {
        Text('#' + this.post).fontColor(Palette.ink).fontSize(20).fontWeight(FontWeight.Bold).maxLines(1)
        if (this.resume || this.excerpt || this.subtitle) {
          Text(this.resume ? $r('app.string.forum_resume', this.resume.number) : this.excerpt || this.subtitle)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontSize(13)
            .fontColor(this.resume ? Palette.accent : Palette.secondary)
        }
      }
      .alignItems(HorizontalAlign.Start).justifyContent(FlexAlign.Center)
      .layoutWeight(1).height(48).onClick(this.resume || this.excerpt ? this.jump : undefined)
      IconButton({ icon: $r('sys.symbol.magnifyingglass'), label: $r('app.string.forum_find'), onPress: this.search })
      this.more()
    }.width('100%').padding({ left: 64, right: 16 }).hitTestBehavior(HitTestMode.Transparent)
  }
}
