import { phrase, moveItem, DraftFile, ForumService, failureText } from 'core'
import { ForumAccount } from '../account/ForumAccount'
import { Gallery } from '../media/Photos'

export interface SavedPhoto {
  uri: string
  link?: string
}

@ObservedV2
export class Attachment {
  readonly uri: string
  @Trace link?: string
  @Trace pending: boolean = false
  @Trace error: string = ''

  constructor(saved: SavedPhoto) {
    this.uri = saved.uri
    this.link = saved.link
  }

  async upload(service: ForumService): Promise<void> {
    this.pending = true
    this.error = ''
    try {
      this.link = await service.uploadImage(this.uri)
    } catch (error) {
      this.error = failureText(error as Error)
    } finally {
      this.pending = false
    }
  }
}

@ObservedV2
export class DraftImages {
  @Trace items: Attachment[]
  private readonly account: ForumAccount
  private removed: string[] = []
  private readonly onChange: () => void

  constructor(account: ForumAccount, onChange: () => void, saved: SavedPhoto[] = []) {
    this.onChange = onChange
    this.account = account
    this.items = saved.map((item: SavedPhoto) => new Attachment(item))
  }

  @Computed
  get uploaded(): boolean {
    return this.items.every((item: Attachment) => !!item.link)
  }

  async pick(): Promise<void> {
    const uris = await this.account.photos.local.pick()
    const added = uris.map((uri: string) => new Attachment({ uri }))
    this.items = this.items.concat(added)
    added.forEach((photo: Attachment) => this.upload(photo))
  }

  upload(photo: Attachment): void {
    photo.upload(this.account.service)
  }

  view(selected: Attachment): Gallery {
    return { links: this.items.map((item: Attachment) => item.uri), start: this.items.indexOf(selected) }
  }

  move(from: number, to: number): void {
    this.items = moveItem(this.items, from, to)
  }

  remove(item: Attachment): void {
    this.removed.push(item.uri)
    this.items = this.items.filter((other: Attachment) => other !== item)
  }

  @Computed
  get saved(): SavedPhoto[] {
    return this.items.map((item: Attachment): SavedPhoto => {
      return { uri: item.uri, link: item.link }
    })
  }

  @Monitor('saved')
  changed(): void {
    this.onChange()
  }

  content(text: string): string {
    const images = this.items.map((photo: Attachment) => '![](' + photo.link + ')')
    return [text.trim(), ...images].filter((line: string) => line.length > 0).join('\n\n')
  }

  // 落盘后再释放旧文件，写入失败时草稿箱里的上一版仍然能打开。
  async save<T>(file: DraftFile<T>): Promise<string> {
    await file.flush()
    return file.problem || this.clean(this.removed.splice(0))
  }

  async discard<T>(file: DraftFile<T>): Promise<string> {
    await file.write(undefined)
    return file.problem || this.clean(this.removed.splice(0).concat(this.items.map((item: Attachment) => item.uri)))
  }

  private async clean(uris: string[]): Promise<string> {
    try {
      await this.account.photos.local.remove(uris)
      return ''
    } catch {
      return phrase($r('app.string.forum_attachment_error'))
    }
  }
}
