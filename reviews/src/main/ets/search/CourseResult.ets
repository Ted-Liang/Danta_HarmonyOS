import { phrase } from 'core'
import { Palette } from 'design'
import { CourseSummary, courseDescription } from '../course/CourseGroup'

@ComponentV2
export struct CourseResult {
  @Param @Require course: CourseSummary
  @Param @Require query: string
  @Event open: () => void

  @Computed
  get match(): string {
    const teachers = this.course.teachers
    const matching = teachers.filter((name: string) => name.includes(this.query))
    if (matching.includes(this.query)) {
      return this.query
    }
    if (matching.length > 0) {
      const names = matching.slice(0, 3).join(phrase($r('app.string.core_join')))
      return matching.length > 3 ? phrase($r('app.string.reviews_teachers_more'), names, matching.length) : names
    }
    return teachers.length ? phrase($r('app.string.reviews_teachers_count'), teachers.length) : ''
  }

  build() {
    Row({ space: 8 }) {
      Column({ space: 6 }) {
        Text(this.course.info.name).fontSize(17).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
        Text(courseDescription(this.course.info)).fontSize(14).fontColor(Palette.secondary)
        Text() {
          if (this.match) {
            Span(this.match + '   ').fontColor(this.match === this.query ? Palette.accent : Palette.secondary)
          }
          Span($r('app.string.reviews_total', this.course.reviewCount))
        }.fontSize(14).fontColor(Palette.secondary)
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(15).fontColor([Palette.secondary])
    }.padding(16).width('100%').backgroundColor(Palette.surface).onClick(() => this.open())
  }
}
