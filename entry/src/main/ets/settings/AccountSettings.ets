import { Page, Routes } from '../navigation/Routes'
import { failureText } from 'core'
import { Palette, SettingsGroup, SettingsRow } from 'design'
import { OpenTarget } from '../navigation/OpenTarget'

@ComponentV2
export struct AccountSettings {
  @Param @Require nav: OpenTarget

  build() {
    Column({ space: 16 }) {
      SettingsGroup({ label: $r('app.string.entry_uis') }) {
        if (this.nav.session.school) {
          SettingsRow({ label: $r('app.string.entry_campus_account'), icon: $r('sys.symbol.building'), arrow: false,
            valueText: this.nav.session.school.login.graduate ?
              $r('app.string.entry_graduate') : $r('app.string.entry_undergraduate') })
          SettingsRow({ label: $r('app.string.entry_logout_school'), negative: true, onPress: () => this.confirmLogout(true) })
        } else {
          SettingsRow({ label: $r('app.string.entry_login_ug'), onPress: () => this.nav.fromSettings(Routes.fudan.to(false)) })
          SettingsRow({ label: $r('app.string.entry_login_grad'), onPress: () => this.nav.fromSettings(Routes.fudan.to(true)) })
        }
      }
      SettingsGroup({ label: $r('app.string.entry_forum_and_reviews') }) {
        if (this.nav.session.community) {
          SettingsRow({ label: $r('app.string.entry_community_account'), icon: $r('sys.symbol.message_fill'), arrow: false,
            valueText: this.nav.session.community.label })
          SettingsRow({ label: $r('app.string.entry_password'),
            onPress: () => this.nav.browse('https://auth.fduhole.com/register?type=forget_password') })
          SettingsRow({ label: $r('app.string.entry_logout_community'),
            negative: true, onPress: () => this.confirmLogout(false) })
        } else {
          SettingsRow({ label: $r('app.string.entry_login_community'), onPress: () => this.nav.fromSettings(Page.Community) })
        }
      }
    }.width('100%')
  }

  private confirmLogout(school: boolean): void {
    const session = this.nav.session
    const other = school ? session.community : session.school
    this.getUIContext().showAlertDialog({
      title: school ? $r('app.string.entry_confirm_school') : $r('app.string.entry_confirm_community'),
      message: other ? (school ? $r('app.string.entry_keep_forum') : $r('app.string.entry_keep_school')) :
        $r('app.string.entry_login_again'),
      primaryButton: { value: $r('app.string.entry_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.entry_sign_out'), fontColor: Palette.negative,
        action: () => this.logout(school) }
    })
  }

  private async logout(school: boolean): Promise<void> {
    try {
      const session = this.nav.session
      await (school ? session.leaveSchool() : session.leaveCommunity())
      this.nav.settings = undefined
    } catch (error) {
      this.nav.show(failureText(error as Error))
    }
  }
}
