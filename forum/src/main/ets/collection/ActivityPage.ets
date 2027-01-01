import { FloorData, HoleData } from '../api/PostData'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, failureText } from 'core'
import { IconButton, LoadNotice, Palette, pageTitle, TitleActions } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Watermark } from '../account/Watermark'
import { ForumAction } from '../feed/ForumHeader'
import { holePageSize } from '../feed/HoleFeed'
import { HolePreview } from '../feed/HolePreview'
import { brief, Floor, Hole, Location, Tag } from '../reading/Post'
import { SearchHit } from '../search/SearchHit'
import { HoleCollection } from './HoleCollection'

const titles: Record<string, Resource> = {
  'favorites': $r('app.string.forum_favorites'),
  'subscriptions': $r('app.string.forum_subscriptions'),
  'history': $r('app.string.forum_history'),
  'posts': $r('app.string.forum_posts'),
  'replies': $r('app.string.forum_replies')
}

@ComponentV2
export struct ActivityPage {
  @Param @Require account: ForumAccount
  @Param @Require source: ForumAction
  @Event open: (location: Location) => void
  @Event topic: (name: string) => void
  @Event updates: () => void
  @Local private holes: Hole[] = []
  @Local private replies: Floor[] = []
  @Local private query: string = ''
  @Local private problem: string = ''
  @Local private loading: boolean = false
  @Local private finished: boolean = false
  private cursor?: string
  private consumed: number = 0
  private readonly list = new ListScroller()

  @Computed
  get collection(): HoleCollection | undefined {
    if (this.source === ForumAction.Favorites) {
      return this.account.favorites
    }
    return this.source === ForumAction.Subscriptions ? this.account.subscriptions : undefined
  }

  @Computed
  get visibleHoles(): Hole[] {
    const term = this.query.trim().toLowerCase()
    return this.holes.filter((hole: Hole) => {
      if (this.collection && !this.collection.has(hole.holeId)) {
        return false
      }
      return !term || ('#' + hole.holeId).includes(term) ||
        brief(hole.root).toLowerCase().includes(term) ||
        hole.tags.some((tag: Tag) => tag.name.toLowerCase().includes(term))
    })
  }

  aboutToAppear(): void {
    this.next()
  }

  build() {
    HdsNavDestination() {
      Stack() {
        List({ space: 10, scroller: this.list }) {
          if (this.source === ForumAction.Favorites) {
            ListItem() {
              Search({ placeholder: $r('app.string.forum_find_star'), value: this.query }).height(40).fontColor(Palette.ink)
                .backgroundColor(Palette.surface).onChange((value: string) => this.query = value)
            }
          }
          ForEach(this.visibleHoles, (hole: Hole) => {
            ListItem() {
              HolePreview({ hole, prefs: this.account.preferences, open: (target: Location) => this.resume(target), topic: this.topic })
            }
          }, (hole: Hole) => hole.holeId.toString())
          ForEach(this.replies, (floor: Floor) => {
            ListItem() {
              SearchHit({ floor, prefs: this.account.preferences, open: this.open })
            }
          }, (floor: Floor) => floor.floorId.toString())
          ListItem() {
            if (this.loading || this.problem || (!this.visibleHoles.length && !this.replies.length)) {
              LoadNotice({ text: this.problem || (this.loading ?
                '' : this.query ? $r('app.string.forum_star_miss') : $r('app.string.forum_no_activity')),
                loading: this.loading,
                  action: this.problem ? $r('app.string.forum_retry') : this.query ? $r('app.string.forum_clear_search') : '',
                onPress: () => {
                  if (this.problem) {
                    this.next()
                  } else {
                    this.query = ''
                  }
                } })
            }
          }
        }
        .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true).contentStartOffset(8)
        .width('100%').height('100%').padding({ left: 12, right: 12 }).contentEndOffset(28)
        .onReachEnd(() => {
          if (!this.problem) {
            this.next()
          }
        })
        Watermark({ user: this.account.profile?.userId })
      }.width('100%').height('100%')
    }
    .titleBar(pageTitle({
      title: { mainTitle: titles[this.source] }, stackBuilder: () => { this.actions() }
    }))
    .bindToScrollable([this.list]).backgroundColor(Palette.background)
  }

  @Builder
  private actions() {
    TitleActions() {
      if (this.source === ForumAction.Subscriptions) {
        Button($r('app.string.forum_updates'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor(Palette.accent).onClick(() => this.updates())
      } else if (this.source === ForumAction.History && this.holes.length) {
        IconButton({ icon: $r('sys.symbol.trash'),
          label: $r('app.string.forum_clear_history'), onPress: () => this.clearHistory() })
      }
    }
  }

  private resume(target: Location): void {
    const saved = this.account.history.find((place: Location) => place.id === target.id)
    this.open({ id: target.id, floor: target.floor ?? saved?.floor })
  }

  private clearHistory(): void {
    this.getUIContext().showAlertDialog({
      message: $r('app.string.forum_confirm_clear'),
      primaryButton: { value: $r('app.string.forum_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.forum_clear'), fontColor: Palette.negative, action: async () => {
        await this.account.store.remove('reading')
        this.account.history = []
        this.holes = []
        this.finished = true
      } }
    })
  }

  private async next(): Promise<void> {
    if (this.loading || this.finished) {
      return
    }
    this.problem = ''
    this.loading = true
    try {
      const client = this.account.client
      if (this.source === ForumAction.Replies) {
        const path = '/users/me/floors?size=15&sort=desc&offset=' + this.consumed
        const page = (await client.query<FloorData[]>(phrase($r('app.string.forum_replies')), path)).map((item: FloorData) => this.account.posts.floor(item))
        this.replies = this.replies.concat(page)
        this.finished = page.length < 15
        this.consumed += page.length
      } else if (this.source === ForumAction.Posts) {
        const cursor = this.cursor
        const path = '/users/me/holes?size=' + holePageSize + (cursor ? '&offset=' + encodeURIComponent(cursor) : '')
        const page = await client.query<HoleData[]>(phrase($r('app.string.forum_posts')), path)
        this.holes = this.holes.concat(page.map((item: HoleData) => this.account.posts.hole(item)))
        this.cursor = page[page.length - 1]?.time_updated
        this.finished = page.length < holePageSize
      } else {
        await this.fromCollection()
      }
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }

  private async fromCollection(): Promise<void> {
    const collection = this.collection
    if (collection) {
      this.holes = await collection.list()
      this.finished = true
      return
    }
    const history = this.account.history
    const items = history.slice(this.consumed, this.consumed + holePageSize)
    for (const place of items) {
      const hole = await this.account.posts.get(place.id)
      this.holes = this.holes.concat(hole)
      this.consumed++
    }
    this.finished = this.consumed >= history.length
  }
}
