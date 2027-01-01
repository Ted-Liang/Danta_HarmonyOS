import { phrase, ThreadAddress } from 'core'

export interface Tag {
  tag_id?: number
  name: string
  temperature?: number
}

export const postTagLimit = 10

// 「默认」是服务端的占位标签，旧帖也会返回空名称。
export function namedTags(tags: Tag[]): Tag[] {
  return tags.filter((tag: Tag) => tag.name !== '默认' && tag.name.trim().length > 0)
}

@ObservedV2
export class Votes {
  @Trace liked: boolean = false
  @Trace disliked: boolean = false
  @Trace likes: number = 0
  @Trace dislikes: number = 0
}

@ObservedV2
export class Floor {
  readonly floorId: number
  readonly holeId: number
  readonly ranking: number
  readonly created: string
  readonly votes: Votes = new Votes()
  @Trace name: string = ''
  @Trace badge?: string
  @Trace content: string = ''
  @Trace updated?: string
  @Trace deleted: boolean = false
  @Trace mine: boolean = false
  @Trace modified: boolean = false
  @Trace mention: Floor[] = []
  @Trace fold: string[] = []

  constructor(floorId: number, holeId: number, ranking: number, created: string) {
    this.floorId = floorId
    this.holeId = holeId
    this.ranking = ranking
    this.created = created
  }

  // 服务端从 0 计数，读者看到的主帖是 1F。
  get number(): number {
    return this.ranking + 1
  }
}

@ObservedV2
export class Hole {
  readonly holeId: number
  readonly created: string
  readonly root: Floor
  @Trace divisionId: number
  @Trace updated: string
  @Trace deleted: boolean = false
  @Trace tags: Tag[] = []
  @Trace reply: number = 0
  @Trace last?: Floor
  @Trace locked: boolean = false
  @Trace hidden: boolean = false
  @Trace frozen: boolean = false
  @Trace favoriteCount?: number
  @Trace subscriptionCount?: number
  @Trace hasSummary: boolean = false

  constructor(holeId: number, divisionId: number, created: string, root: Floor) {
    this.holeId = holeId
    this.divisionId = divisionId
    this.created = created
    this.updated = created
    this.root = root
  }
}

export interface Location extends ThreadAddress {
  messageId?: number
  replyKey?: string
}

export function author(floor: Floor, root?: Floor): string {
  if (floor.mine) {
    return phrase($r('app.string.forum_me'))
  }
  if (root && root.name === floor.name) {
    return phrase($r('app.string.forum_op'))
  }
  return floor.name
}

export function brief(floor: Floor): string {
  if (floor.deleted) {
    return phrase($r('app.string.forum_deleted'))
  }
  if (floor.fold.length) {
    return floor.fold.join(' ')
  }
  return plainText(floor.content)
}

export function plainText(text: string): string {
  return text.replace(/^(?:##\d+\s*\n)+(?=\S)/, '')
    .replace(/!\[[^\]]*\]\((?:danxi|dx)_\w+\)/g, () => phrase($r('app.string.forum_sticker')))
    .replace(/!\[[^\]]*\]\([^)]+\)/g, () => phrase($r('app.string.forum_photo')))
    .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1').trim()
}

export function relativeTime(time: string): string {
  const date = new Date(time)
  const minutes = Math.floor((Date.now() - date.getTime()) / 60000)
  if (minutes < 1) {
    return phrase($r('app.string.forum_now'))
  }
  if (minutes < 60) {
    return phrase($r('app.string.forum_minutes'), minutes)
  }
  if (minutes < 1440) {
    return phrase($r('app.string.forum_hours'), Math.floor(minutes / 60))
  }
  const day = phrase($r('app.string.core_date'), date.getMonth() + 1, date.getDate())
  return date.getFullYear() === new Date().getFullYear() ? day :
    phrase($r('app.string.core_full_date'), date.getFullYear(), day)
}
