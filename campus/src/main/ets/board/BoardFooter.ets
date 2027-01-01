import { filing, filingSite, version } from 'core'
import { Palette } from 'design'
import { AnnouncementRows } from '../notices/AnnouncementRows'
import { Announcements } from '../notices/Announcements'

@ComponentV2
export struct BoardFooter {
  @Require @Param feed: Announcements
  @Event edit: () => void
  @Event browse: (link: string) => void
  @Local private expanded: boolean = false

  build() {
    Column({ space: 4 }) {
      Button() {
        Row({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.pencil_line')).fontSize(16).fontColor([Palette.ink])
          Text($r('app.string.campus_edit_home')).fontColor(Palette.ink).fontSize(14)
        }.padding({ left: 17, right: 17 })
      }.height(36).backgroundColor(Palette.surface).onClick(() => this.edit())
      Row({ space: 5 }) {
        Text($r('app.string.campus_news')).fontSize(14).fontColor(Palette.secondary)
        SymbolGlyph(this.expanded ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'))
          .fontColor([Palette.secondary]).fontSize(13)
      }.height(42).onClick(() => this.expanded = !this.expanded)
      if (this.expanded) {
        AnnouncementRows({ feed: this.feed }).margin({ bottom: 16 })
      }
      Text(version).fontSize(12).fontColor(Palette.secondary)
      Text(filing).fontSize(12).fontColor(Palette.secondary).height(32).onClick(() => this.browse(filingSite))
    }.width('100%').padding({ top: 18, bottom: 12 })
  }
}
