import { Page, Routes } from '../navigation/Routes'
import { display, KeyboardAvoidMode } from '@kit.ArkUI'
import { CampusBoard, Card, HoldTarget } from 'campus'
import { SchoolDestination } from '../navigation/SchoolDestination'
import { CalendarAction, CalendarPlan, EditCourse, TimetablePage } from 'academic'
import { push } from '../platform/PushRegistration'
import { exportCalendar } from '../platform/CalendarFile'
import { common } from '@kit.AbilityKit'
import { HdsNavigation } from '@kit.UIDesignKit'
import {
  CommunityLogin, CommunitySession, FudanLogin, FudanSession,
  SignInPage, Verification, VerificationPage
} from 'identity'
import { CourseTarget, ReviewsPage } from 'reviews'
import { ForumAction, ForumPage, TagFilter, ThreadLocation } from 'forum'
import { LoadNotice, PageHeader, Palette, sheet } from 'design'
import { AppSession } from '../start/AppSession'
import { PrivacyConsent } from '../start/PrivacyConsent'
import { DiagnosticsPage } from '../settings/DiagnosticsPage'
import { SettingsSheet } from '../settings/SettingsSheet'
import { emptyPane, MainTabs, Tab } from '../navigation/MainTabs'
import { CommunityDestination } from '../navigation/Destinations'
import { EntryLink, entryLink } from '../navigation/EntryLink'
import { OpenTarget } from '../navigation/OpenTarget'

@Entry
@ComponentV2
struct Index {
  private readonly context = this.getUIContext().getHostContext() as common.UIAbilityContext
  private readonly consent = new PrivacyConsent(this.context)
  @Local private session: AppSession = new AppSession(this.context)
  private readonly placeholder = emptyPane(this.getUIContext())
  private readonly nav = new OpenTarget(this.session, this.getUIContext())
  @Local private accepted: boolean = this.consent.accepted
  @Local private restoring: boolean = this.accepted

  aboutToAppear(): void {
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE_WITH_CARET)
    this.session.appearance.apply()
    if (this.accepted) {
      this.restore()
    }
  }

  @Local private link: EntryLink = entryLink

  @Monitor('link.pending', 'restoring', 'session.opened', 'session.school', 'session.community')
  private openLink(): void {
    if (!this.restoring) {
      this.nav.followLink()
    }
  }

  private tick?: number
  private readonly mainWindow = this.context.windowStage.getMainWindowSync()
  private readonly screenshot = (): void => {
    if (this.nav.reading) {
      this.nav.show($r('app.string.entry_capture'))
    }
  }
  private readonly capture = (active: boolean): void => {
    if (active && this.nav.reading) {
      this.nav.show($r('app.string.entry_record'))
    }
  }

  onPageShow(): void {
    this.mainWindow.on('screenshot', this.screenshot)
    display.on('captureStatusChange', this.capture)
    this.tick = setInterval(() => this.session.school?.resume(), 30000)
    if (this.session.opened) {
      this.session.school?.resume()
      this.session.community?.forum.inbox.load(false, true)
      push.refresh()
    }
  }

  onPageHide(): void {
    this.mainWindow.off('screenshot', this.screenshot)
    display.off('captureStatusChange', this.capture)
    clearInterval(this.tick)
  }

  aboutToDisappear(): void {
    this.placeholder.dispose()
    this.session.services.close()
    this.session.photos.close()
  }

  onBackPress(): boolean {
    const home = this.session.school?.home
    if (home?.editor.editing && !this.nav.paths.size()) {
      home.saveLayout().catch(() => this.nav.show($r('app.string.entry_home_save_failed')))
      return true
    }
    return false
  }

  private async restore(): Promise<void> {
    try {
      await this.session.restore((challenge: Verification) => this.nav.verify(challenge))
    } catch (error) {
      this.nav.show($r('app.string.entry_restore_failed'))
    } finally {
      this.restoring = false
    }
  }

  build() {
    Stack() {
      HdsNavigation(this.nav.paths) {
        if (this.restoring) {
          Image($r('app.media.mark')).width(68).height(68).borderRadius(21)
        } else if (this.session.opened) {
          MainTabs({
            current: this.nav.tab, tabs: this.nav.tabs,
            editing: this.session.school?.home.editor.editing,
            select: (tab: Tab) => this.nav.select(tab),
            unread: this.session.community?.forum.inbox.unread ?? 0,
            campus: () => { this.campus() },
            forum: () => { this.forum() },
            reviews: () => { this.reviews() },
            schedule: () => { this.schedule() }
          }).brightness(this.session.school?.home.motion.brightness ?? 1)
        } else {
          SignInPage({
            mark: $r('app.media.mark'),
            hasStudent: !!this.session.school,
            hasCommunity: !!this.session.community,
            showAccounts: this.accepted,
            openSchool: (graduate: boolean) => this.nav.signIn(graduate),
            openCommunity: () => this.nav.signIn(),
            diagnose: () => this.nav.push(Page.Diagnostics),
            proceed: () => this.session.opened = true
          })
        }
      }
      .navDestination(this.destination)
      .customNavContentTransition((from: NavContentInfo, to: NavContentInfo, operation: NavigationOperation) => {
        const page = operation === NavigationOperation.PUSH ? to : from
        return page.name === Routes.campus.name ?
          this.session.school?.home.motion.animate(this.getUIContext(), from, to, operation) : undefined
      })
      .mode(this.session.opened && (this.nav.tab === Tab.Forum || this.nav.tab === Tab.Reviews) ?
        NavigationMode.Auto : NavigationMode.Stack)
      .navBarWidth('42%').navBarWidthRange({ minWidth: 340, maxWidth: 560 }).minContentWidth(370)
      .splitPlaceholder(this.placeholder)
      .enableDragBar(true)
      .onNavigationModeChange((mode: NavigationMode) => this.nav.split = mode === NavigationMode.Split)
      .hideTitleBar(true)
      .backgroundColor(Palette.background)
    }.width('100%').height(LayoutPolicy.matchParent)
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
    .bindSheet(this.nav.settings !== undefined, this.settings,
      sheet(undefined, () => this.nav.settings = undefined, SheetSize.LARGE, () => {
        if (this.nav.settingsPaths.size() === 0) {
          return false
        }
        this.nav.settingsPaths.pop()
        return true
      }))
    .onAppear(() => {
      if (!this.accepted) {
        this.consent.show(this.getUIContext(), () => {
          this.accepted = true
          this.restoring = true
          this.restore()
        })
      }
    })
  }

  @Builder
  private settings() {
    SettingsSheet({ nav: this.nav })
  }

  @Builder
  private campus() {
    if (this.session.school) {
      CampusBoard({
        home: this.session.school.home, week: this.session.school.week,
        lesson: this.session.school.current.next, summary: this.session.school.summary,
        settings: () => this.nav.showSettings(), pass: () => this.nav.push(Page.Pass), exams: () => this.nav.push(Page.Exams),
        reader: (target?: HoldTarget) => this.nav.push(Routes.reader.to(target)),
        browse: (link: string) => this.nav.browse(link), open: (card: Card) => this.nav.card(card)
      })
    }
  }

  @Builder
  private schedule() {
    if (this.session.school) {
      TimetablePage({
        view: this.session.school.schedule,
        edit: (target: EditCourse) => this.nav.push(Routes.editCourse.to(target)),
        exportCalendar: (plan: CalendarPlan, action: CalendarAction) => exportCalendar(this.getUIContext(), plan, action, this.session.school!.calendar)
      })
    }
  }

  @Builder
  private forum() {
    if (this.session.community) {
      ForumPage({
        account: this.session.community.forum,
        signIn: () => this.nav.signIn(),
        showSettings: !this.session.school,
        open: (target: ThreadLocation) => this.nav.fromList(Routes.thread.to(target)),
        topic: (tag: string) => this.nav.fromList(Routes.search.to(new TagFilter([tag]))),
        action: (action: ForumAction) => this.nav.forum(action)
      })
    } else {
      Column() {
        PageHeader({ titleText: $r('app.string.entry_tab_forum') })
        LoadNotice({ text: $r('app.string.entry_ask_login'),
          action: $r('app.string.entry_login'), onPress: () => this.nav.signIn() })
      }.width('100%').height('100%')
    }
  }

  @Builder
  private reviews() {
    ReviewsPage({
      courses: this.session.community?.courses,
      history: this.session.community?.history,
      showSettings: !this.session.school,
      settings: () => this.nav.showSettings(),
      open: (target: CourseTarget) => this.nav.fromList(Routes.course.to(target)),
      signIn: () => this.nav.signIn()
    })
  }

  @Builder
  private destination(name: string, param: Object) {
    if (name === Page.Community) {
      CommunityLogin({
        studentId: this.session.school?.login.studentId ?? '',
        network: this.session.network,
        signedIn: (account: CommunitySession) => {
          this.session.join(account)
          this.nav.paths.pop()
        },
        diagnose: () => this.nav.push(Page.Diagnostics)
      })
    } else if (name === Routes.fudan.name) {
      FudanLogin({
        graduate: Routes.fudan.read(param),
        network: this.session.network,
        verify: (challenge: Verification) => this.nav.verify(challenge),
        signedIn: (account: FudanSession) => {
          this.session.enroll(account)
          this.nav.paths.pop()
        }
      })
    } else if (this.session.school && name.startsWith('school/')) {
      SchoolDestination({ nav: this.nav, school: this.session.school, page: name, data: param })
    } else if (name === Routes.verify.name) {
      VerificationPage({ challenge: Routes.verify.read(param), finish: () => this.nav.paths.pop() })
    } else if (name === Page.Diagnostics) {
      DiagnosticsPage({ log: this.session.log })
    } else if (this.session.community) {
      CommunityDestination({ nav: this.nav, account: this.session.community, page: name, data: param })
    }
  }
}
