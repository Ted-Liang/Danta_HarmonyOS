import { phrase, AccountStore, Preference } from 'core'
import { brief, Floor, Hole, Tag } from '../reading/Post'

export enum SensitiveContent {
  Show = '直接显示',
  Fold = '折叠显示',
  Hide = '隐藏帖子'
}

export class ForumPreferences {
  readonly background: Preference<string>
  readonly showReply: Preference<boolean>
  readonly showImages: Preference<boolean>
  readonly showBanners: Preference<boolean>
  readonly summaries: Preference<boolean>
  readonly recommend: Preference<boolean>
  readonly clean: Preference<boolean>
  readonly sensitive: Preference<SensitiveContent>
  readonly hiddenTags: Preference<string[]>
  readonly hiddenPosts: Preference<number[]>
  readonly blocked: Preference<string[]>
  readonly words: Preference<string[]>

  constructor(store: AccountStore) {
    this.background = new Preference<string>(store, 'background', '')
    this.showReply = new Preference(store, 'replyPreview', true)
    this.showImages = new Preference(store, 'showImages', true)
    this.showBanners = new Preference(store, 'showBanners', true)
    this.summaries = new Preference(store, 'summaries', true)
    this.recommend = new Preference(store, 'recommend', true)
    this.clean = new Preference(store, 'clean', false)
    this.sensitive = new Preference<SensitiveContent>(store, 'sensitive', SensitiveContent.Fold)
    this.hiddenTags = new Preference<string[]>(store, 'hiddenTags', [])
    this.hiddenPosts = new Preference<number[]>(store, 'hiddenPosts', [])
    this.blocked = new Preference<string[]>(store, 'blocked', [])
    this.words = new Preference<string[]>(store, 'words', [])
  }

  hides(hole: Hole): boolean {
    return this.hiddenPosts.value.includes(hole.holeId) ||
      this.words.value.some((word: string) => hole.root.content.includes(word)) ||
      hole.tags.some((tag: Tag) => this.hiddenTags.value.includes(tag.name)) ||
      (this.sensitive.value === SensitiveContent.Hide && sensitive(hole.tags))
  }

  showSummary(hole: Hole): boolean {
    return this.summaries.value && hole.hasSummary &&
      !this.blocked.value.some((key: string) => key.startsWith(hole.holeId + '@'))
  }

  isBlocked(floor: Floor): boolean {
    return this.blocked.value.includes(floor.holeId + '@' + floor.name)
  }

  preview(floor: Floor): string {
    return this.isBlocked(floor) ? phrase($r('app.string.forum_blocked')) : readable(brief(floor), this.clean.value)
  }

  covers(tags?: Tag[]): boolean {
    return this.sensitive.value === SensitiveContent.Fold && sensitive(tags)
  }

  hidePost(id: number, hidden: boolean): Promise<void> {
    const ids = this.hiddenPosts.value
    return this.hiddenPosts.set(hidden ? ids.concat(id) : ids.filter((n: number) => n !== id))
  }

  // 匿名昵称只在同一帖子内标识同一个人。
  block(key: string, muted: boolean): Promise<void> {
    const keys = this.blocked.value
    return this.blocked.set(muted ? keys.concat(key) : keys.filter((value: string) => value !== key))
  }
}

function sensitive(tags?: Tag[]): boolean {
  return tags?.some((tag: Tag) => tag.name.startsWith('*')) === true
}

export const collapsedFaces = ['😅', '😄', '😋', '🥰', '🤭', '😊', '😍', '😇', '🤗', '😁', '🤤', '😡', '🥵', '🤓']

const cleanPattern = new RegExp('[' + collapsedFaces.join('') + ']', 'gu')

export function readable(text: string, clean: boolean): string {
  if (!clean) {
    return text
  }
  return text.replace(cleanPattern, '') || phrase($r('app.string.forum_faces_hidden'))
}
