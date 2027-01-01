import { Page, Routes } from './Routes'
import { common } from '@kit.AbilityKit'
import { savePicture, sharePicture } from '../platform/MediaAccess'
import { ActivityPage, AuditPage, BoardNotices, DraftBox, ForumAction, ForumNotices, ForumSearch, Gallery, ImageViewer,
  InboxPage, ModerationPage, Picture, PostEditor, Published, Reports, ReportsPage, Selection, Subject, TextSelection,
  TagFilter, ThreadLocation, ThreadPage } from 'forum'
import { CoursePage, ReviewEditor, ReviewTarget } from 'reviews'
import { Community } from '../start/AppSession'
import { OpenTarget } from './OpenTarget'

@ComponentV2
export struct CommunityDestination {
  @Param @Require nav: OpenTarget
  @Param @Require account: Community
  @Param @Require page: string
  @Param @Require data: Object | undefined

  private readonly context = this.getUIContext().getHostContext() as common.UIAbilityContext

  build() {
    if (this.page === Routes.course.name) {
      CoursePage({ target: Routes.course.read(this.data), courses: this.account.courses,
        write: (target: ReviewTarget) => this.nav.push(Routes.review.to(target)) })
    } else if (this.page === Routes.review.name) {
      ReviewEditor({ target: Routes.review.read(this.data), courses: this.account.courses, store: this.account.store,
        finish: () => this.nav.paths.pop() })
    } else if (this.page === Routes.thread.name) {
      ThreadPage({
        target: Routes.thread.read(this.data), account: this.account.forum, close: () => this.nav.paths.pop(),
        replies: () => this.nav.push(ForumAction.Replies),
        manage: (subject: Subject) => this.nav.push(Routes.moderate.to(subject)),
        select: (source: Selection) => this.nav.push(Routes.selection.to(source)),
        open: (where: ThreadLocation) => this.nav.thread(where),
        topic: (tag: string) => this.nav.push(Routes.search.to(new TagFilter([tag]))),
        photo: (gallery: Gallery) => this.nav.push(Routes.image.to(gallery))
      })
    } else if (this.page === Routes.selection.name) {
      TextSelection({ source: Routes.selection.read(this.data) })
    } else if (this.page === Routes.image.name) {
      ImageViewer({
        gallery: Routes.image.read(this.data), photos: this.account.forum.photos,
        save: (picture: Picture) => savePicture(this.context, picture),
        share: (picture: Picture) => sharePicture(this.context, picture)
      })
    } else if (this.page === ForumAction.Notices) {
      ForumNotices({ divisions: this.account.forum.divisions, open: (where: ThreadLocation) => this.nav.thread(where) })
    } else if (this.page === ForumAction.Search) {
      ForumSearch({ account: this.account.forum, initial: Routes.search.read(this.data),
        browse: (filter: TagFilter) => this.nav.push(Routes.search.to(filter)),
        open: (where: ThreadLocation) => this.nav.thread(where) })
    } else if (this.page === ForumAction.Post) {
      PostEditor({
        account: this.account.forum, draftKey: Routes.post.read(this.data) ?? '',
        drafts: () => this.nav.drafts(),
        posts: () => this.nav.push(ForumAction.Posts),
        photo: (gallery: Gallery) => this.nav.push(Routes.image.to(gallery)),
        finish: (result: Published) => this.nav.published(result)
      })
    } else if (this.page === ForumAction.Drafts) {
      DraftBox({ account: this.account.forum,
        edit: (key: string) => this.nav.push(Routes.post.to(key)),
        open: (where: ThreadLocation) => this.nav.thread(where) })
    } else if (this.page === ForumAction.Messages || this.page === Page.Updates) {
      InboxPage({ inbox: this.account.forum.inbox, subscriptions: this.page === Page.Updates,
        open: (where: ThreadLocation) => this.nav.thread(where) })
    } else if (this.page === ForumAction.Reports || this.page === Routes.moderate.name ||
      this.page === Page.Audit || this.page === Page.Boards) {
      if (this.account.forum.reports) {
        this.management(this.account.forum.reports)
      }
    } else if (this.page === ForumAction.Favorites || this.page === ForumAction.Subscriptions ||
      this.page === ForumAction.History || this.page === ForumAction.Posts || this.page === ForumAction.Replies) {
      ActivityPage({
        account: this.account.forum, source: this.page as ForumAction,
        open: (where: ThreadLocation) => this.nav.thread(where),
        topic: (tag: string) => this.nav.push(Routes.search.to(new TagFilter([tag]))),
        updates: () => this.nav.push(Page.Updates)
      })
    }
  }

  @Builder
  private management(reports: Reports) {
    if (this.page === ForumAction.Reports) {
      ReportsPage({
        reports, detail: (subject: Subject) => this.nav.push(Routes.moderate.to(subject)),
        audit: () => this.nav.push(Page.Audit), boards: () => this.nav.push(Page.Boards)
      })
    } else if (this.page === Routes.moderate.name) {
      ModerationPage({
        reports, subject: Routes.moderate.read(this.data), account: this.account.forum,
        open: (where: ThreadLocation) => this.nav.thread(where), close: () => this.nav.paths.pop()
      })
    } else if (this.page === Page.Audit) {
      AuditPage({ client: this.account.forum.client, open: (where: ThreadLocation) => this.nav.thread(where) })
    } else if (this.page === Page.Boards) {
      BoardNotices({ boards: this.account.forum.divisions })
    }
  }
}
