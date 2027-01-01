import { FloorData } from '../api/PostData'
import { ForumAccount } from '../account/ForumAccount'
import { DraftImages, SavedPhoto } from './DraftImages'
import { phrase, failureText, afterFailure, Delivery, DraftFile, FailureKind, ServiceFailure } from 'core'
import { Floor, plainText } from '../reading/Post'

export interface Receipt {
  notice?: string
  floor?: Floor
}

interface TextBody {
  content: string
}

interface ReportBody {
  floor_id: number
  reason: string
}

export enum Writing {
  Reply = '回复',
  Edit = '编辑',
  Report = '举报'
}

interface ReplyTarget {
  holeId: number
  floorId: number
  mode: Writing
  name?: string
  excerpt?: string
}

export interface SavedReply {
  target: ReplyTarget
  text: string
  quote: boolean
  photos?: SavedPhoto[]
  unconfirmed?: boolean
  time: number
}

export function writingName(mode: Writing): string {
  switch (mode) {
    case Writing.Reply:
      return phrase($r('app.string.forum_reply'))
    case Writing.Edit:
      return phrase($r('app.string.forum_edit'))
    case Writing.Report:
      return phrase($r('app.string.forum_report'))
  }
}

export function draftKey(mode: Writing, holeId: number, floorId?: number): string {
  return 'draft/' + mode + '/' + holeId + '/' + (floorId ?? '')
}

@ObservedV2
export class ReplyDraft {
  readonly target: ReplyTarget
  readonly file: DraftFile<SavedReply>
  @Trace text: string
  @Trace quote: boolean
  @Trace state: Delivery = Delivery.Editing
  @Trace error: string = ''
  readonly images: DraftImages
  readonly account: ForumAccount

  constructor(account: ForumAccount, saved: SavedReply) {
    this.account = account
    this.target = saved.target
    this.file = new DraftFile<SavedReply>(account.store.records,
      draftKey(saved.target.mode, saved.target.holeId, saved.target.floorId))
    this.text = saved.text
    this.quote = saved.quote
    this.images = new DraftImages(account, () => this.changed(), saved.photos)
    if (saved.unconfirmed) {
      this.state = Delivery.Unconfirmed
      this.error = phrase($r('app.string.forum_unknown'))
    }
  }

  static start(account: ForumAccount, holeId: number, floor?: Floor, mode: Writing = Writing.Reply): ReplyDraft {
    const floorId = floor?.floorId ?? 0
    const saved = account.store.records.read<SavedReply>(draftKey(mode, holeId, floorId))
    if (saved) {
      return new ReplyDraft(account, saved)
    }
    const quote = mode === Writing.Reply && floor !== undefined
    const target: ReplyTarget = {
      holeId, mode, floorId, name: floor?.name,
      excerpt: floor && quote ? account.preferences.preview(floor).slice(0, 80) : undefined
    }
    const text = floor && mode === Writing.Edit ? floor.content : ''
    return new ReplyDraft(account, { target, text, quote, time: Date.now() })
  }

  @Computed
  get preview(): string {
    return plainText(this.text) || (this.images.items.length ? phrase($r('app.string.forum_image')) : '')
  }

  @Computed
  get busy(): boolean {
    return this.state === Delivery.Sending
  }

  @Computed
  get ready(): boolean {
    return this.state === Delivery.Editing && !!this.preview && this.images.uploaded
  }

  @Monitor('text', 'quote')
  changed(): void {
    if (this.state === Delivery.Editing) {
      this.file.schedule(this.snapshot())
    }
  }

  private snapshot(): SavedReply | undefined {
    if (!this.text.trim() && !this.images.items.length) {
      return undefined
    }
    return {
      target: this.target, text: this.text, quote: this.quote, photos: this.images.saved,
      unconfirmed: this.state !== Delivery.Editing, time: Date.now()
    }
  }

  resume(): void {
    this.state = Delivery.Editing
    this.error = ''
    this.changed()
  }

  async send(): Promise<Receipt | undefined> {
    this.state = Delivery.Sending
    this.error = ''
    await this.file.write(this.snapshot())
    let receipt: Receipt
    try {
      receipt = await this.deliver()
    } catch (error) {
      this.state = afterFailure(error as Error)
      this.error = this.state === Delivery.Unconfirmed ? phrase($r('app.string.forum_unknown')) : failureText(error as Error)
      await this.file.write(this.snapshot())
      return undefined
    }
    this.state = Delivery.Sent
    receipt.notice = await this.images.discard(this.file)
    return receipt
  }

  private async deliver(): Promise<Receipt> {
    const target = this.target
    if (target.mode === Writing.Report) {
      const report: ReportBody = { floor_id: target.floorId, reason: this.text.trim() }
      await this.account.client.commit(writingName(target.mode), 'POST', '/reports', report)
      return {}
    } else if (target.mode === Writing.Edit) {
      const edit: TextBody = { content: this.images.content(this.text) }
      const result = await this.account.client.submit<FloorData>(writingName(target.mode), 'PATCH', '/floors/' + target.floorId + '/_webvpn', edit)
      return this.received(result)
    } else {
      const quote = this.quote ? '##' + target.floorId + '\n' : ''
      const reply: TextBody = { content: quote + this.images.content(this.text) }
      const result = await this.account.client.submit<FloorData>(writingName(target.mode), 'POST', '/holes/' + target.holeId + '/floors', reply)
      return this.received(result)
    }
  }

  private received(result: FloorData): Receipt {
    if (!result.floor_id || result.hole_id !== this.target.holeId) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.forum_invalid_floor')))
    }
    return { floor: this.account.posts.floor(result) }
  }
}
