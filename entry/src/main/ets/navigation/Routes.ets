import { EditCourse, Gpa } from 'academic'
import { HoldTarget, RecordsTarget, RoomLog, Service } from 'campus'
import { ForumAction, Gallery, Selection, Subject, TagFilter, ThreadLocation } from 'forum'
import { Verification } from 'identity'
import { CourseTarget, ReviewTarget } from 'reviews'
import { Article } from '../platform/SchoolWeb'

export enum Page {
  Community = 'community',
  Diagnostics = 'diagnostics',
  Pass = 'school/pass',
  Exams = 'school/exams',
  Updates = 'updates',
  Audit = 'audit',
  Boards = 'boardsAdmin'
}

// ArkUI 按名称分派页面，参数的写入与读取使用同一个路由定义。
class Route<T> {
  readonly name: string

  constructor(name: string) {
    this.name = name
  }

  to(value: T): NavPathInfo {
    return new NavPathInfo(this.name, value)
  }

  read(param: Object | undefined): T {
    return param as T
  }
}

export class Routes {
  static readonly fudan = new Route<boolean>('fudan')
  static readonly verify = new Route<Verification>('verify')
  static readonly campus = new Route<Service>('school/campus')
  static readonly reader = new Route<HoldTarget | undefined>('school/reader')
  static readonly web = new Route<Article>('school/web')
  static readonly gpa = new Route<Gpa>('school/gpa')
  static readonly editCourse = new Route<EditCourse>('school/editCourse')
  static readonly powerRecords = new Route<RecordsTarget>('school/powerRecords')
  static readonly powerStorage = new Route<RoomLog>('school/powerStorage')
  static readonly course = new Route<CourseTarget>('course')
  static readonly review = new Route<ReviewTarget>('review')
  static readonly thread = new Route<ThreadLocation>('thread')
  static readonly selection = new Route<Selection>('selection')
  static readonly image = new Route<Gallery>('image')
  static readonly moderate = new Route<Subject>('moderate')
  static readonly search = new Route<TagFilter | undefined>(ForumAction.Search)
  static readonly post = new Route<string | undefined>(ForumAction.Post)
}

export type Destination = Page | ForumAction | NavPathInfo
