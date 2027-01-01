import { phrase, AuthorizedClient, failureText } from 'core'
import { FloorData } from '../api/PostData'

interface Answer {
  result: string
}

export interface Report {
  id: number
  floor_id: number
  floor: FloorData
  time_created: string
  time_updated: string
  dealt: boolean
  reason: string
  result: string
}

export interface Subject {
  holeId: number
  floorId: number
  report?: Report
}

const pageSize = 20

@ObservedV2
export class ReportList {
  @Trace items: Report[] = []
  @Trace more: boolean = true
  @Trace refreshing: boolean = false
  @Trace loading: boolean = false
  @Trace problem: string = ''
  readonly done: boolean
  private readonly client: AuthorizedClient

  constructor(client: AuthorizedClient, done: boolean) {
    this.client = client
    this.done = done
  }

  async load(replace: boolean = false): Promise<void> {
    if (this.loading || (!replace && !this.more)) {
      return
    }
    this.loading = true
    this.refreshing = replace && !!this.items.length
    this.problem = ''
    const offset = replace ? 0 : this.items.length
    const url = '/reports?range=' + (this.done ? 1 : 0) + '&size=' + pageSize + '&offset=' + offset
    try {
      const batch = await this.client.query<Report[]>(phrase($r('app.string.forum_queue')), url)
      this.items = replace ? batch : this.items.concat(batch)
      this.more = batch.length === pageSize
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
      this.refreshing = false
    }
  }
}

@ObservedV2
export class Reports {
  readonly open: ReportList
  readonly done: ReportList
  private readonly client: AuthorizedClient

  constructor(client: AuthorizedClient) {
    this.client = client
    this.open = new ReportList(client, false)
    this.done = new ReportList(client, true)
  }

  // 处理结果会发给举报人，和对帖子、发言权限的修改分开提交。
  async answer(report: Report, result: string): Promise<void> {
    const body: Answer = { result }
    const saved = await this.client.submit<Report>(phrase($r('app.string.forum_mod_answer')), 'DELETE',
      '/reports/' + report.id, body)
    this.open.items = this.open.items.filter((item: Report) => item.id !== saved.id)
    this.done.items = [saved, ...this.done.items]
  }
}
