import { HoleData, Posts } from '../api/PostData'
import { atTime, Day, phrase, Query } from 'core'
import { Hole } from '../reading/Post'

export enum Order {
  Reply = 'time_updated',
  Post = 'time_created'
}

export interface Dates {
  start?: Day
  end?: Day
}

export function dated(dates: Dates): boolean {
  return dates.start !== undefined || dates.end !== undefined
}

export class TagFilter {
  readonly tags: string[]
  readonly dates: Dates

  constructor(tags: string[], dates: Dates = {}) {
    this.tags = tags
    this.dates = dates
  }

  get order(): Order {
    return dated(this.dates) ? Order.Post : Order.Reply
  }

  // 标签按原帖发布时间筛选。以次日零点为首屏游标，结束日全天都在结果内。
  query(from?: string): string {
    let query = ''
    for (const tag of this.tags) {
      query += '&tags=' + encodeURIComponent(tag)
    }
    const start = this.dates.start
    if (start !== undefined) {
      query += '&created_start=' + encodeURIComponent(new Date(atTime(start, 0)).toISOString())
    }
    const end = this.dates.end
    if (!from && end !== undefined) {
      query += '&offset=' + encodeURIComponent(new Date(atTime(end + 1, 0)).toISOString())
    }
    return query
  }
}

// /holes 和 /users/me/holes 每页至多返回十帖。
export const holePageSize = 10

export function timestamp(hole: Hole, order: Order): string {
  return order === Order.Reply ? hole.updated : hole.created
}

@ObservedV2
export class HoleFeed {
  readonly division?: number
  readonly order: Order
  readonly filter?: TagFilter
  readonly page: Query<Hole[]>
  @Trace finished: boolean = false
  @Trace private cursor?: string
  private readonly posts: Posts

  constructor(posts: Posts, division: number | undefined, order: Order, filter?: TagFilter) {
    this.posts = posts
    this.division = division
    this.order = order
    this.filter = filter
    this.page = new Query<Hole[]>(() => this.fetch())
  }

  get holes(): Hole[] {
    return this.page.value ?? []
  }

  get firstPage(): boolean {
    return this.cursor === undefined
  }

  next(): void {
    if (!this.finished && !this.page.failure) {
      this.page.refresh()
    }
  }

  refresh(): void {
    if (!this.page.loading) {
      this.cursor = undefined
      this.finished = false
      this.page.refresh()
    }
  }

  private async fetch(): Promise<Hole[]> {
    const from = this.cursor
    const raw = await this.posts.client.query<HoleData[]>(phrase($r('app.string.forum_feed')), this.path(from))
    const items = new Map<number, Hole>()
    if (from) {
      this.holes.forEach((hole: Hole) => items.set(hole.holeId, hole))
    }
    for (const row of raw) {
      items.set(row.hole_id, this.posts.hole(row))
    }
    // 游标沿用服务器排序的原始时间，打开详情导致的本地更新不改变翻页位置。
    const last = raw[raw.length - 1]
    this.cursor = last ? (this.order === Order.Reply ? last.time_updated : last.time_created) : undefined
    this.finished = raw.length < holePageSize || this.cursor === from
    return Array.from(items.values())
  }

  private path(from?: string): string {
    let query = '/holes?size=' + holePageSize + '&order=' + this.order
    if (from) {
      query += '&offset=' + encodeURIComponent(from)
    }
    if (this.division !== undefined) {
      query += '&division_id=' + this.division
    }
    return this.filter ? query + this.filter.query(from) : query
  }
}
