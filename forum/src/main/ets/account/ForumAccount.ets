import { Reports } from '../moderation/Reports'
import { Photos } from '../media/Photos'
import { Subscriptions } from '../collection/Subscriptions'
import { Posts } from '../api/PostData'
import { ForumPreferences } from './ForumPreferences'
import { phrase, AccountStore, AuthorizedClient, ForumService, failureText, SearchHistory } from 'core'
import { Favorites } from '../collection/HoleCollection'
import { Divisions } from '../feed/Divisions'
import { Inbox } from '../inbox/Inbox'
import { Location, namedTags, Tag } from '../reading/Post'

interface ProfileConfig {
  notify: string[]
  show_folded?: string
}

interface ProfileChange {
  config: ProfileConfig
}

interface Profile {
  userId: number
  canPost: boolean
  config?: ProfileConfig
}

interface ProfileData {
  user_id: number
  is_admin: boolean
  has_answered_questions: boolean
  config?: ProfileConfig
}

@ObservedV2
export class ForumAccount {
  readonly service: ForumService
  readonly client: AuthorizedClient
  readonly store: AccountStore
  readonly photos: Photos
  readonly posts: Posts
  readonly preferences: ForumPreferences
  readonly divisions: Divisions
  readonly favorites: Favorites
  readonly subscriptions: Subscriptions
  readonly inbox: Inbox
  readonly searches: SearchHistory
  readonly viewedTags: SearchHistory
  @Trace reports?: Reports
  @Trace profile?: Profile
  @Trace profileProblem: string = ''
  @Trace history: Location[]
  @Trace tags: Tag[] = []
  private catalog?: Promise<void>

  constructor(service: ForumService, store: AccountStore, photos: Photos) {
    this.photos = photos
    this.service = service
    const client = service.forum
    this.client = client
    this.posts = new Posts(client)
    this.store = store
    this.preferences = new ForumPreferences(store)
    this.divisions = new Divisions(this.posts, store)
    this.favorites = new Favorites(this.posts)
    this.subscriptions = new Subscriptions(this.posts, store)
    this.searches = new SearchHistory(store, 'forumSearch')
    this.viewedTags = new SearchHistory(store, 'viewedTags')
    this.inbox = new Inbox(client)
    this.history = store.read<Location[]>('reading') ?? []
  }

  async identify(): Promise<Profile | undefined> {
    this.profileProblem = ''
    try {
      const user = await this.client.query<ProfileData>(phrase($r('app.string.forum_account')), '/users/me')
      this.profile = { userId: user.user_id, canPost: user.has_answered_questions, config: user.config }
      this.reports = user.is_admin ? this.reports ?? new Reports(this.client) : undefined
    } catch (error) {
      this.profileProblem = failureText(error as Error)
    }
    return this.profile
  }

  async notify(types: string[]): Promise<void> {
    const profile = this.profile
    if (profile) {
      const change: ProfileChange = { config: { notify: types, show_folded: profile.config?.show_folded } }
      const user = await this.client.submit<ProfileData>(phrase($r('app.string.forum_alert_settings')), 'PATCH',
        '/users/' + profile.userId + '/_webvpn', change)
      this.profile = { userId: profile.userId, canPost: profile.canPost, config: user.config }
    }
  }

  catalogTags(): Promise<void> {
    this.catalog = this.catalog ?? this.client.query<Tag[]>(phrase($r('app.string.forum_tag_catalog')),
      '/tags').then((tags: Tag[]) => {
      this.tags = namedTags(tags)
    }).catch((error: Error) => {
      this.catalog = undefined
      throw error
    })
    return this.catalog
  }

  async ownerOf(id: number): Promise<number> {
    return (await this.posts.getFloor(id)).holeId
  }

  remember(place: Location): Promise<void> {
    this.history = [place, ...this.history.filter((old: Location) => old.id !== place.id)].slice(0, 150)
    return this.store.write('reading', this.history)
  }
}
