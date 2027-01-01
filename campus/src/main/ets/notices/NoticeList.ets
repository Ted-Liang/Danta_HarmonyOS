import { CardTransition } from '../board/CardTransition'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { failureText } from 'core'
import { LoadNotice, pageTitle, Palette } from 'design'
import { CardStatus } from '../board/CardContent'
import { AcademicNotices, Notice } from './AcademicNotices'

@ComponentV2
export struct NoticeRow {
  @Require @Param notice: Notice

  build() {
    Column({ space: 5 }) {
      Text(this.notice.title).fontColor(Palette.ink).fontSize(15).lineHeight(22).maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.notice.date).fontSize(12).fontColor(Palette.secondary)
    }.alignItems(HorizontalAlign.Start).width('100%').padding({ top: 10, bottom: 10 })
  }
}

@ComponentV2
export struct NoticeCard {
  @Require @Param notices: AcademicNotices

  build() {
    Column() {
      if (this.notices.latest.value?.length) {
        ForEach(this.notices.latest.value.slice(0, 2), (notice: Notice, index: number) => {
          if (index > 0) {
            Divider().color(Palette.separator).strokeWidth(0.5)
          }
          NoticeRow({ notice })
        })
      } else {
        CardStatus({ loading: this.notices.latest.loading, problem: this.notices.latest.problem,
          empty: $r('app.string.campus_no_notices') })
      }
    }
  }
}

@ComponentV2
export struct NoticeList {
  @Require @Param motion: CardTransition
  @Require @Param notices: AcademicNotices
  @Event read: (notice: Notice) => void
  @Local private rows: Notice[] = []
  @Local private loading: boolean = false
  @Local private problem: string = ''
  private readonly list = new Scroller()
  private page: number = 0
  private ended: boolean = false

  aboutToAppear(): void {
    this.more()
  }

  private async more(): Promise<void> {
    if (this.loading || this.ended) {
      return
    }
    this.loading = true
    this.problem = ''
    try {
      const page = this.page + 1
      const notices = page === 1 && this.notices.latest.value ? this.notices.latest.value : await this.notices.page(page)
      const fresh = notices.filter((item: Notice) => !this.rows.some((row: Notice) => row.link === item.link))
      this.rows = this.rows.concat(fresh)
      this.ended = fresh.length === 0
      this.page = page
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }

  build() {
    HdsNavDestination() {
      List({ space: 9, scroller: this.list }) {
        ForEach(this.rows, (notice: Notice) => {
          ListItem() {
            NoticeRow({ notice }).padding({ left: 16, right: 16, top: 5, bottom: 5 })
          }.backgroundColor(Palette.surface).borderRadius(18).onClick(() => this.read(notice))
        }, (notice: Notice) => notice.link)
        if (this.loading || this.problem || !this.rows.length) {
          ListItem() {
            LoadNotice({ loading: this.loading, text: this.problem || (this.loading ? '' : $r('app.string.campus_no_notices')),
              action: this.problem ? $r('app.string.campus_reload') : '', onPress: () => this.more() })
          }
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentStartOffset(8).height('100%').width('100%').padding({ left: 16, right: 16 })
      .contentEndOffset(28)
      .onReachEnd(() => {
        if (!this.problem) {
          this.more()
        }
      })
    }.bindToScrollable([this.list]).attributeModifier(this.motion.frame)
    .backgroundColor(Palette.background)
    .titleBar(pageTitle({ title: { mainTitle: this.notices.title } }))
  }
}
