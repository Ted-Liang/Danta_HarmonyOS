import { Book, Catalog, Copy, edition, holdings, searchBooks, titleOf } from './Catalog'
import { canRequest, HoldTarget } from './Reader'
import { CampusClient, Query } from 'core'
import { LoadNotice, Palette, SettingsGroup, SettingsRow } from 'design'
import { Campus, campusLabel, campuses } from '../board/CampusChoice'
import { Branch } from './LibraryOccupancy'

interface Selection {
  book: Book
  copies: Catalog<Copy>
}

@ComponentV2
export struct LibrarySheet {
  @Require @Param current: Campus
  @Require @Param occupancy: Query<Branch[]>

  @Require @Param client: CampusClient
  @Event account: (target?: HoldTarget) => void
  @Local private books?: Catalog<Book>
  @Local private selected?: Selection
  private readonly scroll = new Scroller()

  @Computed
  get order(): Campus[] {
    return [this.current].concat(campuses.filter((item: Campus) => item !== this.current))
  }

  build() {
    Scroll(this.scroll) {
      Column({ space: 14 }) {
        Search({ placeholder: $r('app.string.campus_catalog_search') })
          .height(40).backgroundColor(Palette.surface).fontColor(Palette.ink)
          .searchButton($r('app.string.campus_search'), { fontColor: Palette.accent })
          .onSubmit((input: string) => this.search(input.trim()))
          .onChange(() => {
            this.books = undefined
            this.selected = undefined
          })
        if (this.books) {
          this.results(this.books)
        } else {
          SettingsGroup() {
            SettingsRow({ label: $r('app.string.campus_library_account'), valueText: $r('app.string.campus_my_loans'),
              onPress: () => this.account() })
          }
          this.visitors()
        }
      }.padding({ left: 16, right: 16, top: 8, bottom: 24 }).width('100%')
    }.width('100%').height('100%').align(Alignment.Top)
  }

  private search(input: string): void {
    this.getUIContext().getFocusController().clearFocus()
    this.selected = undefined
    this.books = input ? searchBooks(this.client, input) : undefined
    this.books?.page.refresh()
    this.scroll.scrollEdge(Edge.Top)
  }

  private select(book: Book): void {
    if (this.selected?.book === book) {
      this.selected = undefined
    } else {
      const copies = holdings(this.client, book)
      this.selected = { book, copies }
      copies.page.refresh()
    }
  }

  @Builder
  private results(books: Catalog<Book>) {
    if (books.page.value?.length) {
      ForEach(books.page.value, (book: Book) => {
        SettingsGroup() {
          SettingsRow({ label: titleOf(book), description: edition(book), arrow: this.selected?.book !== book,
            onPress: () => this.select(book) })
          if (this.selected?.book === book) {
            this.stock(book, this.selected.copies)
          }
        }
      }, (book: Book) => book.docId)
    }
    if (books.page.problem || books.page.loading || !books.page.value?.length) {
      LoadNotice({ loading: books.page.loading, text: books.page.problem || $r('app.string.campus_catalog_empty'),
        action: books.page.problem ? $r('app.string.campus_retry') : '', onPress: () => books.page.refresh() })
    } else if (books.more) {
      Button($r('app.string.campus_catalog_more'), { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor(Palette.accent).onClick(() => books.page.refresh())
    }
  }

  @Builder
  private stock(book: Book, copies: Catalog<Copy>) {
    ForEach(copies.page.value ?? [], (copy: Copy) => {
      SettingsRow({ label: copy.temporaryLocationName || copy.temporaryLibraryName,
        description: [copy.callNo, copy.volumeInfo].filter(Boolean).join('  '), valueText: copy.itemStatusName,
        arrow: canRequest(copy), onPress: () => this.account({ title: titleOf(book), copy }) })
        .enabled(canRequest(copy))
    }, (copy: Copy) => copy.id)
    if (copies.page.loading || copies.page.problem || copies.more || !copies.page.value?.length) {
      ListItem() {
        LoadNotice({ loading: copies.page.loading, text: copies.page.problem || (copies.more ? '' : $r('app.string.campus_catalog_empty')),
          action: copies.page.problem ? $r('app.string.campus_retry') : copies.more ? $r('app.string.campus_catalog_more') : '',
          onPress: () => copies.page.refresh() })
      }
    }
  }

  @Builder
  private visitors() {
    if (this.occupancy.value) {
      ForEach(this.order, (campus: Campus) => {
        SettingsGroup({ label: this.current === campus ?
          $r('app.string.campus_current', campusLabel(campus)) : campusLabel(campus) }) {
          ForEach(this.occupancy.value?.filter((branch: Branch) => branch.campus === campus),
            (branch: Branch) => {
              SettingsRow({ label: branch.name, valueText: branch.count === undefined ?
                $r('app.string.campus_empty') : $r('app.string.campus_number', branch.count), arrow: false })
            })
        }
      })
    }
    if (this.occupancy.problem || this.occupancy.loading) {
      LoadNotice({ loading: this.occupancy.loading, text: this.occupancy.problem, action: $r('app.string.campus_retry'),
        onPress: () => this.occupancy.refresh() })
    }
  }
}
