import { i18n } from '@kit.LocalizationKit'
import { LengthMetrics } from '@kit.ArkUI'
import { LoadNotice, Palette } from 'design'
import { CourseGroup } from './CourseGroup'

interface Teacher {
  name: string
  spelling: string
  initials: string
  count: number
}

@ComponentV2
export struct TeacherPicker {
  @Param @Require group: CourseGroup
  @Param selected: string = ''
  @Event choose: (name: string) => void
  @Local private query: string = ''
  @Local private teachers: Teacher[] = []

  aboutToAppear(): void {
    const counts = new Map<string, number>()
    for (const review of this.group.reviews) {
      for (const name of review.offering.teachers) {
        counts.set(name, (counts.get(name) ?? 0) + 1)
      }
    }
    const romanize = i18n.Transliterator.getInstance('Han-Latin')
    this.teachers = this.group.teachers.map((name: string): Teacher => {
      const words = romanize.transform(name).normalize('NFD').toLowerCase()
        .replace(/[\u0300-\u036f]/g, '').split(/\s+/)
      const initials = words.map((word: string) => word.charAt(0)).join('')
      return { name, spelling: words.join(''), initials, count: counts.get(name) ?? 0 }
    }).sort((a: Teacher, b: Teacher) => a.spelling.localeCompare(b.spelling))
  }

  @Computed
  get matches(): Teacher[] {
    const term = this.query.toLowerCase().normalize('NFD').replace(/[\s\u0300-\u036f]/g, '')
    return this.teachers.filter((item: Teacher) =>
      item.name.toLowerCase().replace(/\s+/g, '').includes(term) || item.spelling.startsWith(term) || item.initials.startsWith(term))
  }

  build() {
    Column({ space: 12 }) {
      if (this.teachers.length > 8) {
        Search({ value: this.query, placeholder: $r('app.string.reviews_search_name') })
          .height(42).backgroundColor(Palette.surface).fontColor(Palette.ink)
          .onChange((value: string) => this.query = value)
          .onSubmit(() => this.confirm())
      }
      Scroll() {
        if (this.matches.length === 0 && this.query) {
          LoadNotice({ text: $r('app.string.reviews_no_teacher'),
            action: $r('app.string.reviews_clear'), onPress: () => this.query = '' })
        } else if (this.matches.length <= 8) {
          Column() {
            if (!this.query) {
              this.row('', this.group.reviews.length)
            }
            ForEach(this.matches, (item: Teacher) => {
              this.row(item.name, item.count)
            }, (item: Teacher) => item.name)
          }.width('100%').borderRadius(20).backgroundColor(Palette.surface).clip(true)
        } else {
          Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(7), cross: LengthMetrics.vp(6) } }) {
            if (!this.query) {
              this.chip('')
            }
            ForEach(this.matches, (item: Teacher) => {
              this.chip(item.name)
            }, (item: Teacher) => item.name)
          }
        }
      }.layoutWeight(1).width('100%').align(Alignment.Top)
    }.padding({ left: 16, right: 16, top: 6, bottom: 20 }).height('100%')
  }

  @Builder
  private row(name: string, count: number) {
    Row({ space: 8 }) {
      Text(name || $r('app.string.reviews_all_teachers'))
        .fontSize(16).fontColor(this.selected === name ? Palette.accent : Palette.ink)
        .layoutWeight(1)
      Text($r('app.string.reviews_count', count)).fontColor(Palette.secondary).fontSize(14)
      if (this.selected === name) {
        SymbolGlyph($r('sys.symbol.checkmark')).fontColor([Palette.accent]).fontSize(17)
      }
    }.width('100%').padding(16).onClick(() => this.choose(name))
  }

  @Builder
  private chip(name: string) {
    Button(name || $r('app.string.reviews_all'), { type: ButtonType.Capsule })
      .fontSize(15).height(40).constraintSize({ minWidth: '22%', maxWidth: '100%' })
      .fontColor(this.selected === name ? Palette.onAccent : Palette.ink)
      .backgroundColor(this.selected === name ? Palette.accent : Palette.surface)
      .padding({ left: 13, right: 13 })
      .onClick(() => this.choose(name))
  }

  private confirm(): void {
    const exact = this.matches.find((item: Teacher) => item.name === this.query.trim())
    if (exact || this.matches.length === 1) {
      this.choose(exact?.name ?? this.matches[0].name)
    }
  }
}
