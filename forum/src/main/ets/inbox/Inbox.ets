import { phrase, AuthorizedClient, failureText } from 'core'

interface MessageData {
  floor_id?: number
  hole_id?: number
  content?: string
  reason?: string
}

interface RawMessage {
  message_id: number
  code: string
  message: string
  description?: string
  time_created: string
  has_read: boolean
  data?: MessageData
}

export interface Message {
  messageId: number
  code: string
  message: string
  description?: string
  created: string
  read: boolean
  holeId?: number
  floorId?: number
  content?: string
  reason?: string
}

function readMessage(item: RawMessage): Message {
  return {
    messageId: item.message_id, code: item.code, message: item.message, description: item.description,
    created: item.time_created, read: item.has_read, holeId: item.data?.hole_id, floorId: item.data?.floor_id,
    content: item.data?.content, reason: item.data?.reason
  }
}

interface ReadReceipt {
  has_read: boolean
}

export function discussion(message: Message): boolean {
  return ['favorite', 'subscription', 'reply', 'mention'].includes(message.code)
}

@ObservedV2
export class Inbox {
  @Trace items: Message[] = []
  @Trace loading: boolean = false
  @Trace finished: boolean = false
  @Trace problem: string = ''
  private readonly client: AuthorizedClient
  private readonly receipts = new Map<number, Promise<void>>()

  constructor(client: AuthorizedClient) {
    this.client = client
  }

  @Computed
  get unread(): number {
    return this.items.filter((item: Message) => !item.read).length
  }

  @Computed
  get updates(): boolean {
    return this.items.some((item: Message) => !item.read && discussion(item))
  }

  async load(older: boolean = false, unreadOnly: boolean = false): Promise<void> {
    if (this.loading || (older && this.finished)) {
      return
    }
    this.loading = true
    this.problem = ''
    try {
      const last = older ? this.items[this.items.length - 1]?.created : undefined
      const path = '/messages?not_read=' + unreadOnly + (last ? '&start_time=' + encodeURIComponent(last) : '')
      const page = (await this.client.query<RawMessage[]>(phrase($r('app.string.forum_inbox')), path)).map(readMessage)
      const messages = new Map<number, Message>()
      this.items.forEach((item: Message) => messages.set(item.messageId, item))
      // 服务端支持从未读改为已读。跨页重叠和迟到的响应都沿用已确认的回执。
      for (const item of page) {
        if (!messages.get(item.messageId)?.read) {
          messages.set(item.messageId, item)
        }
      }
      this.items = Array.from(messages.values()).sort((a: Message, b: Message) => b.messageId - a.messageId)
      if (!unreadOnly) {
        this.finished = page.length === 0 || page[page.length - 1].created === last
      }
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }

  read(message: Message): Promise<void> {
    const id = message.messageId
    if (message.read) {
      return Promise.resolve()
    }
    const existing = this.receipts.get(id)
    if (existing) {
      return existing
    }
    const body: ReadReceipt = { has_read: true }
    const receipt = this.client.commit(phrase($r('app.string.forum_mark_read')), 'DELETE', '/messages/' + id, body).then(() => {
      const current = this.items.find((item: Message) => item.messageId === id)
      if (current) {
        current.read = true
        this.items = this.items.slice()
      }
    }).finally(() => this.receipts.delete(id))
    this.receipts.set(id, receipt)
    return receipt
  }
}
