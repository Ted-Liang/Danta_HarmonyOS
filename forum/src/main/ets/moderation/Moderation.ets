import { phrase, AuthorizedClient, Query } from 'core'
import { Posts } from '../api/PostData'
import { Floor, Hole, Tag } from '../reading/Post'
import { Reports, Subject } from './Reports'

interface Removal {
  delete_reason: string
}

interface Restore {
  restore_reason: string
}

interface Badge {
  special_tag: string
}

interface Penalty {
  days: number
  reason: string
}

export interface Revision {
  id: number
  time_created: string
  content: string
  reason: string
}

export interface Detail {
  hole: Hole
  floor: Floor
}

export interface HoleChange {
  lock?: boolean
  frozen?: boolean
  hidden?: boolean
  division_id?: number
  tags?: Tag[]
}

export enum RulingKind {
  Delete = 'delete',
  Restore = 'restore',
  Speaker = 'speaker',
  Badge = 'badge',
  Answer = 'answer',
  Reporter = 'reporter'
}

export const rulingTitles: Record<string, Resource> = {
  'delete': $r('app.string.forum_mod_remove'), 'restore': $r('app.string.forum_mod_restore'),
  'speaker': $r('app.string.forum_mod_speaker'), 'badge': $r('app.string.forum_mod_badge'),
  'answer': $r('app.string.forum_mod_answer'), 'reporter': $r('app.string.forum_mod_reporter')
}

export interface Decision {
  form: RulingKind
  text: string
  days: number
  version?: number
}

export class Moderation {
  readonly target: Subject
  readonly detail: Query<Detail>
  readonly history: Query<Revision[]>
  private readonly posts: Posts
  private readonly client: AuthorizedClient
  private readonly floorPath: string
  private readonly reports: Reports

  constructor(posts: Posts, target: Subject, reports: Reports) {
    this.reports = reports
    this.posts = posts
    this.client = posts.client
    this.target = target
    this.floorPath = '/floors/' + target.floorId
    this.detail = new Query<Detail>(() => this.read())
    this.history = new Query<Revision[]>(async () => {
      const rows = await this.client.query<Revision[]>(phrase($r('app.string.forum_revisions')), this.floorPath + '/history')
      return rows.sort((a: Revision, b: Revision) => b.id - a.id)
    })
  }

  private async read(): Promise<Detail> {
    const hole = await this.posts.get(this.target.holeId)
    const floor = this.target.floorId === hole.root.floorId ? hole.root : await this.posts.getFloor(this.target.floorId)
    return { hole, floor }
  }

  async change(change: HoleChange): Promise<void> {
    await this.client.commit(phrase($r('app.string.forum_manage_post')), 'PATCH',
      '/holes/' + this.target.holeId + '/_webvpn', change)
  }

  async apply(decision: Decision): Promise<void> {
    const path = this.floorPath
    const text = decision.text
    switch (decision.form) {
      case RulingKind.Delete: {
        const body: Removal = { delete_reason: text }
        await this.client.commit(phrase($r('app.string.forum_mod_remove')), 'DELETE', path, body)
        break
      }
      case RulingKind.Restore: {
        const body: Restore = { restore_reason: text }
        await this.client.commit(phrase($r('app.string.forum_mod_restore')), 'POST', path + '/restore/' + decision.version, body)
        break
      }
      case RulingKind.Badge: {
        const body: Badge = { special_tag: text }
        await this.client.commit(phrase($r('app.string.forum_mod_badge')), 'PATCH', path + '/_webvpn', body)
        break
      }
      case RulingKind.Speaker: {
        const body: Penalty = { days: decision.days, reason: text }
        await this.client.commit(phrase($r('app.string.forum_mod_speaker')), 'POST', '/penalty/' + this.target.floorId, body)
        break
      }
      case RulingKind.Answer:
      case RulingKind.Reporter: {
        const report = this.target.report
        if (!report) {
          throw new Error(phrase($r('app.string.forum_select_report')))
        }
        if (decision.form === RulingKind.Answer) {
          await this.reports.answer(report, text)
        } else {
          const body: Penalty = { days: decision.days, reason: text }
          await this.client.commit(phrase($r('app.string.forum_mod_reporter')), 'POST', '/reports/ban/' + report.id, body)
        }
        break
      }
    }
  }
}
