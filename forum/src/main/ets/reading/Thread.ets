import { phrase, failureText, FailureKind, ServiceFailure } from 'core'
import { FloorData, Posts, readVotes } from '../api/PostData'
import { Floor, Hole } from './Post'

const windowSize = 40

interface PageError {
  message: string
  before: boolean
}

@ObservedV2
export class Thread {
  readonly hole: Hole
  @Trace replies: Floor[] = []
  @Trace private pending?: Promise<void>
  @Trace problem?: PageError
  private readonly posts: Posts

  constructor(posts: Posts, hole: Hole) {
    this.posts = posts
    this.hole = hole
  }

  get id(): number {
    return this.hole.holeId
  }

  loaded(id: number): Floor | undefined {
    return this.hole.root.floorId === id ? this.hole.root : this.replies.find((item: Floor) => item.floorId === id)
  }

  // 查找可以向前翻页，阅读列表只在选中结果时切换。两边共用同一批楼层。
  forSearch(): Thread {
    const search = new Thread(this.posts, this.hole)
    search.replies = this.replies
    return search
  }

  get earlier(): boolean {
    return this.replies.length > 0 && this.replies[0].ranking > 1
  }

  get later(): boolean {
    return this.lastRank < this.hole.reply
  }

  private get lastRank(): number {
    return this.replies[this.replies.length - 1]?.ranking ?? 0
  }

  // 全站楼层号标识一条回复，ranking 从主帖的 0 开始计数，分页时跳过主帖。
  async read(id?: number): Promise<Floor> {
    if (id === undefined || id === this.hole.root.floorId) {
      this.replies = this.hole.reply ? await this.fetch(1, windowSize) : []
      return this.hole.root
    }
    const loaded = this.loaded(id)
    if (loaded) {
      return loaded
    }
    const target = this.hole.last?.floorId === id ? this.hole.last : await this.posts.getFloor(id)
    if (target.holeId !== this.id) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.forum_wrong_thread')))
    }
    return this.around(target.ranking, id)
  }

  async at(rank: number): Promise<Floor> {
    if (rank === 0) {
      return this.hole.root
    }
    return this.replies.find((item: Floor) => item.ranking === rank) ?? this.around(rank)
  }

  private async around(rank: number, id?: number): Promise<Floor> {
    const rows = await this.fetch(Math.max(1, rank - 8), windowSize)
    const target = rows.find((item: Floor) => item.ranking === rank)
    if (!target || (id !== undefined && target.floorId !== id)) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.forum_missing_floor')))
    }
    this.problem = undefined
    this.replies = rows
    return target
  }

  get loading(): boolean {
    return this.pending !== undefined
  }

  async complete(needed: () => boolean): Promise<void> {
    while (needed() && (this.earlier || this.later)) {
      await this.extend(this.earlier)
      if (this.problem) {
        return
      }
    }
  }

  extend(before: boolean): Promise<void> {
    if (this.pending) {
      return this.pending
    }
    if (before ? !this.earlier : !this.later) {
      return Promise.resolve()
    }
    this.pending = this.addPage(before).finally(() => this.pending = undefined)
    return this.pending
  }

  private async addPage(before: boolean): Promise<void> {
    this.problem = undefined
    const current = this.replies
    const first = current[0]?.ranking ?? 1
    const start = before ? Math.max(1, first - windowSize) : this.lastRank + 1
    try {
      const part = await this.fetch(start, before ? first - start : windowSize)
      // 翻页途中可能已经跳到另一段，前一段的回复不能拼到新位置。
      if (this.replies === current) {
        this.replies = before ? part.concat(current) : current.concat(part)
      }
    } catch (error) {
      if (this.replies === current) {
        this.problem = { message: failureText(error as Error), before }
      }
    }
  }

  private async fetch(offset: number, size: number): Promise<Floor[]> {
    const path = '/holes/' + this.id + '/floors?offset=' + offset + '&size=' + size
    const rows = await this.posts.client.query<FloorData[]>(phrase($r('app.string.forum_thread_replies')), path)
    if (rows.length === 0) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.forum_missing_range')))
    }
    return rows.map((data: FloorData) => this.posts.floor(data))
  }

  async latest(): Promise<Floor | undefined> {
    const hole = await this.posts.get(this.id)
    return hole.reply ? hole.last : undefined
  }

  async append(floor: Floor): Promise<void> {
    if (floor.ranking >= this.hole.reply) {
      this.hole.reply = floor.ranking
      this.hole.last = floor
      if (!this.hole.frozen) {
        this.hole.updated = floor.created
      }
    }
    if (floor.ranking === this.lastRank + 1) {
      this.replies = this.replies.concat(floor)
    } else {
      await this.at(floor.ranking)
    }
  }

  async vote(floor: Floor, like: boolean): Promise<void> {
    const value = like ? (floor.votes.liked ? 0 : 1) : (floor.votes.disliked ? 0 : -1)
    const path = '/floors/' + floor.floorId + '/like/' + value
    readVotes(await this.posts.client.submit<FloorData>(phrase($r('app.string.forum_vote_floor')), 'POST', path), floor.votes)
  }

  async remove(floor: Floor): Promise<void> {
    const result = await this.posts.client.submit<FloorData>(phrase($r('app.string.forum_delete_floor')), 'DELETE',
      '/floors/' + floor.floorId)
    this.posts.floor(result)
  }
}
