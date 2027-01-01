import { phrase } from 'core'
import { LoadNotice, Palette } from 'design'
import { ForumPreferences } from '../account/ForumPreferences'
import { SearchHit } from '../search/SearchHit'
import { Floor } from './Post'
import { Thread } from './Thread'

@ComponentV2
export struct ThreadFilter {
  @Require @Param source: Thread
  private readonly thread = this.source.forSearch()
  @Require @Param prefs: ForumPreferences
  @Event locate: (floor: Floor, rows: Floor[]) => void
  @Local private query: string = ''
  private visible: boolean = true
  private readonly list = new ListScroller()

  aboutToDisappear(): void {
    this.visible = false
  }

  @Computed
  get matches(): Floor[] {
    const term = this.query.trim().toLowerCase()
    const floors = [this.thread.hole.root].concat(this.thread.replies)
    return floors.filter((floor: Floor) => this.prefs.preview(floor).toLowerCase().includes(term) ||
      floor.name.toLowerCase().includes(term) || term === '##' + floor.floorId)
  }

  @Computed
  get progress(): string {
    const total = this.thread.hole.reply + 1
    if (!this.query.trim()) {
      return phrase($r('app.string.forum_find_help'), this.thread.hole.reply)
    }
    return phrase($r('app.string.forum_matches'), this.matches.length, this.thread.replies.length + 1, total)
  }

  build() {
    Column({ space: 14 }) {
      Search({ value: this.query, placeholder: $r('app.string.forum_find_hint') })
        .defaultFocus(true).height(42).fontColor(Palette.ink).backgroundColor(Palette.surface)
        .onChange((value: string, preview?: PreviewText) => {
          if (!preview?.value) {
            const starting = !this.query.trim()
            this.query = value
            this.list.scrollEdge(Edge.Top)
            if (starting && value.trim()) {
              this.scan()
            }
          }
        })
      Row({ space: 8 }) {
        Text(this.progress).fontSize(14).fontColor(Palette.secondary).layoutWeight(1)
        if (this.thread.loading) {
          LoadingProgress().width(18).height(18).color(Palette.accent)
        }
      }.padding({ left: 4, right: 4 }).width('100%')
      List({ scroller: this.list, space: 10 }) {
        if (this.query.trim()) {
          if (this.thread.problem) {
            ListItem() {
              LoadNotice({ text: this.thread.problem.message,
                action: $r('app.string.forum_keep_searching'), onPress: () => this.scan() })
            }
          }
          Repeat<Floor>(this.matches)
            .each((hit: RepeatItem<Floor>) => {
              ListItem() {
                SearchHit({ prefs: this.prefs, floor: hit.item, root: this.thread.hole.root,
                  query: this.query, exact: true, open: () => this.locate(hit.item, this.thread.replies) })
              }
            }).key((floor: Floor) => floor.floorId.toString()).virtualScroll()
          if (!this.matches.length && !this.thread.problem && !this.thread.loading) {
            ListItem() { LoadNotice({ text: $r('app.string.forum_no_results') }) }
          }
        }
      }.width('100%').layoutWeight(1).contentEndOffset(22)
    }.padding({ left: 16, right: 16 }).width('100%').height('100%')
  }

  private scan(): void {
    this.thread.complete(() => this.visible && !!this.query.trim())
  }
}
