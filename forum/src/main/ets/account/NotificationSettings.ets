import { failureText } from 'core'
import { LoadNotice, Palette, SettingsGroup, SettingsRow } from 'design'
import { ForumAccount } from './ForumAccount'

@ComponentV2
export struct NotificationSettings {
  @Param @Require account: ForumAccount
  @Param @Require allowed: boolean
  @Event openSettings: () => void
  @Local private pending: string[] | undefined = undefined

  build() {
    Column({ space: 16 }) {
      SettingsGroup() {
        SettingsRow({ label: $r('app.string.forum_system'), icon: $r('sys.symbol.bell'),
          valueText: this.allowed ? $r('app.string.forum_allowed') : $r('app.string.forum_off'),
          onPress: this.openSettings })
      }
      if (this.account.profile?.config?.notify) {
        SettingsGroup({ label: $r('app.string.forum_reminders') }) {
          this.option($r('app.string.forum_quote_me'), 'mention')
          this.option($r('app.string.forum_followed_reply'), 'favorite')
          this.option($r('app.string.forum_reported'), 'report')
        }
      } else {
        LoadNotice({ text: this.account.profileProblem || $r('app.string.forum_notification_error'),
          action: $r('app.string.forum_retry'),
          onPress: () => this.account.identify() })
      }
      if (!this.allowed) {
        Text($r('app.string.forum_system_tip')).fontSize(14)
          .fontColor(Palette.secondary).padding({ left: 12, right: 12 })
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private option(label: Resource, key: string) {
    SettingsRow({ label, checked: (this.pending ?? this.account.profile?.config?.notify)?.includes(key),
      change: (enabled: boolean) => this.update(key, enabled) }).enabled(!this.pending)
  }

  private async update(key: string, enabled: boolean): Promise<void> {
    const current = this.account.profile?.config?.notify
    if (current) {
      this.pending = enabled ? current.concat(key) : current.filter((name: string) => name !== key)
      try {
        await this.account.notify(this.pending)
      } catch (error) {
        this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
      } finally {
        this.pending = undefined
      }
    }
  }
}
