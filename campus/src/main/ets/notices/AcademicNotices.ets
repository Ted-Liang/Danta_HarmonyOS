import { url } from '@kit.ArkTS'
import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, plainText, Query, ServiceFailure } from 'core'

export interface Notice {
  title: string
  link: string
  date: string
}

export function readNotices(html: string, base: string, graduate: boolean): Notice[] {
  const start = html.indexOf('wp_article_list')
  if (start < 0) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_notice_error')))
  }
  const items = graduate ? /<li\b[^>]*>[\s\S]*?<\/li>/gi : /<tr\b[^>]*>[\s\S]*?<\/tr>/gi
  const result: Notice[] = []
  for (const row of html.slice(start).match(items) ?? []) {
    const anchor = row.match(/<a\b([^>]+)>([\s\S]*?)<\/a>/i)
    const link = anchor?.[1].match(/\bhref=["']([^"']+)["']/i)?.[1]
    const date = row.match(/\d{4}-\d\d-\d\d/)?.[0]
    if (anchor && link && date) {
      const title = anchor[1].match(/\btitle=["']([^"']+)["']/i)?.[1] || anchor[2]
      result.push({ title: plainText(title), date, link: url.URL.parseURL(link, base).href })
    }
  }
  return result
}

export class AcademicNotices {
  readonly latest: Query<Notice[]>
  readonly title: Resource
  private readonly client: CampusClient
  private readonly graduate: boolean

  constructor(client: CampusClient, graduate: boolean) {
    this.client = client
    this.graduate = graduate
    this.title = graduate ? $r('app.string.campus_grad_notices') : $r('app.string.campus_notices')
    this.latest = new Query<Notice[]>(() => this.page(1))
  }

  async page(page: number): Promise<Notice[]> {
    const base = this.graduate ? 'https://gs.fudan.edu.cn/tzgg/' : 'https://jwc.fudan.edu.cn/9397/'
    const address = base + 'list' + (page === 1 ? '' : String(page)) + '.htm'
    const response = await this.client.query(phrase($r('app.string.campus_academic_news')), new rcp.Request(address))
    return readNotices(response.toString() ?? '', base, this.graduate)
  }
}
