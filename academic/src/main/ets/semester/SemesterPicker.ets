import { Query } from 'core'
import { choice, LoadNotice, menuOptions, menuStyle, Palette, SettingsGroup, SettingsRow, sheet } from 'design'
import { Term, termLabel } from './Semester'

@ComponentV2
export struct SemesterPicker {
  @Require @Param terms: Term[]
  @Require @Param selected: Term
  @Param catalog: Query<Term[]> | undefined = undefined
  @Event choose: (term: Term) => void
  @Local private open: boolean = false

  build() {
    Row({ space: 4 }) {
      Text(termLabel(this.selected)).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
      SymbolGlyph($r('sys.symbol.chevron_down')).fontColor([Palette.secondary]).fontSize(14)
    }.height(44).bindMenu(this.menu, menuOptions).accessibilityText($r('app.string.academic_term_picker', termLabel(this.selected)))
    .bindSheet(this.open!!, this.allTerms, sheet($r('app.string.academic_select_term')))
  }

  @Builder
  private menu() {
    Menu() {
      ForEach(this.terms, (term: Term) => {
        choice(termLabel(term), this.selected.id === term.id, () => this.choose(term))
      }, (term: Term) => term.id)
      if (this.catalog) {
        MenuItemGroup() {
          MenuItem({ content: $r('app.string.academic_more_terms') }).onClick(() => {
            this.open = true
            this.catalog?.refresh()
          })
        }
      }
    }.attributeModifier(menuStyle)
  }

  @Builder
  private allTerms() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.catalog?.problem) {
          LoadNotice({ text: this.catalog.problem,
            action: this.catalog.needsVerification ? $r('app.string.academic_verify') : $r('app.string.academic_retry'),
            onPress: () => this.catalog?.retry() })
        } else if (!this.catalog?.value) {
          LoadNotice({ loading: true })
        }
        if (this.catalog?.value) {
          SettingsGroup() {
            ForEach(this.catalog.value, (term: Term) => {
              SettingsRow({ label: termLabel(term, true), chosen: term.id === this.selected.id,
                onPress: () => {
                  this.open = false
                  this.choose(term)
                } })
            }, (term: Term) => term.id)
          }
        }
      }.padding({ left: 16, right: 16, bottom: 24 }).width('100%')
    }.width('100%').height('100%').align(Alignment.Top)
  }
}
