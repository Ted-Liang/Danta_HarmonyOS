import { failureText } from 'core'
import { IconButton, LoadNotice, Palette, SettingsGroup, SettingsRow } from 'design'
import { TagPicker } from '../search/TagPicker'
import { ForumAccount } from './ForumAccount'
import { ForumPreferences } from './ForumPreferences'

@ComponentV2
export struct HiddenContent {
  @Require @Param prefs: ForumPreferences
  @Event editTags: () => void
  @Local private word: string = ''

  build() {
    Scroll() {
      Column({ space: 16 }) {
        SettingsGroup() {
          SettingsRow({ label: $r('app.string.forum_muted_tags'),
            valueText: $r('app.string.forum_count', this.prefs.hiddenTags.value.length), onPress: this.editTags })
        }
        Row({ space: 8 }) {
          TextInput({ text: this.word, placeholder: $r('app.string.forum_add_word') }).layoutWeight(1)
            .backgroundColor(Palette.surface).enterKeyType(EnterKeyType.Done)
            .onChange((value: string) => this.word = value).onSubmit(() => this.add())
          IconButton({ icon: $r('sys.symbol.plus'), highlight: true,
            label: $r('app.string.forum_add_word'), onPress: () => this.add() })
            .enabled(!!this.word.trim())
        }
        if (this.prefs.words.value.length) {
          SettingsGroup({ label: $r('app.string.forum_words') }) {
            ForEach(this.prefs.words.value, (word: string) => {
              this.hiddenRow(word, () => this.prefs.words.set(this.prefs.words.value.filter((value: string) => value !== word)))
            }, (word: string) => word)
          }
        }
        if (this.prefs.hiddenPosts.value.length) {
          SettingsGroup({ label: $r('app.string.forum_hidden_posts') }) {
            ForEach(this.prefs.hiddenPosts.value, (id: number) => {
              this.hiddenRow('#' + id, () => this.prefs.hidePost(id, false))
            }, (id: number) => String(id))
          }
        }
        if (this.prefs.blocked.value.length) {
          SettingsGroup({ label: $r('app.string.forum_authors') }) {
            ForEach(this.prefs.blocked.value, (key: string) => {
              this.hiddenRow('#' + key.replace('@', '　'), () => this.prefs.block(key, false))
            }, (key: string) => key)
          }
        }
      }.width('100%').padding({ left: 16, right: 16, bottom: 32 })
    }.width('100%').height('100%').align(Alignment.Top)
  }

  @Builder
  private hiddenRow(label: string, restore: () => Promise<void>) {
    ListItem() {
      Row({ space: 8 }) {
        Text(label).fontSize(16).fontColor(Palette.ink).layoutWeight(1)
        Button($r('app.string.forum_restore'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
          .onClick(() => restore().catch(() => this.error()))
      }.padding({ left: 16, right: 6 }).constraintSize({ minHeight: 52 })
    }
  }

  private async add(): Promise<void> {
    const word = this.word.trim()
    if (!word || this.prefs.words.value.includes(word)) {
      return
    }
    try {
      await this.prefs.words.set(this.prefs.words.value.concat(word))
      this.word = ''
    } catch (error) {
      this.error()
    }
  }

  private error(): void {
    this.getUIContext().getPromptAction().showToast({ message: $r('app.string.forum_mute_error') })
  }
}

@ComponentV2
export struct HiddenTags {
  @Param @Require account: ForumAccount
  @Event done: () => void
  @Local private loading: boolean = true
  @Local private error: string = ''

  aboutToAppear(): void {
    this.load()
  }

  build() {
    if (this.error || this.loading) {
      LoadNotice({ text: this.error, loading: this.loading, action: $r('app.string.forum_retry'), onPress: () => this.load() })
    } else {
      TagPicker({ account: this.account, selected: this.account.preferences.hiddenTags.value, commit: (tags: string[]) => {
        this.account.preferences.hiddenTags.set(tags).then(() => this.done())
          .catch(() => this.getUIContext().getPromptAction().showToast({ message: $r('app.string.forum_tags_error') }))
      } })
    }
  }

  private async load(): Promise<void> {
    this.error = ''
    this.loading = true
    try {
      await this.account.catalogTags()
    } catch (error) {
      this.error = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }
}
