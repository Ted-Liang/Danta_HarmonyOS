import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, Query, readJson } from 'core'

export interface Announcement {
  title: string
  body: string
  publishedAt: string
}

interface News {
  announcements: Announcement[]
}

async function harmony(client: CampusClient): Promise<Announcement[]> {
  const response = await client.query(phrase($r('app.string.campus_app_news')),
    new rcp.Request('https://danta.ruanku.site/updates.json'))
  return readJson<News>(response).announcements
}

async function common(client: CampusClient): Promise<Announcement[]> {
  const url = 'https://danxi-static.fduhole.com/tmp_wait_for_json_editor.toml'
  const response = await client.query(phrase($r('app.string.campus_news')), new rcp.Request(url))
  const items: Announcement[] = []
  const text = response.toString() ?? ''
  for (const block of text.split('[[dev_notice]]').slice(1)) {
    const date = block.match(/^updated_at\s*=\s*"([^"]+)"/m)?.[1]
    const content = block.match(/^content\s*=\s*("(?:[^"\\\n]|\\.)*")/m)?.[1]
    if (date && content) {
      const body = JSON.parse(content) as string
      items.push({ title: body.split('\n')[0].trim(), body, publishedAt: date })
    }
  }
  return items
}

@ObservedV2
export class Announcements {
  readonly app: Query<Announcement[]>
  readonly team: Query<Announcement[]>

  constructor(client: CampusClient) {
    this.app = new Query<Announcement[]>(() => harmony(client))
    this.team = new Query<Announcement[]>(() => common(client))
  }

  @Computed
  get items(): Announcement[] {
    return (this.app.value ?? []).concat(this.team.value ?? []).sort((a: Announcement, b: Announcement) =>
      b.publishedAt.localeCompare(a.publishedAt))
  }

  refresh(): Promise<void[]> {
    return Promise.all([this.app.refresh(), this.team.refresh()])
  }
}
