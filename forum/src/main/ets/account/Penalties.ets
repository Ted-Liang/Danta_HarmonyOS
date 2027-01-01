import { phrase, failureText } from 'core'
import { LoadNotice, Palette } from 'design'
import { ForumAccount } from './ForumAccount'

interface RecordItem {
  id: number
  division_id?: number
  floor_id?: number
  reason?: string
  start_time?: string
  end_time?: string
  deleted_at?: string
}

@ComponentV2
export struct Penalties {
  @Require @Param account: ForumAccount
  @Local private items: RecordItem[] = []
  @Local private problem: string = ''
  @Local private loading: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  build() {
    List({ space: 12 }) {
      if (!this.items.length) {
        ListItem() {
          LoadNotice({ text: this.problem || $r('app.string.forum_no_penalties'), loading: this.loading,
            action: this.problem ? $r('app.string.forum_retry') : '', onPress: () => this.load() })
        }
      }
      ForEach(this.items, (item: RecordItem) => {
        ListItem() {
          Column({ space: 8 }) {
            Text((item.division_id ? this.account.divisions.name(item.division_id) : phrase($r('app.string.forum_title'))) +
              (item.floor_id ? '  ##' + item.floor_id : '')).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
            if (item.reason) {
              Text(item.reason).fontSize(16).fontColor(Palette.ink)
            }
            Text(item.deleted_at ? $r('app.string.forum_reversed') : [item.start_time, item.end_time].filter(Boolean)
              .map((date: string) => date.slice(0, 10)).join(' – ')).fontSize(14).fontColor(Palette.secondary)
          }.width('100%').alignItems(HorizontalAlign.Start).padding(16).backgroundColor(Palette.surface).borderRadius(20)
        }
      }, (item: RecordItem) => String(item.id))
    }.width('100%').height('100%').padding({ left: 16, right: 16 }).contentEndOffset(24)
  }

  private async load(): Promise<void> {
    this.loading = true
    this.problem = ''
    try {
      this.items = await this.account.client.query<RecordItem[]>(phrase($r('app.string.forum_penalties')),
        '/users/me/punishments')
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }
}
