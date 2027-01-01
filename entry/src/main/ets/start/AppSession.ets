import { push } from '../platform/PushRegistration'
import { WindowAppearance } from '../platform/WindowAppearance'
import { UpgradeJournal } from '../upgrade/UpgradeJournal'
import { PublicServices } from 'campus'
import { Timetable } from 'academic'
import { campusSnapshot, CampusSnapshot } from '../widget/CampusSnapshot'
import { TodayForm } from '../widget/TodayForm'
import { School } from './School'
import { common } from '@kit.AbilityKit'
import { phrase, AccountStore, CampusClient, Network, RequestLog, SearchHistory, Student } from 'core'
import { ForumAccount, Photos } from 'forum'
import { CommunitySession, FudanSession, Verify } from 'identity'
import { CourseReviews } from 'reviews'

export class Community {
  readonly login: CommunitySession
  readonly store: AccountStore
  readonly forum: ForumAccount
  readonly courses: CourseReviews
  readonly history: SearchHistory

  get label(): string {
    const profile = this.forum.profile
    return this.login.email.replace(/^(.).*@/, '$1•••@') || (profile ?
      phrase($r('app.string.entry_user'), profile.userId.toString()) : '')
  }

  constructor(context: common.UIAbilityContext, login: CommunitySession, photos: Photos) {
    this.login = login
    this.store = new AccountStore(context, 'community', login.owner)
    this.forum = new ForumAccount(login, this.store, photos)
    this.courses = new CourseReviews(login.reviews)
    this.history = new SearchHistory(this.store, 'courseSearch')
  }
}

@ObservedV2
export class AppSession {
  readonly appearance: WindowAppearance
  readonly network: Network
  readonly services: PublicServices
  readonly photos: Photos
  readonly options: AccountStore
  @Trace school?: School
  @Trace community?: Community
  @Trace opened: boolean = false
  @Trace hideForum: boolean = false
  private readonly context: common.UIAbilityContext
  private readonly widget: TodayForm

  constructor(context: common.UIAbilityContext) {
    this.context = context
    this.options = new AccountStore(context, 'appearance', 'device')
    this.appearance = new WindowAppearance(context, this.options)
    this.network = new Network(this.options, () => this.school?.login)
    this.services = new PublicServices(this.network)
    this.photos = new Photos(context, this.network)
    this.widget = new TodayForm(context, this.log)
  }

  get log(): RequestLog {
    return this.network.log
  }

  @Computed
  get currentTable(): Timetable | undefined {
    return this.school?.current.table
  }

  @Computed
  get campusCards(): CampusSnapshot | undefined {
    return this.school ? campusSnapshot(this.school.home) : undefined
  }

  @Monitor('school', 'campusCards')
  private updateCampusCards(): void {
    this.widget.updateCampus(this.campusCards)
  }

  @Monitor('school', 'currentTable')
  private updateWidget(): void {
    this.widget.update(this.currentTable)
  }

  async restore(verify: Verify): Promise<void> {
    const start = Date.now()
    try {
      await new UpgradeJournal(this.context, this.log).run(this.options, this.network, this.appearance)
    } catch {
      this.log.record(phrase($r('app.string.entry_upgrade')), phrase($r('app.string.entry_transfer')), start)
    }
    this.hideForum = this.options.read<boolean>('hideForum') ?? false
    const restored = await Promise.allSettled([
      FudanSession.restore(this.network, verify),
      CommunitySession.restore(this.network)
    ])
    const school = restored[0]
    const community = restored[1]
    // 校外茶楼依赖复旦会话，两个账号可并行读取，按使用顺序交给界面。
    if (school.status === 'fulfilled' && school.value) {
      this.enroll(school.value)
    }
    if (community.status === 'fulfilled' && community.value) {
      this.join(community.value)
    }
    this.opened = !!this.school || !!this.community
    if (school.status === 'rejected' || community.status === 'rejected') {
      throw new Error(phrase($r('app.string.entry_restore_account')))
    }
  }

  enroll(account: Student, services: CampusClient = this.services): void {
    this.school = new School(this.context, account, services)
    this.school.timetable.load()
  }

  join(account: CommunitySession): void {
    this.community?.login.close()
    this.community = new Community(this.context, account, this.photos)
    this.community.forum.identify()
    push.connect(account.forum, this.options, this.log)
    this.community.forum.inbox.load(false, true)
  }

  async leaveSchool(): Promise<void> {
    await this.school?.login.logout()
    this.school = undefined
    this.network.resetRoutes()
    this.opened = !!this.community
  }

  async leaveCommunity(): Promise<void> {
    await push.disconnect()
    await this.community?.login.logout()
    this.community = undefined
    this.opened = !!this.school
  }

  setForumHidden(hidden: boolean): Promise<void> {
    this.hideForum = hidden
    return this.options.write('hideForum', hidden)
  }
}
