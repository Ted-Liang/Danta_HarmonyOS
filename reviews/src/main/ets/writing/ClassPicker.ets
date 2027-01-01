import { phrase } from 'core'
import { LoadNotice, Palette } from 'design'
import { Offering, offeringLabel } from '../course/CourseGroup'

@ComponentV2
export struct ClassPicker {
  @Require @Param classes: Offering[]
  @Require @Param choices: Offering[]
  @Require @Param selection: string
  @Require @Param selected: Offering | undefined
  @Event choose: (item: Offering) => void
  @Local private all: boolean = false
  @Local private query: string = ''

  @Computed
  get matches(): Offering[] {
    const items = this.all ? this.classes : this.choices
    const parts = this.query.trim().toLowerCase().split(/\s+/)
    return items.filter((item: Offering) => {
      const label = (offeringLabel(item) + ' ' + item.teachers.join(' ')).toLowerCase()
      return parts.every((term: string) => label.includes(term))
    })
  }

  build() {
    Column({ space: 12 }) {
      Search({ value: this.query, placeholder: $r('app.string.reviews_find_class') })
        .height(42).backgroundColor(Palette.surface).fontColor(Palette.ink)
        .onChange((term: string) => this.query = term)
      if (this.selection) {
        Row() {
          Text(this.all ? phrase($r('app.string.reviews_classes')) : this.selection)
            .fontSize(15).fontColor(Palette.secondary).layoutWeight(1)
          Button(this.all ? $r('app.string.reviews_restore') : $r('app.string.reviews_show'),
            { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.accent).onClick(() => this.all = !this.all)
        }.padding({ left: 8 })
      }
      List({ space: 6 }) {
        if (!this.matches.length) {
          ListItem() {
            LoadNotice({ text: $r('app.string.reviews_no_class'),
              action: $r('app.string.reviews_clear_filter'), onPress: () => {
              this.query = ''
              this.all = true
            } })
          }
        }
        ForEach(this.matches, (item: Offering) => {
          ListItem() {
            Column({ space: 7 }) {
              Row() {
                Text(offeringLabel(item)).fontSize(16).layoutWeight(1)
                  .fontColor(this.selected?.id === item.id ? Palette.accent : Palette.ink)
                if (this.selected?.id === item.id) {
                  SymbolGlyph($r('sys.symbol.checkmark')).fontSize(17).fontColor([Palette.accent])
                }
              }
              Text(item.teachers.join('、')).fontSize(14).fontColor(Palette.secondary)
            }.width('100%').padding(16).alignItems(HorizontalAlign.Start)
            .backgroundColor(Palette.surface).borderRadius(18).onClick(() => this.choose(item))
          }
        }, (item: Offering) => item.id.toString())
      }.layoutWeight(1).width('100%')
    }.width('100%').height('100%').padding({ left: 16, right: 16, bottom: 20 })
  }
}
