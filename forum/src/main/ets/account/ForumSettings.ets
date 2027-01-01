import { phrase, Preference } from 'core'
import { menuIcon, menuOptions, menuStyle, Palette, SettingsGroup, SettingsRow } from 'design'
import { ForumAction } from '../feed/ForumHeader'
import { ForumAccount } from './ForumAccount'
import { ForumPreferences, collapsedFaces, SensitiveContent } from './ForumPreferences'
import { HiddenContent, HiddenTags } from './HiddenContent'
import { NotificationSettings } from './NotificationSettings'
import { Penalties } from './Penalties'

export enum ForumSection {
  Notifications = 'notifications',
  Hidden = 'hidden',
  Tags = 'tags',
  Sensitive = 'sensitive',
  Clean = 'clean',
  Penalties = 'penalties'
}

export const forumTitles: Record<string, Resource> = {
  'notifications': $r('app.string.forum_alert_settings'),
  'hidden': $r('app.string.forum_muted'),
  'tags': $r('app.string.forum_muted_tags'),
  'sensitive': $r('app.string.forum_sensitive'),
  'clean': $r('app.string.forum_clean'),
  'penalties': $r('app.string.forum_penalties')
}

function sensitiveLabel(option: SensitiveContent): Resource {
  switch (option) {
    case SensitiveContent.Show:
      return $r('app.string.forum_reveal')
    case SensitiveContent.Fold:
      return $r('app.string.forum_collapse')
    case SensitiveContent.Hide:
      return $r('app.string.forum_hide')
  }
}

@ComponentV2
export struct ForumSettings {
  @Param @Require account: ForumAccount
  @Param @Require page: string
  @Param @Require alerts: boolean
  @Param @Require visibleOnBar: boolean
  @Event changeTab: (visible: boolean) => void
  @Event systemAlerts: () => void
  @Event action: (action: ForumAction) => void
  @Event next: (page: ForumSection) => void
  @Event done: () => void

  @Local private editingBackground: boolean = false

  build() {
    if (this.page === ForumSection.Tags) {
      HiddenTags({ account: this.account, done: this.done })
    } else if (this.page === ForumSection.Hidden) {
      HiddenContent({ prefs: this.account.preferences, editTags: () => this.next(ForumSection.Tags) })
    } else if (this.page === ForumSection.Penalties) {
      Penalties({ account: this.account })
    } else {
      Scroll() {
        Column({ space: 16 }) {
          if (this.page === ForumSection.Notifications) {
            NotificationSettings({ account: this.account, allowed: this.alerts, openSettings: this.systemAlerts })
          } else if (this.page === ForumSection.Sensitive) {
            this.sensitive(this.account.preferences.sensitive)
          } else if (this.page === ForumSection.Clean) {
            this.clean()
          } else {
            this.main(this.account.preferences)
          }
        }.width('100%').padding({ left: 16, right: 16, bottom: 32 })
      }.align(Alignment.Top).width('100%').height('100%')
    }
  }

  @Builder
  private main(prefs: ForumPreferences) {
    SettingsGroup() {
      SettingsRow({ label: $r('app.string.forum_notifications'), icon: $r('sys.symbol.bell'),
        valueText: this.alerts ? $r('app.string.forum_allowed') : $r('app.string.forum_muted_alerts'),
        onPress: () => this.next(ForumSection.Notifications) })
      SettingsRow({ label: $r('app.string.forum_muted'), icon: $r('sys.symbol.eye_slash'),
        onPress: () => this.next(ForumSection.Hidden) })
    }
    SettingsGroup({ label: $r('app.string.forum_reading') }) {
      SettingsRow({ label: $r('app.string.forum_sensitive'), valueText: sensitiveLabel(prefs.sensitive.value),
        onPress: () => this.next(ForumSection.Sensitive) })
      SettingsRow({ label: $r('app.string.forum_show_tab'), checked: this.visibleOnBar, change: this.changeTab })
      this.toggle($r('app.string.forum_banners'), prefs.showBanners)
      this.toggle($r('app.string.forum_latest_preview'), prefs.showReply)
      this.toggle($r('app.string.forum_show_images'), prefs.showImages)
      this.toggle($r('app.string.forum_summary'), prefs.summaries)
      SettingsRow({ label: $r('app.string.forum_clean'),
        valueText: prefs.clean.value ? $r('app.string.forum_on') : $r('app.string.forum_off'),
        onPress: () => this.next(ForumSection.Clean) })
      this.toggle($r('app.string.forum_recommend'), prefs.recommend)
    }
    SettingsGroup({ label: $r('app.string.forum_my_content') }) {
      SettingsRow({ label: $r('app.string.forum_history'), onPress: () => this.action(ForumAction.History) })
      SettingsRow({ label: $r('app.string.forum_drafts'), onPress: () => this.action(ForumAction.Drafts) })
      SettingsRow({ label: $r('app.string.forum_penalties'), onPress: () => this.next(ForumSection.Penalties) })
    }
    SettingsGroup({ label: $r('app.string.forum_device') }) {
      SettingsRow({ label: $r('app.string.forum_wallpaper'),
        valueText: prefs.background.value ? $r('app.string.forum_assigned') : $r('app.string.forum_choose_image'),
        onPress: () => {
          if (prefs.background.value) {
            this.editingBackground = true
          } else {
            this.changeBackground(true)
          }
        } })
        .bindMenu(this.editingBackground!!, this.pictureMenu, menuOptions)
      SettingsRow({ label: $r('app.string.forum_clear_cache'), arrow: false, onPress: () => this.clearImages() })
    }
  }

  @Builder
  private pictureMenu() {
    Menu() {
      MenuItem({ content: $r('app.string.forum_new_background'), symbolStartIcon: menuIcon($r('sys.symbol.picture')) })
        .onClick(() => this.changeBackground(true))
      MenuItem({ content: $r('app.string.forum_remove_background'),
        symbolStartIcon: menuIcon($r('sys.symbol.trash'), Palette.negative) })
        .contentFontColor(Palette.negative).onClick(() => this.changeBackground(false))
    }.attributeModifier(menuStyle)
  }

  private async changeBackground(pick: boolean): Promise<void> {
    const saved = this.account.preferences.background
    const local = this.account.photos.local
    try {
      const next = pick ? (await local.pick(true))[0] : ''
      if (next === undefined) {
        return
      }
      const previous = saved.value
      await saved.set(next)
      if (previous) {
        await local.remove([previous])
      }
    } catch {
      this.show(phrase($r('app.string.forum_background_failed')))
    }
  }

  private async clearImages(): Promise<void> {
    try {
      await this.account.photos.clear()
      this.show(phrase($r('app.string.forum_cache_cleared')))
    } catch {
      this.show(phrase($r('app.string.forum_clear_failed')))
    }
  }

  @Builder
  private toggle(label: Resource, item: Preference<boolean>) {
    SettingsRow({ label, checked: item.value,
      change: (value: boolean) => item.set(value).catch(() => this.show(phrase($r('app.string.forum_settings_error')))) })
  }

  @Builder
  private sensitive(setting: Preference<SensitiveContent>) {
    SettingsGroup() {
      ForEach([SensitiveContent.Show, SensitiveContent.Fold, SensitiveContent.Hide], (option: SensitiveContent) => {
        SettingsRow({ label: sensitiveLabel(option), chosen: setting.value === option, onPress: () => this.choose(setting, option) })
      })
    }
  }

  @Builder
  private clean() {
    SettingsGroup() {
      this.toggle($r('app.string.forum_clean_faces'), this.account.preferences.clean)
    }
    SettingsGroup({ label: $r('app.string.forum_hidden_faces') }) {
      ListItem() {
        Text(collapsedFaces.join('　')).fontSize(19).lineHeight(34).padding(16)
      }
    }
    Text($r('app.string.forum_read_original')).fontSize(14).fontColor(Palette.secondary)
  }

  private async choose(setting: Preference<SensitiveContent>, value: SensitiveContent): Promise<void> {
    try {
      await setting.set(value)
      this.done()
    } catch (error) {
      this.show(phrase($r('app.string.forum_settings_error')))
    }
  }

  private show(text: string): void {
    this.getUIContext().getPromptAction().showToast({ message: text })
  }
}
