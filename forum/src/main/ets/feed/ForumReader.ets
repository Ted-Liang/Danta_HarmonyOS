import { Posts } from '../api/PostData'
import { Channel, Divisions } from './Divisions'
import { HoleFeed, Order } from './HoleFeed'

export const searchHeight = 56

// 每个分区的两种排序各自保留列表和阅读位置。
@ObservedV2
export class ForumReader {
  @Trace selected?: number
  @Trace order: Order = Order.Reply
  private readonly visited = new Map<string, Section>()
  private readonly posts: Posts
  private readonly divisions: Divisions

  constructor(posts: Posts, divisions: Divisions) {
    this.posts = posts
    this.divisions = divisions
  }

  get channels(): Channel[] {
    return this.divisions.reading
  }

  get index(): number {
    return Math.max(0, this.channels.findIndex((channel: Channel) => channel.id === this.selected))
  }

  get current(): Section {
    return this.sections[this.index]
  }

  @Computed
  get scrollers(): Scroller[] {
    return this.sections.map((section: Section) => section.list)
  }

  @Computed
  get sections(): Section[] {
    return this.channels.map((channel: Channel) => {
      const key = String(channel.id) + '/' + this.order
      let section = this.visited.get(key)
      if (!section) {
        section = new Section(this.posts, channel, this.order)
        this.visited.set(key, section)
      }
      return section
    })
  }
}

@ObservedV2
export class Section {
  readonly feed: HoleFeed
  readonly list = new ListScroller()
  @Trace progress: number = 0
  @Trace hideAdd: boolean = false
  private last: number = 0

  constructor(posts: Posts, channel: Channel, order: Order) {
    this.feed = new HoleFeed(posts, channel.id, order)
  }

  scroll(): void {
    const y = Math.max(0, Math.round(this.list.currentOffset().yOffset))
    this.progress = Math.min(1, y / searchHeight)
    if (y <= searchHeight || y < this.last - 8) {
      this.hideAdd = false
      this.last = y
    } else if (y > this.last + 24) {
      this.hideAdd = true
      this.last = y
    }
  }

  settleSearch(): void {
    if (this.progress > 0 && this.progress < 1) {
      const collapse = this.progress >= 0.5 && !this.list.isAtEnd()
      this.list.scrollTo({ xOffset: 0, yOffset: collapse ? searchHeight : 0,
        animation: { duration: 180, curve: Curve.EaseOut } })
    }
  }
}
