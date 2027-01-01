import { HdsNavDestination } from '@kit.UIDesignKit'
import { dateKey, failureText, phrase, threadLink, threadReference } from 'core'
import { IconButton, LoadNotice, Palette, RecentSearches, sheet, pageTitle } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Watermark } from '../account/Watermark'
import { dated, Dates, HoleFeed, TagFilter } from '../feed/HoleFeed'
import { HolePreview } from '../feed/HolePreview'
import { Topics } from '../feed/TopicChip'
import { Floor, Hole, Location } from '../reading/Post'
import { TagPicker } from './TagPicker'
import { TagHistory } from './TagHistory'
import { Matches } from './Matches'
import { SearchDates } from './SearchDates'
import { destination, matchingTags, SearchSuggestions } from './SearchSuggestions'
import { SearchHit } from './SearchHit'

@ComponentV2
export struct ForumSearch {
  @Param @Require account: ForumAccount
  @Param initial: TagFilter | undefined = undefined
  @Event browse: (filter: TagFilter) => void
  @Event open: (target: Location) => void
  @Local private text: string = ''
  @Local private dates: Dates = {}
  @Local private result?: Matches | HoleFeed
  @Local private picking: boolean = false
  @Local private calendar: boolean = false
  @Local private tagError: string = ''
  private readonly list = new ListScroller()
  private composing: boolean = false

  get matches(): Matches | undefined {
    return this.result instanceof Matches ? this.result : undefined
  }

  get feed(): HoleFeed | undefined {
    return this.result instanceof HoleFeed ? this.result : undefined
  }

  @Computed
  get word(): string {
    const input = this.text.trim()
    const target = threadLink(input)
    return target ? threadReference(target) : input
  }

  @Computed
  get related(): string[] {
    return this.word ? matchingTags(this.account.tags, this.word) : []
  }

  @Computed
  get chosen(): string[] {
    return this.feed?.filter?.tags ?? []
  }

  @Computed
  get visible(): Hole[] {
    return this.feed?.holes.filter((hole: Hole) => !this.account.preferences.hides(hole)) ?? []
  }

  aboutToAppear(): void {
    this.tags()
    if (this.initial) {
      this.dates = this.initial.dates
      this.filterBy(this.initial.tags)
    }
  }

  build() {
    HdsNavDestination() {
      Stack() {
        List({ space: 12, scroller: this.list }) {
          if (dated(this.dates)) {
            ListItem() {
              Text(this.dateLabel).fontSize(14).fontColor(Palette.accent)
                .height(36).onClick(() => this.chooseDates())
            }
          }
          if (this.matches) {
            this.results()
          } else if (this.feed) {
            this.filtered()
          } else {
            this.suggestions()
          }
        }
        .clipContent(ContentClipMode.SAFE_AREA).cachedCount(2, true)
        .width('100%').height('100%').padding({ left: 16, right: 16 }).contentEndOffset(24)
        .onReachEnd(() => {
          this.matches?.more()
          this.feed?.next()
        })
        .bindSheet(this.picking!!, this.picker, sheet($r('app.string.forum_all_tags')))
        Watermark({ user: this.account.profile?.userId })
      }.width('100%').height('100%')
    }
    .backgroundColor(Palette.background)
    .titleBar(pageTitle({ stackBuilder: () => { this.input() } }))
    .bindToScrollable([this.list])
    .bindSheet(this.calendar!!, this.range, sheet($r('app.string.forum_choose_date'), undefined, SheetSize.FIT_CONTENT))
  }

  @Builder
  private input() {
    Row({ space: 8 }) {
      Search({ value: this.text, placeholder: $r('app.string.forum_search_hint') })
        .height(40).layoutWeight(1).backgroundColor(Palette.surface).fontColor(Palette.ink)
        .textFont({ size: 16 }).placeholderFont({ size: 14 }).defaultFocus(!this.initial)
        .onChange((value: string, preview?: PreviewText) => {
          this.composing = !!preview?.value
          if (!this.composing && this.text !== value) {
            this.edit(value)
          }
        })
        .onSubmit((term: string) => {
          if (!this.composing && term.trim()) {
            this.text = term
            if (/^##?[1-9]\d*$/.test(this.word)) {
              this.jump(this.word)
            } else {
              this.submit(false)
            }
          }
        })
      IconButton({ icon: $r('sys.symbol.calendar'), selected: dated(this.dates),
        label: dated(this.dates) ? $r('app.string.forum_date_set') : $r('app.string.forum_date'),
        onPress: () => this.chooseDates() })
    }.width('100%').padding({ left: 64, right: 16 }).hitTestBehavior(HitTestMode.Transparent)
  }

  @Builder
  private suggestions() {
    if (this.word) {
      ListItem() {
        SearchSuggestions({ word: this.word, search: (exact: boolean) => this.submit(exact),
          jump: (ref: string) => this.jump(ref) })
      }
    } else if (this.account.searches.terms.length) {
      ListItem() {
        RecentSearches({
          terms: this.account.searches.terms,
          search: (term: string) => this.edit(term),
          remove: (term: string) => this.account.searches.forget(term),
          clear: () => this.account.searches.clear()
        })
      }
    }
    if (!this.word) {
      ListItem() {
        TagHistory({ history: this.account.viewedTags, all: () => this.showPicker(),
          choose: (tag: string) => this.openTags([tag]) })
      }
    } else if (this.related.length) {
      ListItem() {
        Column({ space: 8 }) {
          Row() {
            Text($r('app.string.forum_related_tags', this.related.length))
              .fontWeight(FontWeight.Medium).fontSize(16).fontColor(Palette.ink).layoutWeight(1)
            Button($r('app.string.forum_all_tags'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .fontColor(Palette.accent).fontSize(14).padding(0).onClick(() => this.showPicker())
          }.width('100%')
          Topics({ names: this.related.slice(0, 16), choose: (name: string) => this.openTags([name]) })
        }.alignItems(HorizontalAlign.Start)
      }
    }
    if (this.tagError) {
      ListItem() {
        LoadNotice({ text: this.tagError, action: $r('app.string.forum_retry'), onPress: () => this.tags() })
      }
    }
  }

  @Builder
  private picker() {
    TagPicker({ account: this.account, initial: this.word, selected: this.chosen, commit: (tags: string[]) => {
      this.picking = false
      if (this.feed) {
        this.filterBy(tags)
      } else if (tags.length) {
        this.openTags(tags)
      }
    } })
  }

  @Computed
  get dateLabel(): string {
    const start = this.dates.start === undefined ? phrase($r('app.string.forum_earliest')) : dateKey(this.dates.start)
    const end = this.dates.end === undefined ? phrase($r('app.string.forum_today')) : dateKey(this.dates.end)
    return phrase($r('app.string.core_dates'), start, end)
  }

  @Builder
  private range() {
    SearchDates({ dates: this.dates, apply: (dates: Dates) => {
      this.calendar = false
      this.dates = dates
      if (this.matches) {
        this.search(this.matches.exact)
      } else if (this.feed) {
        this.filterBy(this.chosen)
      }
    } })
  }

  @Builder
  private filtered() {
    if (this.feed) {
      ListItem() {
        Row({ space: 8 }) {
          Topics({ names: this.chosen, selection: this.chosen, choose: (name: string) => this.toggle(name) })
            .layoutWeight(1)
          Text($r('app.string.forum_add_tag')).fontSize(14)
            .fontColor(Palette.accent).height(44).onClick(() => this.showPicker())
        }
      }
      Repeat<Hole>(this.visible)
        .each((hit: RepeatItem<Hole>) => {
          ListItem() {
            HolePreview({ hole: hit.item, order: this.feed!.order, prefs: this.account.preferences, open: this.open,
              topic: (name: string) => this.toggle(name) })
          }
        }).key((hole: Hole) => hole.holeId.toString()).virtualScroll()
      if (this.feed.page.loading || this.feed.page.problem || !this.visible.length) {
        ListItem() {
          LoadNotice({ loading: this.feed.page.loading,
            text: this.feed.page.problem || (this.feed.finished ? $r('app.string.forum_no_tagged') : ''),
            action: this.feed.page.needsVerification ? $r('app.string.core_verify_action') : this.feed.page.problem ?
              $r('app.string.forum_retry') : this.feed.finished ? $r('app.string.forum_clear_filters') : $r('app.string.forum_keep_searching'),
            onPress: () => this.feed?.finished ? this.filterBy([]) : this.feed?.page.retry() })
        }
      }
    }
  }

  @Builder
  private results() {
    if (this.matches) {
      ListItem() {
        Row({ space: 10 }) {
          Button($r('app.string.forum_exact'), { type: ButtonType.Capsule })
            .fontSize(14).fontColor(this.matches.exact ? Palette.onAccent : Palette.ink)
            .backgroundColor(this.matches.exact ? Palette.accent : Palette.surface)
            .height(36).onClick(() => this.search(!this.matches!.exact))
          if (this.related.length) {
            Button($r('app.string.forum_related_tags', this.related.length), { type: ButtonType.Capsule })
              .fontSize(14).fontColor(Palette.ink).backgroundColor(Palette.surface)
              .height(36).onClick(() => this.showPicker())
          }
        }.width('100%')
      }
      Repeat<Floor>(this.matches.floors)
        .each((hit: RepeatItem<Floor>) => {
          ListItem() {
            SearchHit({ floor: hit.item, prefs: this.account.preferences,
              query: this.text, exact: this.matches!.exact, open: this.open })
          }
        }).key((floor: Floor) => floor.floorId.toString()).virtualScroll()
      if (this.matches.page.loading || this.matches.page.problem || !this.matches.floors.length) {
        ListItem() {
          LoadNotice({ loading: this.matches.page.loading,
            text: this.matches.page.problem || (this.matches.finished ? $r('app.string.forum_empty_search') : ''),
            action: this.matches.page.needsVerification ? $r('app.string.core_verify_action') : this.matches.page.problem ?
              $r('app.string.forum_search_again') : this.matches.exact || dated(this.dates) ? $r('app.string.forum_clear_filters') : '',
            onPress: () => this.matches?.page.failure ? this.matches.page.retry() : this.reset() })
        }
      }
    }
  }

  private async tags(): Promise<void> {
    this.tagError = ''
    try {
      await this.account.catalogTags()
    } catch (error) {
      this.tagError = failureText(error as Error)
    }
  }

  private chooseDates(): void {
    this.getUIContext().getFocusController().clearFocus()
    this.calendar = true
  }

  private showPicker(): void {
    this.getUIContext().getFocusController().clearFocus()
    this.picking = true
  }

  private edit(value: string): void {
    this.text = value
    this.result = undefined
    this.list.scrollEdge(Edge.Top)
  }

  private remember(): void {
    this.getUIContext().getFocusController().clearFocus()
    if (this.word) {
      this.account.searches.remember(this.word)
    }
  }

  private jump(ref: string): void {
    this.remember()
    this.open(destination(ref))
  }

  private openTags(tags: string[]): void {
    this.getUIContext().getFocusController().clearFocus()
    this.browse(new TagFilter(tags, this.dates))
  }

  private toggle(name: string): void {
    const names = this.chosen
    this.filterBy(names.includes(name) ? names.filter((tag: string) => name !== tag) : names.concat(name))
  }

  private filterBy(tags: string[]): void {
    const added = tags.filter((name: string) => !this.chosen.includes(name))
    if (added.length) {
      this.account.viewedTags.remember(...added)
    }
    this.edit('')
    if (tags.length) {
      const filter = new TagFilter(tags, this.dates)
      this.result = new HoleFeed(this.account.posts, undefined, filter.order, filter)
      this.result.next()
    }
  }

  private submit(exact: boolean): void {
    this.remember()
    this.search(exact)
  }

  private reset(): void {
    this.dates = {}
    this.search(false)
  }

  private search(exact: boolean): void {
    this.result = new Matches(this.account.posts, this.word, exact, this.dates)
    this.list.scrollEdge(Edge.Top)
    this.result.more()
  }
}
