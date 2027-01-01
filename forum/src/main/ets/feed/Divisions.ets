import { HoleData, Posts } from '../api/PostData'
import { phrase, AccountStore, failureText } from 'core'
import { Hole } from '../reading/Post'

interface Notice {
  description: string
}

interface DivisionData {
  division_id: number
  name: string
  description?: string
  pinned?: HoleData[]
}

export interface Division {
  divisionId: number
  name: string
  description?: string
  pinned?: Hole[]
}

export interface Channel {
  name: ResourceStr
  id?: number
}

interface BoardInfo {
  title: Resource
  tip: Resource
}

const main: BoardInfo = { title: $r('app.string.forum_title'), tip: $r('app.string.forum_main_tip') }
const boards: Record<string, BoardInfo> = {
  '圆桌': { title: $r('app.string.forum_roundtable'), tip: $r('app.string.forum_roundtable_tip') },
  '评教': { title: $r('app.string.forum_courses'), tip: $r('app.string.forum_courses_tip') },
  '站务': { title: $r('app.string.forum_site'), tip: $r('app.string.forum_site_tip') },
  '交易': { title: $r('app.string.forum_market'), tip: $r('app.string.forum_market_tip') }
}

@ObservedV2
export class Divisions {
  @Trace items: Division[]
  @Trace problem: string = ''
  private readonly posts: Posts
  private readonly store: AccountStore
  private request?: Promise<void>

  constructor(posts: Posts, store: AccountStore) {
    this.posts = posts
    this.store = store
    this.items = store.read<Division[]>('divisions') ?? []
  }

  // 阅读时聚合所有分区。发帖沿用服务端排在第一位的默认分区。
  @Computed
  get reading(): Channel[] {
    const channels: Channel[] = [{ name: main.title }]
    const names = Object.keys(boards)
    const others = this.items.slice(1)
    for (const name of names) {
      const match = others.find((item: Division) => item.name === name)
      if (match) {
        channels.push({ name: boards[name].title, id: match.divisionId })
      }
    }
    others.filter((item: Division) => !names.includes(item.name))
      .forEach((item: Division) => channels.push({ name: item.name, id: item.divisionId }))
    return channels
  }

  @Computed
  get writing(): Channel[] {
    return this.reading.map((item: Channel): Channel => {
      return { name: item.name, id: item.id ?? this.items[0]?.divisionId }
    })
  }

  current(id?: number): Division | undefined {
    return id === undefined ? this.items[0] : this.items.find((item: Division) => item.divisionId === id)
  }

  name(id: number): string {
    const name = this.writing.find((item: Channel) => item.id === id)?.name ?? ''
    return typeof name === 'string' ? name : phrase(name)
  }

  introduction(division?: Division): ResourceStr {
    if (!division) {
      return main.tip
    }
    const info = division.divisionId === this.items[0].divisionId ? main : boards[division.name]
    return division.description || info?.tip || ''
  }

  refresh(): Promise<void> {
    this.request = this.request ?? this.fetch().finally(() => this.request = undefined)
    return this.request
  }

  async announce(board: Division, description: string): Promise<void> {
    const body: Notice = { description }
    const result = await this.posts.client.submit<Notice>(phrase($r('app.string.forum_edit_notice')), 'PATCH',
      '/divisions/' + board.divisionId + '/_webvpn', body)
    this.items = this.items.map((item: Division): Division => {
      return board.divisionId === item.divisionId ?
        { divisionId: item.divisionId, name: item.name, description: result.description, pinned: item.pinned } : item
    })
  }

  private async fetch(): Promise<void> {
    this.problem = ''
    try {
      const items = await this.posts.client.query<DivisionData[]>(phrase($r('app.string.forum_boards')), '/divisions')
      this.items = items.map((item: DivisionData): Division => {
        return { divisionId: item.division_id, name: item.name, description: item.description, pinned: item.pinned?.map((hole: HoleData) => this.posts.hole(hole)) }
      })
      const summary = this.items.map((item: Division): Division => {
        return { divisionId: item.divisionId, name: item.name }
      })
      await this.store.write('divisions', summary)
    } catch (error) {
      this.problem = failureText(error as Error)
    }
  }
}
