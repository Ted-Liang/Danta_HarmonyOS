import { IconButton, menuIcon, menuOptions, menuStyle, Palette } from 'design'
import { CourseReviews } from './CourseReviews'
import { offeringLabel, ratings, Review } from './CourseGroup'
import { failureText } from 'core'

@ComponentV2
export struct ReviewRow {
  @Require @Param review: Review
  @Require @Param courses: CourseReviews
  @Param teacher: string = ''
  @Event edit: () => void
  @Event remove: () => void

  build() {
    Column({ space: 10 }) {
      Row() {
        Text(this.review.author).fontSize(14).fontColor(Palette.secondary).layoutWeight(1)
        if (this.review.mine) {
          IconButton({ icon: $r('sys.symbol.dot_grid_2x2'), plain: true, label: $r('app.string.reviews_review_actions') })
            .bindMenu(this.actions, menuOptions)
        }
      }
      Text(this.review.text.title).fontSize(18).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
      Text() {
        ForEach(this.review.offering.teachers, (name: string, i: number) => {
          if (i > 0) {
            Span('、')
          }
          Span(name).fontColor(name === this.teacher ? Palette.accent : Palette.secondary)
        })
        Span('  ' + offeringLabel(this.review.offering))
      }.fontSize(14).fontColor(Palette.secondary).lineHeight(21)
      Text(this.review.text.content).fontSize(16).lineHeight(25).fontColor(Palette.ink).copyOption(CopyOptions.LocalDevice)
      if (this.review.text.scores.length) {
        Row({ space: 4 }) {
          ForEach(this.review.text.scores, (value: number, index: number) => {
            Column({ space: 5 }) {
              Text(ratings[index][0]).fontSize(12).minFontSize(10).maxLines(1).fontColor(Palette.secondary)
              Text(ratings[index][value]).fontSize(13).minFontSize(10).maxLines(1).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
            }.layoutWeight(1)
          })
        }.width('100%').padding({ top: 12, bottom: 12 }).backgroundColor(Palette.background).borderRadius(14)
      }
      Row({ space: 12 }) {
        this.voteButton(true, this.review)
        this.voteButton(false, this.review)
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, top: 16, bottom: 8 })
    .backgroundColor(Palette.surface).borderRadius(22)
  }

  @Builder
  private actions() {
    Menu() {
      MenuItem({ content: $r('app.string.reviews_edit'), symbolStartIcon: menuIcon($r('sys.symbol.pencil_line')) })
        .onClick(() => this.edit())
      MenuItem({ content: $r('app.string.reviews_delete'),
        symbolStartIcon: menuIcon($r('sys.symbol.trash'), Palette.negative) })
        .contentFontColor(Palette.negative)
        .onClick(() => this.remove())
    }.attributeModifier(menuStyle)
  }

  @Builder
  private voteButton(up: boolean, review: Review) {
    Button({ buttonStyle: ButtonStyleMode.TEXTUAL }) {
      Row({ space: 5 }) {
        SymbolGlyph(up ? $r('sys.symbol.hand_thumbsup') : $r('sys.symbol.hand_thumbsdown'))
          .fontSize(17).fontColor([this.voteColor(up, review.vote)])
        Text(up ? $r('app.string.reviews_helpful', review.helpful) : $r('app.string.reviews_unhelpful'))
          .fontSize(14).fontColor(this.voteColor(up, review.vote))
      }
    }.height(40).padding({ left: 4, right: 4 }).enabled(!this.review.voting).onClick(() => this.vote(up))
  }

  private voteColor(up: boolean, vote: number): Resource {
    return vote === (up ? 1 : -1) ? Palette.accent : Palette.secondary
  }

  private async vote(up: boolean): Promise<void> {
    try {
      await this.courses.vote(this.review, up)
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    }
  }
}
