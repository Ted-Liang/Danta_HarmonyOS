import { ActionButton, LoadNotice, Palette } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Watermark } from '../account/Watermark'
import { Topics } from '../feed/TopicChip'
import { postTagLimit } from '../reading/Post'
import { matchingTags } from './SearchSuggestions'

export enum TagUse { Filter, Publish, Moderate }

@ComponentV2
export struct TagPicker {
  @Param @Require account: ForumAccount
  @Param @Require selected: string[]
  @Param use: TagUse = TagUse.Filter
  @Param initial: string = ''
  @Event commit: (tags: string[]) => void
  @Local private choices: string[] = []
  @Local private text: string = ''
  private readonly list = new ListScroller()

  aboutToAppear(): void {
    this.choices = this.selected.slice()
    this.text = this.initial
  }

  @Computed
  get word(): string {
    return this.text.trim()
  }

  @Computed
  get results(): string[] {
    return matchingTags(this.account.tags, this.word, this.choices)
  }

  // 按小组虚拟滚动，让每行胶囊仍按实际字宽换行。
  @Computed
  get groups(): string[][] {
    const groups: string[][] = []
    const size = 32
    const names = this.results
    for (let i = 0; i < names.length; i += size) {
      groups.push(names.slice(i, i + size))
    }
    return groups
  }

  @Computed
  get creating(): boolean {
    return (this.use === TagUse.Publish || this.use === TagUse.Moderate) && !!this.word &&
      !this.results.includes(this.word) && !this.choices.includes(this.word)
  }

  @Computed
  get done(): Resource {
    if (this.use === TagUse.Publish) {
      return $r('app.string.forum_tag_capacity', this.choices.length, postTagLimit)
    }
    return this.choices.length ? $r('app.string.forum_tag_done', this.choices.length) : $r('app.string.forum_done')
  }

  build() {
    Stack() {
      Watermark({ user: this.account.profile?.userId })
      Column({ space: 12 }) {
        Search({ value: this.text, placeholder: $r('app.string.forum_filter_tag') })
          .height(40).fontColor(Palette.ink).backgroundColor(Palette.field).margin({ right: 8 })
          .onChange((value: string) => {
            this.text = value
            this.list.scrollEdge(Edge.Top)
          })
        List({ space: 10, scroller: this.list }) {
          if (this.choices.length) {
            ListItem() {
              Column({ space: 12 }) {
                Topics({ names: this.choices, selection: this.choices, choose: (tag: string) => this.pick(tag) })
                Divider().strokeWidth('1px').color(Palette.separator)
              }
            }
          }
          if (this.use === TagUse.Publish && this.choices.length >= postTagLimit) {
            ListItem() {
              Text($r('app.string.forum_tag_limit', postTagLimit)).fontSize(14).fontColor(Palette.secondary)
            }
          } else {
            this.catalog()
          }
        }.width('100%').layoutWeight(1).padding({ right: 8 }).scrollBarWidth(2)
        ActionButton({ label: this.done, onPress: () => this.commit(this.choices) }).margin({ right: 8 })
      }.width('100%').height(LayoutPolicy.matchParent).padding({ left: 16, right: 8, top: 8, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }.width('100%').height(LayoutPolicy.matchParent)
  }

  @Builder
  private catalog() {
    if (this.creating) {
      ListItem() {
        if (!this.account.reports && /^[#@*]/.test(this.word)) {
          Text($r('app.string.forum_tag_restricted')).fontSize(14).fontColor(Palette.secondary)
        } else {
          Button($r('app.string.forum_create_tag', this.word), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor(Palette.accent).onClick(() => this.pick(this.word))
        }
      }
    }
    if (this.results.length) {
      Repeat<string[]>(this.groups)
        .each((group: RepeatItem<string[]>) => {
          ListItem() {
            Topics({ names: group.item, choose: (name: string) => this.pick(name) })
          }
        }).key((group: string[]) => group[0]).virtualScroll()
    } else if (this.word && !this.creating && !this.choices.includes(this.word)) {
      ListItem() {
        LoadNotice({ text: $r('app.string.forum_no_tag') })
      }
    }
  }

  private pick(name: string): void {
    this.choices = this.choices.includes(name) ?
      this.choices.filter((other: string) => name !== other) : this.choices.concat(name)
    this.text = ''
    this.list.scrollEdge(Edge.Top)
  }
}
