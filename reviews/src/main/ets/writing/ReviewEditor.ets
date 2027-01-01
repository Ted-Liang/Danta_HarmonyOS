import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, AccountStore, Delivery, failureText } from 'core'
import { choice, menuOptions, menuStyle, Palette, sheet, pageTitle, TitleActions } from 'design'
import { courseDescription, Offering, offeringLabel, ratings } from '../course/CourseGroup'
import { CourseReviews } from '../course/CourseReviews'
import { ClassPicker } from './ClassPicker'
import { ReviewDraft, ReviewTarget } from './ReviewDraft'

@ComponentV2
export struct ReviewEditor {
  @Param @Require target: ReviewTarget
  @Param @Require courses: CourseReviews
  @Param @Require store: AccountStore
  @Event finish: () => void
  private readonly draft = new ReviewDraft(this.store, this.target)
  private readonly scroller = new Scroller()
  @Local private picking: boolean = false
  @Local private preview: boolean = false
  @Local private checking: boolean = false

  build() {
    HdsNavDestination() {
      Scroll(this.scroller) {
        Column({ space: 14 }) {
          Text(this.target.group.info.name).fontColor(Palette.ink).fontWeight(FontWeight.Bold).fontSize(22)
          Text(courseDescription(this.target.group.info)).fontColor(Palette.secondary).fontSize(14)
          this.classChoice()
          Row() {
            Text($r('app.string.reviews_body')).fontColor(Palette.secondary).fontSize(14).layoutWeight(1)
            Button(this.preview ? $r('app.string.reviews_resume') : $r('app.string.reviews_preview'),
              { buttonStyle: ButtonStyleMode.TEXTUAL })
              .fontColor(Palette.accent).enabled(Boolean(this.draft.title || this.draft.content))
              .onClick(() => this.preview = !this.preview)
          }
          this.editor()
          Text($r('app.string.reviews_details')).fontColor(Palette.secondary).fontSize(14)
          Column() {
            ForEach(ratings, (labels: Resource[], index: number) => {
              RatingChoice({
                labels, value: this.draft.scores[index],
                choose: (value: number) => {
                  const scores = this.draft.scores.slice()
                  scores[index] = value
                  this.draft.scores = scores
                }
              })
              if (index < ratings.length - 1) {
                Divider().margin({ left: 16, right: 16 }).color(Palette.separator)
              }
            })
          }.width('100%').backgroundColor(Palette.surface).borderRadius(20)
          if (this.draft.file.problem) {
            Text(this.draft.file.problem).fontColor(Palette.negative).fontSize(15)
          }
        }.width('100%').constraintSize({ maxWidth: 720 }).padding({ left: 16, right: 16, top: 16, bottom: 30 }).alignItems(HorizontalAlign.Start)
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%').align(Alignment.Top).enabled(this.draft.state === Delivery.Editing)
    }
    .titleBar(pageTitle({
      title: { mainTitle: this.target.review ?
        $r('app.string.reviews_change') : $r('app.string.reviews_write') }, stackBuilder: () => { this.sendButton() }
    }))
    .bindToScrollable([this.scroller])
    .backgroundColor(Palette.background)
    .onWillHide(() => this.draft.file.flush())
    .onBackPressed(() => {
      if (this.preview) {
        this.preview = false
        return true
      }
      return this.checking || this.draft.state === Delivery.Sending
    })
  }

  @Builder
  private sendButton() {
    TitleActions() {
      if (this.draft.state === Delivery.Unconfirmed) {
        Button($r('app.string.reviews_status'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor(Palette.accent).enabled(!this.checking).onClick(() => this.check())
      } else {
        Button(this.draft.state === Delivery.Sending ?
          $r('app.string.reviews_sending') : this.target.review ? $r('app.string.reviews_save') : $r('app.string.reviews_publish'))
          .height(36).backgroundColor(Palette.accent).fontColor(Palette.onAccent)
          .enabled(this.draft.ready).onClick(() => this.send())
      }
    }
  }

  @Builder
  private classChoice() {
    Row({ space: 8 }) {
      Column({ space: 6 }) {
        Text(this.draft.course ? offeringLabel(this.draft.course) : $r('app.string.reviews_pick_class'))
          .fontSize(16).fontColor(Palette.ink)
        if (this.draft.course) {
          Text(this.draft.course.teachers.join('、')).fontSize(14).fontColor(Palette.secondary)
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      if (!this.target.review) {
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([Palette.secondary])
      }
    }
    .width('100%').padding(16).backgroundColor(Palette.surface).borderRadius(20)
    .enabled(!this.target.review).onClick(() => this.picking = true)
    .bindSheet(this.picking!!, this.classSheet, sheet($r('app.string.reviews_class')))
  }

  @Builder
  private classSheet() {
    ClassPicker({
      classes: this.target.group.classes,
      choices: this.target.choices,
      selection: this.target.selection,
      selected: this.draft.course,
      choose: (item: Offering) => {
        this.draft.course = item
        this.picking = false
      }
    })
  }

  @Builder
  private editor() {
    Column({ space: 10 }) {
      if (this.preview) {
        Text(this.draft.title).fontWeight(FontWeight.Bold).fontSize(18).fontColor(Palette.ink)
        Text(this.draft.content).fontSize(16).lineHeight(25).fontColor(Palette.ink)
      } else {
        TextInput({ text: this.draft.title, placeholder: $r('app.string.reviews_title_hint') })
          .fontSize(18).fontWeight(FontWeight.Medium).backgroundColor(Color.Transparent)
          .padding(0).onChange((text: string) => this.draft.title = text)
        Divider().color(Palette.separator)
        TextArea({ text: this.draft.content, placeholder: $r('app.string.reviews_content_hint') })
          .fontSize(16).lineHeight(25).constraintSize({ minHeight: 135 }).backgroundColor(Color.Transparent)
          .padding(0).onChange((text: string) => this.draft.content = text)
      }
    }.alignItems(HorizontalAlign.Start).padding(16).width('100%').backgroundColor(Palette.surface).borderRadius(20)
  }

  private async send(): Promise<void> {
    const course = this.draft.course
    if (!course) {
      return
    }
    try {
      await this.draft.submit(this.courses, course)
    } catch (error) {
      const message = this.draft.state === Delivery.Unconfirmed ?
        phrase($r('app.string.reviews_verify')) : failureText(error as Error)
      this.getUIContext().getPromptAction().showToast({ message })
      return
    }
    this.done()
  }

  private async check(): Promise<void> {
    this.checking = true
    try {
      if (await this.draft.findPublished(this.courses)) {
        this.done()
      } else {
        this.getUIContext().showAlertDialog({
          title: $r('app.string.reviews_not_found'),
          message: $r('app.string.reviews_keep_text'),
          primaryButton: { value: $r('app.string.reviews_keep'), action: () => this.finish() },
          secondaryButton: { value: $r('app.string.reviews_continue_edit'), action: () => this.draft.resume() }
        })
      }
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    } finally {
      this.checking = false
    }
  }

  private done(): void {
    if (this.draft.file.problem) {
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.reviews_sent', this.draft.file.problem) })
    }
    this.finish()
  }
}

@ComponentV2
struct RatingChoice {
  @Param @Require labels: Resource[]
  @Param @Require value: number
  @Event choose: (value: number) => void

  build() {
    Row({ space: 8 }) {
      Text(this.labels[0]).fontColor(Palette.ink).fontSize(16).layoutWeight(1)
      Text(this.value ? this.labels[this.value] : $r('app.string.reviews_choose'))
        .fontColor(this.value ? Palette.accent : Palette.secondary).fontSize(15)
      SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(14).fontColor([Palette.secondary])
    }
    .width('100%').padding(16)
    .bindMenu(this.choices, menuOptions)
  }

  @Builder
  private choices() {
    Menu() {
      ForEach(this.labels.slice(1), (label: Resource, i: number) => {
        choice(label, this.value === i + 1, () => this.choose(i + 1))
      })
    }.attributeModifier(menuStyle)
  }
}
