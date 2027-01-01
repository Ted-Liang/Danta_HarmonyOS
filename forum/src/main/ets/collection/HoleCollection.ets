import { phrase, FailureKind, Query, ServiceFailure } from 'core'
import { HoleData, Posts } from '../api/PostData'
import { Hole } from '../reading/Post'

interface Membership {
  data: number[]
}

interface HoleReference {
  hole_id: number
}

@ObservedV2
export class HoleCollection {
  private readonly title: Resource
  private readonly membership: Query<Set<number>>
  @Trace readonly busy: Set<number> = new Set<number>()
  private readonly path: string
  private readonly posts: Posts
  private writes: Promise<void> = Promise.resolve()

  constructor(posts: Posts, path: string, title: Resource) {
    this.posts = posts
    this.path = path
    this.title = title
    this.membership = new Query<Set<number>>(async () => {
      const response = await posts.client.query<Membership>(this.label, path + '?plain=true')
      return this.membership.value ?? new Set(response.data)
    })
  }

  get label(): string {
    return phrase(this.title)
  }

  has(id: number): boolean {
    return this.membership.value?.has(id) === true
  }

  async load(): Promise<void> {
    if (!this.membership.value) {
      await this.membership.refresh()
    }
  }

  async list(): Promise<Hole[]> {
    const previous = this.membership.value
    const data = await this.posts.client.query<HoleData[]>(this.label, this.path)
    if (previous === this.membership.value) {
      this.membership.value = new Set(data.map((post: HoleData) => post.hole_id))
    }
    return data.map((post: HoleData) => this.posts.hole(post))
  }

  protected async change(id: number, desired?: boolean): Promise<boolean> {
    this.busy.add(id)
    try {
      if (desired === undefined) {
        await this.load()
        if (!this.membership.value && this.membership.failure) {
          throw this.membership.failure
        }
      }
      const enable = desired ?? !this.has(id)
      // 接口返回整份列表。前一笔完成后再发下一笔，才能按操作顺序接收全量结果。
      const update = () => this.write(id, enable)
      this.writes = this.writes.then(update, update)
      await this.writes
      return enable
    } finally {
      this.busy.delete(id)
    }
  }

  private async write(id: number, enable: boolean): Promise<void> {
    const body: HoleReference = { hole_id: id }
    const result = await this.posts.client.submit<Membership>(this.label, enable ? 'POST' : 'DELETE', this.path, body)
    this.membership.value = new Set(result.data)
    if (this.has(id) !== enable) {
      throw new ServiceFailure(FailureKind.Rejected, this.label + '  ' + phrase($r('app.string.forum_stale')))
    }
  }
}

@ObservedV2
export class Favorites extends HoleCollection {
  constructor(posts: Posts) {
    super(posts, '/user/favorites', $r('app.string.forum_star'))
  }

  async star(hole: Hole): Promise<Resource> {
    const enabled = await this.change(hole.holeId)
    if (hole.favoriteCount !== undefined) {
      hole.favoriteCount += enabled ? 1 : -1
    }
    return enabled ? $r('app.string.forum_starred') : $r('app.string.forum_unstarred')
  }
}
