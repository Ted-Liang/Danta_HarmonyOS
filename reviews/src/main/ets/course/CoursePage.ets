import { HdsNavDestination } from '@kit.UIDesignKit'
import { FrameCallback } from '@kit.ArkUI'
import { pasteboard } from '@kit.BasicServicesKit'
import { phrase, failureText } from 'core'
import {
  choice, IconButton, LoadNotice, menuIcon, menuOptions, menuStyle,
  Palette, sheet, pageTitle, TitleActions
} from 'design'
import { CourseTarget } from '../search/ReviewsPage'
import { ReviewTarget } from '../writing/ReviewDraft'
import { courseDescription, CourseGroup, Offering, ratings, Review } from './CourseGroup'
import { CourseReviews } from './CourseReviews'
import { ReviewRow } from './ReviewRow'
import { TeacherPicker } from './TeacherPicker'

@ComponentV2
export struct CoursePage {
  @Require @Param target: CourseTarget
  @Require @Param courses: CourseReviews
  @Event write: (target: ReviewTarget) => void
  @Local private group?: CourseGroup
  @Local private teacher: string = ''
  @Local private term: string = ''
  @Local private solo: boolean = false
  @Local private picking: boolean = false
  @Local private error: string = ''
  private readonly list = new ListScroller()

  aboutToAppear(): void {
    this.load()
  }

  @Computed
  get choices(): Offering[] {
    return this.group?.offerings(this.teacher, this.term, this.solo) ?? []
  }

  @Computed
  get reviews(): Review[] {
    return this.group?.matching(this.choices) ?? []
  }

  build() {
    HdsNavDestination() {
      if (this.group) {
        this.content(this.group)
      } else {
        LoadNotice({
          text: this.error, loading: !this.error, action: $r('app.string.reviews_reload'), onPress: () => this.load()
        })
      }
    }
    .titleBar(pageTitle({
      title: { mainTitle: $r('app.string.reviews_title') }, stackBuilder: () => { this.actions() }
    }))
    .bindToScrollable([this.list])
    .backgroundColor(Palette.background)
  }

  @Builder
  private actions() {
    if (this.group) {
      TitleActions() {
        IconButton({
          icon: $r('sys.symbol.pencil_line'), label: $r('app.string.reviews_write'), highlight: true, onPress: () => this.edit()
        })
        IconButton({ icon: $r('sys.symbol.dot_grid_2x2'),
          label: $r('app.string.reviews_actions') }).bindMenu(this.more, menuOptions)
      }
    }
  }

  @Builder
  private more() {
    Menu() {
      MenuItem({ content: $r('app.string.reviews_jump'), symbolStartIcon: menuIcon($r('sys.symbol.arrow_down_to_line')) })
        .onClick(() => this.list.scrollEdge(Edge.Bottom))
      MenuItem({ content: $r('app.string.reviews_copy'), symbolStartIcon: menuIcon($r('sys.symbol.doc_text_on_doc_text')) })
        .onClick(() => this.copyCode())
    }.attributeModifier(menuStyle)
  }

  @Builder
  private content(group: CourseGroup) {
    List({ space: 12, scroller: this.list }) {
      ListItem() {
        Column({ space: 12 }) {
          Text(group.info.name).fontSize(23).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
          Text(courseDescription(group.info)).fontColor(Palette.secondary).fontSize(14)
          Text() {
            Span($r('app.string.reviews_average')).fontColor(Palette.secondary)
            Span('    ')
            Span(group.average ? ratings[0][group.average] : $r('app.string.reviews_empty'))
              .fontWeight(FontWeight.Medium).fontColor(Palette.ink)
          }.fontSize(15)
        }.alignItems(HorizontalAlign.Start).width('100%').padding({ left: 8, right: 8, top: 10, bottom: 6 })
      }
      ListItem() {
        Row({ space: 8 }) {
          CourseFilter({ label: $r('app.string.reviews_teachers'), value: this.teacher, icon: $r('sys.symbol.magnifyingglass') })
            .layoutWeight(1)
            .onClick(() => this.picking = true)
            .bindSheet(this.picking!!, this.teacherSheet, sheet($r('app.string.reviews_teachers'), undefined,
              group.teachers.length > 8 ? SheetSize.LARGE : 120 + 56 * (group.teachers.length + 1)))
          CourseFilter({ label: $r('app.string.reviews_term'), value: this.term, icon: $r('sys.symbol.chevron_down') })
            .layoutWeight(1).bindMenu(this.termMenu, menuOptions)
        }
      }
      ListItem() {
        Row({ space: 8 }) {
          Text($r('app.string.reviews_count', this.reviews.length)).fontSize(14).fontColor(Palette.secondary).layoutWeight(1)
          if (this.teacher && group.hasJointClasses(this.teacher)) {
            Row({ space: 4 }) {
              Checkbox().width(17).height(17).margin(0).select(this.solo).selectedColor(Palette.accent)
                .onChange((value: boolean) => this.solo = value)
              Text($r('app.string.reviews_solo_only')).fontSize(14).fontColor(Palette.ink).onClick(() => this.solo = !this.solo)
            }.constraintSize({ minHeight: 40 })
          }
          if (this.teacher || this.term) {
            Button($r('app.string.reviews_reset'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .fontSize(14).fontColor(Palette.accent)
              .padding(4).onClick(() => this.reset())
          }
        }.width('100%').padding({ left: 6, right: 6 }).constraintSize({ minHeight: 32 })
      }
      if (this.reviews.length === 0) {
        ListItem() {
          LoadNotice({
            text: this.solo ? $r('app.string.reviews_no_solo') : $r('app.string.reviews_empty'),
            action: this.solo ? $r('app.string.reviews_show_all') : $r('app.string.reviews_write'),
            onPress: () => {
              if (this.solo) {
                this.solo = false
              } else {
                this.edit()
              }
            }
          })
        }
      }
      ForEach(this.reviews, (review: Review) => {
        ListItem() {
          ReviewRow({
            review, teacher: this.teacher, courses: this.courses,
            edit: () => this.edit(review), remove: () => this.confirmRemove(review.id)
          })
        }
      }, (row: Review) => row.id.toString())
    }
    .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true)
    .width('100%').height('100%').constraintSize({ maxWidth: 720 })
    .padding({ left: 16, right: 16 }).contentEndOffset(24)
  }

  @Builder
  private teacherSheet() {
    if (this.group) {
      TeacherPicker({ group: this.group, selected: this.teacher, choose: (name: string) => {
        this.teacher = name
        this.solo = false
        this.picking = false
      } })
    }
  }

  @Builder
  private termMenu() {
    Menu() {
      ForEach(['', ...(this.group?.terms ?? [])], (term: string) => {
        choice(term || $r('app.string.reviews_all'), this.term === term, () => this.term = term)
      })
    }.attributeModifier(menuStyle)
  }

  private reset(): void {
    this.teacher = ''
    this.term = ''
    this.solo = false
  }

  private async load(): Promise<void> {
    this.error = ''
    try {
      const group = await this.courses.load(this.target.id)
      const query = this.target.query
      this.teacher = query && group.teachers.includes(query) ? query : ''
      this.group = group
      this.updateSummary(group)
      if (this.target.reviewId !== undefined) {
        this.locate(group.reviews, this.target.reviewId)
      }
    } catch (error) {
      this.error = failureText(error as Error)
    }
  }

  private updateSummary(group: CourseGroup): void {
    if (this.target.summary) {
      this.target.summary.reviewCount = group.reviews.length
    }
  }

  private locate(reviews: Review[], id: number): void {
    const index = reviews.findIndex((review: Review) => review.id === id)
    if (index >= 0) {
      // 课程简介、筛选和评价计数各占一项。
      this.getUIContext().postFrameCallback(new LocateReview(this.list, index + 3))
    }
  }

  private edit(review?: Review): void {
    const group = this.group
    if (!group?.classes.length) {
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.reviews_no_sections') })
      return
    }
    const selected = [this.teacher, this.term, this.solo ?
      phrase($r('app.string.reviews_solo')) : ''].filter((s: string) => s.length > 0)
    this.write({
      group, choices: this.choices, selection: selected.join('  '), review,
      saved: (accepted: Review) => {
        group.replace(accepted)
        this.updateSummary(group)
        if (this.choices.some((course: Offering) => course.id === accepted.offering.id)) {
          this.locate(group.matching(this.choices), accepted.id)
        } else {
          this.reset()
          this.locate(group.reviews, accepted.id)
        }
      }
    })
  }

  private confirmRemove(id: number): void {
    this.getUIContext().showAlertDialog({
      message: $r('app.string.reviews_confirm'),
      primaryButton: { value: $r('app.string.reviews_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.reviews_delete'), fontColor: Palette.negative, action: () => this.remove(id) }
    })
  }

  private async remove(id: number): Promise<void> {
    try {
      await this.courses.remove(id)
      if (this.group) {
        this.group.remove(id)
        this.updateSummary(this.group)
      }
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    }
  }

  private async copyCode(): Promise<void> {
    if (this.group) {
      const board = pasteboard.getSystemPasteboard()
      await board.setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.group.info.code))
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.reviews_copied') })
    }
  }
}

class LocateReview extends FrameCallback {
  private readonly list: ListScroller
  private readonly index: number

  constructor(list: ListScroller, index: number) {
    super()
    this.list = list
    this.index = index
  }

  onFrame(): void {
    this.list.scrollToIndex(this.index, false, ScrollAlign.START)
  }
}

@ComponentV2
struct CourseFilter {
  @Param @Require label: ResourceStr
  @Param @Require value: string
  @Param @Require icon: Resource

  build() {
    Column({ space: 6 }) {
      Text(this.label).fontSize(14).fontColor(Palette.secondary)
      Row({ space: 4 }) {
        Text(this.value || $r('app.string.reviews_all')).fontSize(16).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        SymbolGlyph(this.icon).fontSize(16).fontColor([Palette.accent])
      }
    }.alignItems(HorizontalAlign.Start).padding(15).backgroundColor(Palette.surface).borderRadius(20)
  }
}
