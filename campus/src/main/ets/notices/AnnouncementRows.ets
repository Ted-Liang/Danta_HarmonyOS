import { LoadNotice, Palette, SettingsGroup } from 'design'
import { Announcement, Announcements } from './Announcements'

@ComponentV2
export struct AnnouncementRows {
  @Require @Param feed: Announcements
  @Local private expanded?: string

  aboutToAppear(): void {
    this.feed.refresh()
  }

  build() {
    Column() {
      if (this.feed.items.length) {
        SettingsGroup() {
          ForEach(this.feed.items, (item: Announcement) => {
            ListItem() {
              Column({ space: 6 }) {
                Text(item.publishedAt.slice(0, 10)).fontColor(Palette.secondary).fontSize(12)
                if (this.expanded === item.publishedAt) {
                  if (!item.body.startsWith(item.title)) {
                    Text(item.title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
                  }
                  Text(item.body).fontSize(15).lineHeight(23).fontColor(Palette.ink)
                    .copyOption(CopyOptions.LocalDevice).enableDataDetector(true)
                    .dataDetectorConfig({ types: [TextDataDetectorType.URL] })
                } else {
                  Text(item.title).fontSize(15).fontColor(Palette.ink).maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }.width('100%').alignItems(HorizontalAlign.Start).padding(15)
              .onClick(() => this.expanded = this.expanded === item.publishedAt ? undefined : item.publishedAt)
            }
          })
        }
      } else if (this.feed.team.loading || this.feed.app.loading) {
        LoadNotice({ loading: true })
      } else {
        LoadNotice({ text: this.feed.team.problem || this.feed.app.problem || $r('app.string.campus_no_news'),
          action: this.feed.team.problem || this.feed.app.problem ? $r('app.string.campus_try_again') : '',
          onPress: () => this.feed.refresh() })
      }
    }.width('100%')
  }
}
