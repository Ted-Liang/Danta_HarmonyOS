import { Page, Routes, Destination } from './Routes'
import { common } from '@kit.AbilityKit'
import { Card, Service } from 'campus'
import { Article, campusPage } from '../platform/SchoolWeb'
import { scanThread } from '../platform/ScanThread'
import { entryLink, Shortcut } from './EntryLink'
import { Tab, visibleTabs } from './MainTabs'
import { failureText } from 'core'
import { ForumAction, Published, ThreadLocation } from 'forum'
import { Verification } from 'identity'
import { AppSession } from '../start/AppSession'

export enum Settings {
  Main = 'settings',
  Accounts = 'accounts',
  Theme = 'theme',
  Color = 'color',
  Language = 'language',
  Proxy = 'proxy',
  Licenses = 'licenses',
  Forum = 'forum',
  About = 'about'
}

@ObservedV2
export class OpenTarget {
  readonly paths = new NavPathStack()
  readonly session: AppSession
  @Trace private selected: Tab = Tab.Campus
  split: boolean = false
  @Trace settings?: Settings
  readonly settingsPaths = new NavPathStack()
  private readonly ui: UIContext
  private returnPanel?: Settings
  private returnDepth: number = 0

  constructor(session: AppSession, ui: UIContext) {
    this.session = session
    this.ui = ui
    this.paths.setInterception({
      didShow: (_from, _to, operation: NavigationOperation) => {
        if (this.returnPanel && operation === NavigationOperation.POP && this.paths.size() === this.returnDepth) {
          this.settings = this.returnPanel
          this.returnPanel = undefined
        }
      }
    })
  }

  @Computed
  get tabs(): Tab[] {
    return visibleTabs(!!this.session.school, this.session.hideForum)
  }

  @Computed
  get tab(): Tab {
    return this.tabs.includes(this.selected) ? this.selected : this.tabs[0]
  }

  select(tab: Tab): void {
    if (this.split && tab !== this.tab) {
      this.paths.clear(false)
    }
    this.selected = tab
  }

  // 左栏点选会更换整条详情路径，右栏内的引用仍逐页返回。
  fromList(target: Destination): void {
    if (this.split && this.paths.size()) {
      this.paths.clear(false)
    }
    this.push(target)
  }

  get reading(): boolean {
    const pages = this.paths.getAllPathName()
    const current = pages[pages.length - 1]
    return !this.settings && (current === Routes.thread.name || current === Routes.course.name || current === Routes.selection.name ||
      (current === Routes.image.name && pages[pages.length - 2] === Routes.thread.name))
  }

  showSettings(root: Settings = Settings.Main): void {
    this.settingsPaths.clear(false)
    this.settings = root
  }

  push(target: Destination): void {
    this.paths.pushPath(typeof target === 'string' ? new NavPathInfo(target, undefined) : target)
  }

  fromSettings(target: Destination): void {
    // 系统返回不带页面结果，保留半窗内的路径，外层回到原深度时再展开。
    this.returnPanel = this.settings
    this.returnDepth = this.paths.size()
    this.settings = undefined
    this.push(target)
  }

  signIn(graduate?: boolean): void {
    if (graduate === undefined) {
      this.push(Page.Community)
    } else {
      this.push(Routes.fudan.to(graduate))
    }
  }

  verify(challenge: Verification): void {
    this.push(Routes.verify.to(challenge))
  }

  followLink(): void {
    const target = entryLink.pending
    if (target === undefined || !this.session.opened) {
      return
    }
    const campus = typeof target === 'string' && target !== Shortcut.Inbox
    if (!(campus ? this.session.school : this.session.community)) {
      this.showSettings(Settings.Accounts)
      return
    }
    this.returnPanel = undefined
    entryLink.pending = undefined
    this.settings = undefined
    this.paths.clear(false)
    if (target === Shortcut.Schedule) {
      this.today()
    } else if (target === Shortcut.Inbox) {
      this.selected = Tab.Forum
      this.forum(ForumAction.Messages)
    } else if (typeof target === 'string') {
      this.selected = Tab.Campus
      this.push(target === Shortcut.Pass ? Page.Pass : Routes.campus.to(target))
    } else {
      this.selected = Tab.Forum
      this.thread({ id: target.id, floor: target.floor })
    }
  }

  private today(): void {
    const schedule = this.session.school?.schedule
    if (schedule) {
      schedule.today().catch(() => this.show($r('app.string.entry_cant_save')))
      schedule.agenda = true
      this.selected = Tab.Schedule
    }
  }

  card(card: Card): void {
    if (card.link) {
      this.article({ title: card.name, link: card.link })
    } else if (card.service === Service.Today) {
      this.today()
    } else {
      this.session.school?.home.motion.prepare(this.ui, card.key)
      this.push(Routes.campus.to(card.service))
    }
  }

  article(article: Article): void {
    if (campusPage(article.link)) {
      this.push(Routes.web.to(article))
    } else {
      this.browse(article.link)
    }
  }

  async browse(link: string): Promise<void> {
    if (!/^https?:\/\//i.test(link)) {
      this.show($r('app.string.entry_link_only'))
      return
    }
    const context = this.ui.getHostContext() as common.UIAbilityContext
    try {
      await context.startAbility({
        action: 'ohos.want.action.viewData', entities: ['entity.system.browsable'], uri: link
      })
    } catch {
      this.show($r('app.string.entry_open_failed'))
    }
  }

  async forum(action: ForumAction): Promise<void> {
    if (action === ForumAction.Scan) {
      const target = await scanThread(this.ui)
      if (target) {
        entryLink.pending = target
      }
    } else if (action === ForumAction.Settings || action === ForumAction.Preferences) {
      this.showSettings(action === ForumAction.Settings ? Settings.Main : Settings.Forum)
    } else {
      this.fromList(action)
    }
  }

  async thread(target: ThreadLocation): Promise<void> {
    const account = this.session.community
    if (!account) {
      return
    }
    if (target.id) {
      this.push(Routes.thread.to(target))
      return
    }
    try {
      if (target.floor === undefined) {
        this.show($r('app.string.entry_no_floor'))
        return
      }
      const id = await account.forum.ownerOf(target.floor)
      if (account === this.session.community) {
        this.push(Routes.thread.to({ id, floor: target.floor, messageId: target.messageId }))
      }
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  drafts(): void {
    const history = this.paths.getAllPathName()
    if (history[history.length - 2] === ForumAction.Drafts) {
      this.paths.pop()
    } else {
      this.paths.replacePathByName(ForumAction.Drafts, undefined)
    }
  }

  published(post: Published): void {
    const target: ThreadLocation = { id: post.id }
    this.paths.replacePath(Routes.thread.to(target))
  }

  show(message: ResourceStr): void {
    this.ui.getPromptAction().showToast({ message })
  }
}
