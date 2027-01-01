import { util } from '@kit.ArkTS'
import { phrase, failureText, afterFailure, Delivery, DraftFile, ServiceFailure, FailureKind } from 'core'
import { ForumAccount } from '../account/ForumAccount'
import { Channel } from '../feed/Divisions'
import { Tag } from '../reading/Post'
import { DraftImages, SavedPhoto } from './DraftImages'

interface NewPost {
  content: string
  tags?: Tag[]
}

interface Result {
  hole_id: number
}

export interface SavedPost {
  text: string
  tags: string[]
  photos: SavedPhoto[]
  time: number
  division?: number
  unconfirmed?: boolean
  cursor?: number
}

export interface Published {
  id: number
  notice: string
}

@ObservedV2
export class PublishPost {
  readonly file: DraftFile<SavedPost>
  readonly account: ForumAccount
  @Trace text: string = ''
  @Trace tags: string[] = []
  readonly images: DraftImages
  @Trace division?: number
  @Trace state: Delivery = Delivery.Editing
  @Trace error: string = ''
  cursor?: number

  constructor(account: ForumAccount, key?: string) {
    this.account = account
    this.file = new DraftFile<SavedPost>(account.store.records, key || 'post/' + util.generateRandomUUID())
    const saved = key ? this.file.read() : undefined
    this.images = new DraftImages(account, () => this.changed(), saved?.photos)
    if (saved) {
      this.text = saved.text
      this.tags = saved.tags
      if (saved.unconfirmed) {
        this.state = Delivery.Unconfirmed
        this.error = phrase($r('app.string.forum_uncertain'))
      }
      this.division = saved.division
      this.cursor = saved.cursor
    }
  }

  @Computed
  get destination(): Channel | undefined {
    const channels = this.account.divisions.writing
    return this.division === undefined ? channels[0] : channels.find((channel: Channel) => channel.id === this.division)
  }

  @Computed
  get sending(): boolean {
    return this.state === Delivery.Sending || this.state === Delivery.Sent
  }

  @Computed
  get ready(): boolean {
    return this.state === Delivery.Editing && this.destination?.id !== undefined &&
      (!!this.text.trim() || this.images.items.length > 0) && this.images.uploaded
  }

  @Monitor('text', 'tags', 'division')
  changed(): void {
    if (this.state === Delivery.Editing) {
      this.file.schedule(this.snapshot())
    }
  }

  private snapshot(): SavedPost | undefined {
    if (!this.text.trim() && !this.images.items.length && !this.tags.length) {
      return undefined
    }
    return {
      text: this.text, tags: this.tags, photos: this.images.saved, division: this.division,
      time: Date.now(), cursor: this.cursor, unconfirmed: this.state !== Delivery.Editing
    }
  }

  resume(): void {
    this.state = Delivery.Editing
    this.error = ''
    this.changed()
  }

  private body(): NewPost {
    const tags = this.tags.map((name: string): Tag => {
      return this.account.tags.find((tag: Tag) => tag.name === name) ?? { name }
    })
    return { content: this.images.content(this.text), tags: tags.length ? tags : undefined }
  }

  async publish(): Promise<Published | undefined> {
    const division = this.destination?.id
    if (division === undefined || !this.ready) {
      return undefined
    }
    this.state = Delivery.Sending
    this.error = ''
    await this.file.write(this.snapshot())
    let result: Result
    try {
      result = await this.account.client.submit<Result>(phrase($r('app.string.forum_publish_post')), 'POST',
        '/divisions/' + division + '/holes', this.body())
      if (!result.hole_id) {
        throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.forum_missing_id')))
      }
    } catch (error) {
      this.state = afterFailure(error as Error)
      this.error = this.state === Delivery.Unconfirmed ? phrase($r('app.string.forum_uncertain')) : failureText(error as Error)
      await this.file.write(this.snapshot())
      return undefined
    }
    this.state = Delivery.Sent
    const notice = await this.images.discard(this.file)
    await this.account.subscriptions.followOwnPost(result.hole_id)
    return { id: result.hole_id, notice }
  }
}
