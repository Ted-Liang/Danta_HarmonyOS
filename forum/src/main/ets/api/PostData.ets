import { phrase, AuthorizedClient } from 'core'
import { Floor, Hole, namedTags, Tag, Votes } from '../reading/Post'

export interface FloorData {
  floor_id: number
  hole_id: number
  ranking: number
  content: string
  anonyname: string
  special_tag?: string
  time_created: string
  time_updated?: string
  deleted?: boolean
  is_me?: boolean
  liked?: boolean
  disliked?: boolean
  like?: number
  dislike?: number
  modified?: number
  mention?: FloorData[]
  fold?: string[]
}

interface Previews {
  first_floor: FloorData
  last_floor?: FloorData
}

export interface HoleData {
  hole_id: number
  division_id: number
  time_created: string
  time_updated: string
  time_deleted?: string
  tags?: Tag[]
  reply: number
  floors: Previews
  locked?: boolean
  frozen?: boolean
  hidden?: boolean
  favorite_count?: number
  subscription_count?: number
  ai_summary_available?: boolean
}

export function readVotes(data: FloorData, votes: Votes): void {
  votes.liked = !!data.liked
  votes.disliked = !!data.disliked
  votes.likes = data.like ?? 0
  votes.dislikes = data.dislike ?? 0
}

// 同一账号下，分区、搜索和阅读页共享仍在使用的帖子。离开页面后索引不保留正文。
class LiveItems<T extends object> {
  private readonly items = new Map<number, WeakRef<T>>()
  private readonly released = new FinalizationRegistry<number>((id: number) => {
    if (!this.items.get(id)?.deref()) {
      this.items.delete(id)
    }
  })

  current(id: number): T | undefined {
    return this.items.get(id)?.deref()
  }

  get(id: number, create: () => T): T {
    const live = this.current(id)
    if (live) {
      return live
    }
    const item = create()
    this.items.set(id, new WeakRef(item))
    this.released.register(item, id)
    return item
  }
}

export class Posts {
  readonly client: AuthorizedClient
  private readonly holes = new LiveItems<Hole>()
  private readonly floors = new LiveItems<Floor>()

  constructor(client: AuthorizedClient) {
    this.client = client
  }

  hole(data: HoleData): Hole {
    const root = this.floor(data.floors.first_floor)
    const hole = this.holes.get(data.hole_id, () => new Hole(data.hole_id, data.division_id, data.time_created, root))
    hole.divisionId = data.division_id
    hole.updated = data.time_updated
    hole.deleted = !!data.time_deleted
    hole.tags = namedTags(data.tags ?? [])
    hole.reply = data.reply
    hole.last = data.floors.last_floor ? this.floor(data.floors.last_floor) : undefined
    hole.locked = !!data.locked
    hole.hidden = !!data.hidden
    hole.frozen = !!data.frozen
    hole.hasSummary = !!data.ai_summary_available
    // 列表只初始化计数。刷新计数由详情请求和用户操作负责。
    hole.favoriteCount = hole.favoriteCount ?? data.favorite_count
    hole.subscriptionCount = hole.subscriptionCount ?? data.subscription_count
    return hole
  }

  floor(data: FloorData): Floor {
    const floor = this.floors.get(data.floor_id, () => this.newFloor(data))
    this.readBody(floor, data)
    floor.mine = !!data.is_me
    readVotes(data, floor.votes)
    // 引用只附带一层正文。用引用初始化新楼层时，保留已读楼层的表态与引用链。
    floor.mention = (data.mention ?? []).map((quote: FloorData) => this.floors.get(quote.floor_id, () => {
      const ref = this.newFloor(quote)
      this.readBody(ref, quote)
      return ref
    }))
    return floor
  }

  private newFloor(data: FloorData): Floor {
    return new Floor(data.floor_id, data.hole_id, data.ranking, data.time_created)
  }

  private readBody(floor: Floor, data: FloorData): void {
    floor.name = data.anonyname
    floor.badge = data.special_tag
    floor.content = data.content
    floor.updated = data.time_updated
    floor.deleted = !!data.deleted
    floor.modified = !!data.modified
    floor.fold = data.fold ?? []
  }

  async get(id: number): Promise<Hole> {
    const current = this.holes.current(id)
    const stars = current?.favoriteCount
    const follows = current?.subscriptionCount
    const data = await this.client.query<HoleData>(phrase($r('app.string.forum_original')), '/holes/' + id)
    const hole = this.hole(data)
    // 重新读帖时，保留请求发出后刚改过的计数。
    if (!current || stars === hole.favoriteCount) {
      hole.favoriteCount = data.favorite_count
    }
    if (!current || follows === hole.subscriptionCount) {
      hole.subscriptionCount = data.subscription_count
    }
    return hole
  }

  async getFloor(id: number): Promise<Floor> {
    return this.floor(await this.client.query<FloorData>(phrase($r('app.string.forum_find_reply')), '/floors/' + id))
  }
}
