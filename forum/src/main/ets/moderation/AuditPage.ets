import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, AuthorizedClient, failureText } from 'core'
import { ActionButton, LoadNotice, pageTitle, Palette } from 'design'
import { Location, relativeTime } from '../reading/Post'

interface Ruling {
  is_actual_sensitive: boolean
}

interface Audit {
  id: number
  hole_id: number
  content: string
  time_created: string
  sensitive_detail?: string
}

@ComponentV2
export struct AuditPage {
  @Param @Require client: AuthorizedClient
  @Event open: (target: Location) => void
  private readonly list = new ListScroller()
  @Local private items: Audit[] = []
  @Local private pending?: number
  @Local private loading: boolean = false
  @Local private problem: string = ''
  private more: boolean = true
  private before: string = new Date().toISOString()

  aboutToAppear(): void {
    this.load()
  }

  build() {
    HdsNavDestination() {
      List({ space: 10, scroller: this.list }) {
        ForEach(this.items, (item: Audit) => {
          ListItem() {
            Column({ space: 10 }) {
              Text('#' + item.hole_id + '    ' + relativeTime(item.time_created))
                .fontSize(14).fontColor(Palette.secondary)
              Text(item.content).fontColor(Palette.ink).fontSize(16).lineHeight(24).width('100%')
                .onClick(() => this.open({ id: item.hole_id, floor: item.id }))
              if (item.sensitive_detail) {
                Text(item.sensitive_detail).fontSize(14).fontColor(Palette.secondary)
              }
              Row({ space: 10 }) {
                ActionButton({ label: $r('app.string.forum_approve'), primary: false,
                  onPress: () => this.resolve(item, false) })
                  .layoutWeight(1)
                ActionButton({ label: $r('app.string.forum_fold'), onPress: () => this.resolve(item, true) }).layoutWeight(1)
              }.width('100%').enabled(this.pending === undefined)
            }.alignItems(HorizontalAlign.Start).padding(16).width('100%').backgroundColor(Palette.surface).borderRadius(20)
          }
        }, (item: Audit) => String(item.id))
        if (this.problem || this.loading || !this.items.length) {
          ListItem() {
            LoadNotice({ text: this.problem || $r('app.string.forum_finished'), loading: this.loading,
              action: this.problem ? $r('app.string.forum_retry') : '', onPress: () => this.load() })
          }
        }
      }
      .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentEndOffset(24).width('100%').height('100%').padding({ left: 16, right: 16 })
      .onReachEnd(() => this.load())
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.forum_audit') } })).backgroundColor(Palette.background)
    .bindToScrollable([this.list])
  }

  private async load(): Promise<void> {
    if (this.loading || !this.more) {
      return
    }
    this.loading = true
    this.problem = ''
    try {
      const path = '/floors/_sensitive?open=true&size=10&order_by=time_created&offset=' + encodeURIComponent(this.before)
      const rows = await this.client.query<Audit[]>(phrase($r('app.string.forum_items')), path)
      this.more = rows.length === 10
      if (this.more) {
        this.before = rows[rows.length - 1].time_created
      }
      this.items = this.items.concat(rows)
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }

  private async resolve(item: Audit, folded: boolean): Promise<void> {
    this.pending = item.id
    try {
      const body: Ruling = { is_actual_sensitive: folded }
      await this.client.commit(phrase($r('app.string.forum_review')), 'PATCH',
        '/floors/' + item.id + '/_sensitive/_webvpn', body)
      this.items = this.items.filter((other: Audit) => other.id !== item.id)
      if (!this.items.length) {
        this.load()
      }
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    } finally {
      this.pending = undefined
    }
  }
}
