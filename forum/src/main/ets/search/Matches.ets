import { phrase, atTime, Query } from 'core'
import { FloorData, Posts } from '../api/PostData'
import { Dates } from '../feed/HoleFeed'
import { Floor } from '../reading/Post'

const pageSize = 15

export function searchPath(word: string, exact: boolean, dates: Dates, offset: number): string {
  let path = '/floors/search?offset=' + offset + '&size=' + pageSize + '&accurate=' + exact +
    '&search=' + encodeURIComponent(word)
  // 正文检索用秒，上海时间次日零点的前一秒仍算在结束日内。
  if (dates.start !== undefined) {
    path += '&start_time=' + atTime(dates.start, 0) / 1000
  }
  if (dates.end !== undefined) {
    path += '&end_time=' + (atTime(dates.end + 1, 0) / 1000 - 1)
  }
  return path
}

@ObservedV2
export class Matches {
  readonly word: string
  readonly exact: boolean
  readonly dates: Dates
  readonly page = new Query<Floor[]>(() => this.fetch())
  @Trace finished: boolean = false
  private readonly posts: Posts
  private offset: number = 0

  constructor(posts: Posts, word: string, exact: boolean = false, dates: Dates = {}) {
    this.posts = posts
    this.word = word
    this.exact = exact
    this.dates = dates
  }

  get floors(): Floor[] {
    return this.page.value ?? []
  }

  more(): void {
    if (!this.finished && !this.page.failure) {
      this.page.refresh()
    }
  }

  private async fetch(): Promise<Floor[]> {
    const path = searchPath(this.word, this.exact, this.dates, this.offset)
    const page = await this.posts.client.query<FloorData[]>(phrase($r('app.string.forum_search_forum')), path)
    const ids = new Set(this.floors.map((floor: Floor) => floor.floorId))
    const fresh = page.filter((row: FloorData) => !ids.has(row.floor_id))
    const rows = fresh.map((row: FloorData) => this.posts.floor(row))
    this.offset += page.length
    this.finished = page.length < pageSize || !rows.length
    return this.floors.concat(rows)
  }
}
