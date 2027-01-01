import { Page, Routes } from './Routes'
import { phrase } from 'core'
import { common } from '@kit.AbilityKit'
import { CalendarAction, CalendarPlan, CourseEditor, EditCourse, ExamsPage, Gpa, GpaPage } from 'academic'
import { ClassroomsPage, DiningPage, ElectricityPage, LedgerPage, Notice, NoticeList, PassCode, PowerRecords,
  PowerStorage, ReaderPage, RecordsTarget, RoomLog, Service, ShuttlePage, VenuePage } from 'campus'
import { exportCalendar } from '../platform/CalendarFile'
import { SchoolWeb } from '../platform/SchoolWeb'
import { chooseBackup, saveText } from '../platform/TextDocument'
import { School } from '../start/School'
import { OpenTarget } from './OpenTarget'

@ComponentV2
export struct SchoolDestination {
  @Require @Param nav: OpenTarget
  @Require @Param school: School
  @Require @Param page: string
  @Require @Param data: Object | undefined
  private readonly context = this.getUIContext().getHostContext() as common.UIAbilityContext

  build() {
    if (this.page === Routes.campus.name) {
      this.service(this.school, Routes.campus.read(this.data))
    } else if (this.page === Routes.reader.name) {
      ReaderPage({ reader: this.school.home.reader, account: this.school.login, target: Routes.reader.read(this.data) })
    } else if (this.page === Page.Pass) {
      PassCode({ student: this.school.login,
        terms: (link: string) => this.nav.article({ title: phrase($r('app.string.entry_code_title')), link }) })
    } else if (this.page === Routes.web.name) {
      SchoolWeb({ account: this.school.login, article: Routes.web.read(this.data),
        browse: (link: string) => this.nav.browse(link) })
    } else if (this.page === Page.Exams) {
      ExamsPage({ calendar: this.school.timetable, clock: this.school.current,
        openGpa: (gpa: Gpa) => this.nav.push(Routes.gpa.to(gpa)),
        exportCalendar: (plan: CalendarPlan, action: CalendarAction) => exportCalendar(this.getUIContext(), plan, action, this.school.calendar) })
    } else if (this.page === Routes.gpa.name) {
      GpaPage({ gpa: Routes.gpa.read(this.data) })
    } else if (this.page === Routes.editCourse.name) {
      CourseEditor({ target: Routes.editCourse.read(this.data), close: () => this.nav.paths.pop() })
    } else if (this.page === Routes.powerRecords.name) {
      PowerRecords({ target: Routes.powerRecords.read(this.data), close: () => this.nav.paths.pop() })
    } else if (this.page === Routes.powerStorage.name) {
      PowerStorage({ log: Routes.powerStorage.read(this.data), read: () => chooseBackup(this.context),
        write: (text: string) => saveText(this.context, phrase($r('app.string.entry_power_file')), text) })
    }
  }

  @Builder
  private service(school: School, service: Service) {
    if (service === Service.Shuttle) {
      ShuttlePage({ motion: school.home.motion, bus: school.home.bus })
    } else if (service === Service.Balance) {
      LedgerPage({ motion: school.home.motion, wallet: school.home.wallet, clock: school.current })
    } else if (service === Service.Electricity) {
      ElectricityPage({ motion: school.home.motion, account: school.home.power, clock: school.current,
        open: (target: RecordsTarget) => this.nav.push(Routes.powerRecords.to(target)),
        storage: (room: RoomLog) => this.nav.push(Routes.powerStorage.to(room)) })
    } else if (service === Service.Classrooms) {
      ClassroomsPage({ motion: school.home.motion, home: school.home.campus, clock: school.current, source: school.home.classrooms })
    } else if (service === Service.Notices) {
      NoticeList({ motion: school.home.motion, notices: school.home.notices, read: (notice: Notice) => this.nav.article({ title: notice.title, link: notice.link }) })
    } else if (service === Service.Venues) {
      VenuePage({ motion: school.home.motion, account: school.login })
    } else if (service === Service.Dining) {
      DiningPage({ motion: school.home.motion, home: school.home.campus, traffic: school.home.traffic })
    }
  }
}
