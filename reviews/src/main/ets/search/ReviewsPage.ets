import { SearchHistory } from 'core'
import { IconButton, LoadNotice, PageHeader, Palette, RecentSearches, TabPage, tabContentEnd, refreshStyle } from 'design'
import { CourseReviews } from '../course/CourseReviews'
import { CourseSummary, Spotlight } from '../course/CourseGroup'
import { CourseResult } from './CourseResult'
import { CourseSearch } from './CourseSearch'

export interface CourseTarget {
  id: number
  query?: string
  summary?: CourseSummary
  reviewId?: number
}

@ComponentV2
export struct ReviewsPage {
  @Param @Require courses: CourseReviews | undefined
  @Param @Require history: SearchHistory | undefined
  @Param showSettings: boolean = false
  @Event settings: () => void
  @Event open: (target: CourseTarget) => void
  @Event signIn: () => void
  @Local private text: string = ''
  @Local private editing: boolean = false
  @Local private result?: CourseSearch
  @Local private refreshing: boolean = false
  private readonly list = new ListScroller()

  aboutToAppear(): void {
    if (!this.courses?.random.value) {
      this.courses?.random.refresh()
    }
  }

  @Monitor('courses')
  identityChanged(): void {
    if (!this.courses) {
      this.clearSearch()
    } else if (this.text.trim()) {
      this.search(this.text)
    } else {
      this.courses.random.refresh()
    }
  }

  @Computed
  get random(): Spotlight | undefined {
    return this.courses?.random.value
  }

  @Builder
  private header() {
    PageHeader({ titleText: $r('app.string.reviews_tab') }) {
      if (this.showSettings) {
        IconButton({ icon: $r('sys.symbol.gearshape'), label: $r('app.string.reviews_settings'), onPress: this.settings })
      }
    }
  }

  @Builder
  private searchBar() {
    Row({ space: 8 }) {
      Search({ value: this.text, placeholder: $r('app.string.reviews_query') })
        .layoutWeight(1).height(42).backgroundColor(Palette.surface)
        .fontColor(Palette.ink).textFont({ size: 16 }).placeholderFont({ size: 15 })
        .onFocus(() => this.editing = true)
        .onChange((value: string) => {
          if (this.text !== value) {
            this.text = value
            this.result = undefined
          }
        })
        .onSubmit((value: string) => this.search(value))
      if (this.editing) {
        Button($r('app.string.reviews_cancel'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .padding({ left: 4, right: 4 }).fontColor(Palette.accent)
          .onClick(() => this.clearSearch())
      }
    }.padding({ left: 16, right: 16, top: 6, bottom: 10 })
  }

  build() {
    TabPage({
      scrollers: [this.list],
      header: () => { this.header() },
      accessory: () => { this.searchBar() },
      accessoryHeight: 58,
      content: () => { this.refreshable() }
    })
  }

  @Builder
  private refreshable() {
    Refresh({ refreshing: this.refreshing }) {
      this.listContent()
    }.attributeModifier(refreshStyle).pullToRefresh(!!this.courses && !this.editing)
    .onRefreshing(() => this.refresh()).width('100%').height('100%')
  }

  @Builder
  private listContent() {
    List({ scroller: this.list }) {
      if (this.result) {
        this.results(this.result)
      } else if (this.text.trim()) {
        ListItem() {
          Row({ space: 10 }) {
            SymbolGlyph($r('sys.symbol.magnifyingglass')).fontSize(18).fontColor([Palette.secondary])
            Text(this.text).fontColor(Palette.ink).layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text($r('app.string.reviews_search')).fontColor(Palette.accent)
          }.width('100%').padding(16).borderRadius(20).backgroundColor(Palette.surface)
          .onClick(() => this.search(this.text))
        }
      } else {
        if (!this.editing || (this.history?.terms.length ?? 0) === 0) {
          ListItem() {
            this.spotlight()
          }
        }
        if ((this.history?.terms.length ?? 0) > 0) {
          ListItem() {
            RecentSearches({
              terms: this.history?.terms ?? [],
              search: (word: string) => this.search(word),
              remove: (word: string) => this.history?.forget(word),
              clear: () => this.history?.clear()
            }).margin({ top: 10 })
          }
        }
      }
    }
    .clipContent(ContentClipMode.SAFE_AREA).cachedCount(4, true)
    .width('100%').height('100%').constraintSize({ maxWidth: 720 }).padding({ left: 16, right: 16 })
    .contentEndOffset(tabContentEnd)
    .onReachEnd(() => {
      this.result?.next()
    })
  }

  @Builder
  private results(result: CourseSearch) {
    ForEach(result.items, (course: CourseSummary, index: number) => {
      ListItem() {
        CourseResult({
          course, query: result.keyword,
          open: () => this.open({ id: course.info.id, query: result.keyword, summary: course })
        })
      }
      .borderRadius({
        topLeft: index === 0 ? 20 : 0, topRight: index === 0 ? 20 : 0,
        bottomLeft: index === result.items.length - 1 ? 20 : 0, bottomRight: index === result.items.length - 1 ? 20 : 0
      })
      .clip(true)
      .margin({ bottom: 1 })
    }, (course: CourseSummary) => course.info.id.toString())
    if (result.page.loading || result.page.problem) {
      ListItem() {
        LoadNotice({
          text: result.page.problem,
          action: result.page.needsVerification ? $r('app.string.core_verify_action') :
            result.page.needsLogin ? $r('app.string.reviews_sign_in') : $r('app.string.reviews_search_again'),
          loading: result.page.loading,
          onPress: () => {
            if (result.page.needsLogin) {
              this.signIn()
            } else {
              result.page.retry()
            }
          }
        })
      }
    } else if (result.items.length === 0 && result.end) {
      ListItem() {
        LoadNotice({ text: $r('app.string.reviews_no_courses'),
          action: $r('app.string.reviews_clear'), onPress: () => this.clearSearch() })
      }
    }
  }

  @Builder
  private spotlight() {
    if (!this.courses) {
      LoadNotice({ text: $r('app.string.reviews_sign_in_to_read'),
        action: $r('app.string.reviews_sign_in'), onPress: this.signIn })
    } else {
      Column({ space: 8 }) {
        Row() {
          Text($r('app.string.reviews_random')).fontSize(17)
            .fontWeight(FontWeight.Medium).fontColor(Palette.ink).layoutWeight(1)
          Button({ buttonStyle: ButtonStyleMode.TEXTUAL }) {
            Row({ space: 5 }) {
              SymbolGlyph($r('sys.symbol.arrow_clockwise')).fontSize(16).fontColor([Palette.accent])
              Text($r('app.string.reviews_another')).fontSize(15).fontColor(Palette.accent)
            }
          }.enabled(!this.courses.random.loading).onClick(() => this.nextReview())
        }.padding({ left: 6 })
        if (this.random) {
          SpotlightCard({ item: this.random, open: this.open })
        } else {
          LoadNotice({ text: this.courses.random.problem, loading: this.courses.random.loading,
            action: this.courses.random.needsVerification ? $r('app.string.core_verify_action') :
              this.courses.random.needsLogin ? $r('app.string.core_login_action') : $r('app.string.reviews_reload'),
            onPress: () => this.nextReview() })
        }
      }
    }
  }

  private async search(value: string): Promise<void> {
    const keyword = value.trim()
    if (!keyword) {
      return
    }
    this.getUIContext().getFocusController().clearFocus()
    this.editing = false
    this.text = keyword
    this.list.scrollEdge(Edge.Top)
    if (!this.courses) {
      this.signIn()
      return
    }
    this.history?.remember(keyword)
    this.result = new CourseSearch(keyword, this.courses)
    await this.result.page.refresh()
  }

  private clearSearch(): void {
    this.getUIContext().getFocusController().clearFocus()
    this.editing = false
    this.text = ''
    this.result = undefined
  }

  private async nextReview(): Promise<void> {
    const random = this.courses?.random
    if (random?.needsLogin) {
      this.signIn()
    } else if (random) {
      await random.retry()
      if (random.value && random.failure) {
        this.getUIContext().getPromptAction().showToast({ message: random.problem })
      }
    }
  }

  private async refresh(): Promise<void> {
    this.refreshing = true
    if (this.result) {
      await this.search(this.result.keyword)
    } else {
      await this.courses?.random.refresh()
    }
    this.refreshing = false
  }
}

@ComponentV2
struct SpotlightCard {
  @Param @Require item: Spotlight
  @Event open: (target: CourseTarget) => void

  build() {
    Column({ space: 12 }) {
      Row() {
        Text(this.item.name).fontSize(21).fontWeight(FontWeight.Bold).fontColor(Palette.ink).layoutWeight(1)
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(17).fontColor([Palette.secondary])
      }
      Text(this.item.review.text.title).fontSize(17).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
      Text(this.item.review.text.content).fontSize(16).lineHeight(25).fontColor(Palette.ink)
        .maxLines(10).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: 6 }) {
        Text(this.item.review.offering.teachers.join('、') + '  ' + this.item.review.offering.term)
          .fontSize(14).fontColor(Palette.secondary).layoutWeight(1)
        SymbolGlyph($r('sys.symbol.hand_thumbsup')).fontSize(17).fontColor([Palette.secondary])
        Text(this.item.review.helpful.toString()).fontSize(14).fontColor(Palette.secondary)
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start).padding(18)
    .backgroundColor(Palette.surface).borderRadius(22)
    .onClick(() => this.open({ id: this.item.groupId, reviewId: this.item.review.id }))
  }
}
