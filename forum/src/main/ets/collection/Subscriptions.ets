import { phrase, AccountStore, failureText, FailureKind, ServiceFailure } from 'core'
import { Hole } from '../reading/Post'
import { Posts } from '../api/PostData'
import { HoleCollection } from './HoleCollection'

@ObservedV2
export class Subscriptions extends HoleCollection {
  @Trace readonly pending: Map<number, string> = new Map<number, string>()
  private readonly store: AccountStore

  constructor(posts: Posts, store: AccountStore) {
    super(posts, '/users/subscriptions', $r('app.string.forum_follow'))
    this.store = store
    for (const id of store.read<number[]>('pendingSubscriptions') ?? []) {
      this.pending.set(id, phrase($r('app.string.forum_pending')))
    }
  }

  // 帖子已经发表。后续重试只订阅这篇帖子，手动操作以用户最后的选择为准。
  async followOwnPost(id: number): Promise<void> {
    try {
      await this.change(id, true)
    } catch (error) {
      this.pending.set(id, failureText(error as Error))
      try {
        await this.remember()
      } catch {
        this.pending.set(id, phrase($r('app.string.forum_follow_failed')))
      }
    }
  }

  async subscribe(hole: Hole): Promise<Resource> {
    return this.update(hole, await this.change(hole.holeId))
  }

  async retry(hole: Hole): Promise<Resource> {
    return this.update(hole, await this.change(hole.holeId, true))
  }

  private async update(hole: Hole, enabled: boolean): Promise<Resource> {
    if (hole.subscriptionCount !== undefined) {
      hole.subscriptionCount += enabled ? 1 : -1
    }
    if (this.pending.delete(hole.holeId)) {
      try {
        await this.remember()
      } catch {
        throw new ServiceFailure(FailureKind.Rejected, phrase($r('app.string.forum_local_error')))
      }
    }
    return enabled ? $r('app.string.forum_followed') : $r('app.string.forum_unfollowed')
  }

  private remember(): Promise<void> {
    return this.store.write('pendingSubscriptions', Array.from(this.pending.keys()))
  }
}
