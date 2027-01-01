import { common } from '@kit.AbilityKit'
import { ProxyMethod } from 'core'
import { push } from '../platform/PushRegistration'
import { Campus, campuses, campusLabel } from 'campus'
import { choice, IconButton, menuOptions, menuStyle, Palette, SettingsGroup, SettingsRow, touch } from 'design'
import { ForumAction, ForumSettings, ForumSection, forumTitles } from 'forum'
import { OpenTarget, Settings } from '../navigation/OpenTarget'
import { AppSession } from '../start/AppSession'
import { AboutPage } from './AboutPage'
import { AccountSettings } from './AccountSettings'
import { AppLanguage, languages } from '../platform/WindowAppearance'
import { Appearance } from './Appearance'
import { LicensesPage } from './LicensesPage'
import { NetworkSettings } from './NetworkSettings'

const titles: Record<string, Resource> = {
  'settings': $r('app.string.entry_settings'),
  'accounts': $r('app.string.entry_accounts'),
  'theme': $r('app.string.entry_theme'),
  'color': $r('app.string.entry_color'),
  'language': $r('app.string.entry_language'),
  'proxy': $r('app.string.entry_proxy'),
  'licenses': $r('app.string.entry_licenses'),
  'forum': $r('app.string.entry_forum_settings'),
  'about': $r('app.string.entry_about')
}

@ComponentV2
export struct SettingsSheet {
  @Param @Require nav: OpenTarget
  @Local private choosing: boolean = false

  build() {
    Navigation(this.nav.settingsPaths) {
      this.panel(this.nav.settings ?? Settings.Main)
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.child)
    .backgroundColor(Palette.background)
  }

  @Builder
  private child(name: string, section?: ForumSection) {
    NavDestination() {
      this.panel(name, section)
    }.hideTitleBar(true).backgroundColor(Palette.background)
  }

  private next(name: string): void {
    this.nav.settingsPaths.pushPathByName(name, undefined)
  }

  @Builder
  private panel(name: string, section?: ForumSection) {
    Column() {
      Row({ space: 8 }) {
        if (section || name !== this.nav.settings) {
          IconButton({ icon: $r('sys.symbol.chevron_left'),
            label: $r('app.string.entry_back'), onPress: () => this.nav.settingsPaths.pop() })
        }
        Text(section ? forumTitles[section] : titles[name]).fontSize(21).fontWeight(FontWeight.Bold).fontColor(Palette.ink).layoutWeight(1)
      }.width('100%').constraintSize({ minHeight: 80 }).padding({ left: 16, right: 64 })
      Column() {
        if (name === Settings.Proxy) {
          NetworkSettings({ network: this.nav.session.network, done: () => this.nav.settingsPaths.pop() })
        } else if (name === Settings.Licenses) {
          LicensesPage()
        } else if (name === Settings.Forum) {
          if (this.nav.session.community) {
            ForumSettings({ account: this.nav.session.community.forum, page: section ?? name,
              alerts: push.allowed,
              visibleOnBar: !this.nav.session.hideForum,
              changeTab: (visible: boolean) => this.save(this.nav.session.setForumHidden(!visible)),
              systemAlerts: () => this.notifications(),
              next: (page: ForumSection) => this.nav.settingsPaths.pushPathByName(Settings.Forum, page),
              done: () => this.nav.settingsPaths.pop(),
              action: (action: ForumAction) => this.nav.fromSettings(action) })
          }
        } else {
          Scroll() {
            Column({ space: 16 }) {
              if (name === Settings.Main) {
                this.main(this.nav.session)
              } else if (name === Settings.Accounts) {
                AccountSettings({ nav: this.nav })
              } else if (name === Settings.About) {
                AboutPage({ nav: this.nav })
              } else if (name === Settings.Language) {
                this.language(this.nav.session)
              } else if (name === Settings.Theme || name === Settings.Color) {
                Appearance({ appearance: this.nav.session.appearance, colors: name === Settings.Color })
              }
            }.width('100%').padding({ left: 16, right: 16, bottom: 32 })
          }.align(Alignment.Top).height('100%').width('100%')
        }
      }.layoutWeight(1).width('100%')
    }.width('100%').height('100%').backgroundColor(Palette.background)
  }

  @Builder
  private language(session: AppSession) {
    SettingsGroup() {
      ForEach(languages, (item: AppLanguage) => {
        SettingsRow({ label: item.name, chosen: session.appearance.language.id === item.id,
          onPress: () => this.save(session.appearance.setLanguage(item)) })
      })
    }
  }

  @Builder
  private main(session: AppSession) {
    SettingsGroup() {
      SettingsRow({ label: $r('app.string.entry_accounts'), icon: $r('sys.symbol.person'),
        valueText: session.school ?
          $r('app.string.entry_campus_account') : session.community ? $r('app.string.entry_community_account') : $r('app.string.entry_login'),
        onPress: () => this.next(Settings.Accounts) })
      if (session.school) {
        SettingsRow({ label: $r('app.string.entry_current_campus'), icon: $r('sys.symbol.mappin_and_rectangle'),
          valueText: campusLabel(session.school.home.campus), onPress: () => this.choosing = true })
          .bindMenu(this.choosing!!, this.campuses, menuOptions)
      }
    }
    SettingsGroup({ label: $r('app.string.entry_appearance') }) {
      SettingsRow({ label: $r('app.string.entry_theme'),
        valueText: session.appearance.theme, onPress: () => this.next(Settings.Theme) })
      SettingsRow({ label: $r('app.string.entry_color'), swatch: true, onPress: () => this.next(Settings.Color) })
      SettingsRow({ label: $r('app.string.entry_language'), valueText: session.appearance.language.name,
        onPress: () => this.next(Settings.Language) })
      SettingsRow({ label: $r('app.string.entry_high_contrast'), checked: Palette.contrast,
        change: (value: boolean) => this.save(session.appearance.useContrast(value)) })
      SettingsRow({ label: $r('app.string.entry_haptics'), checked: touch.enabled,
        change: (value: boolean) => this.save(session.appearance.useHaptics(value)) })
    }
    SettingsGroup({ label: $r('app.string.entry_connection') }) {
      SettingsRow({ label: $r('app.string.entry_proxy'), valueText: session.network.proxy.value.method === ProxyMethod.Direct ?
        $r('app.string.entry_direct') : session.network.proxy.value.method, onPress: () => this.next(Settings.Proxy) })
      SettingsRow({ label: $r('app.string.entry_auto_proxy'), checked: session.network.automatic.value,
        change: (value: boolean) => this.save(session.network.useWebVPN(value)) })
    }
    SettingsGroup({ label: $r('app.string.entry_application') }) {
      if (session.community) {
        SettingsRow({ label: $r('app.string.entry_tab_forum'), icon: $r('sys.symbol.message_fill'),
          onPress: () => this.next(Settings.Forum) })
      }
      SettingsRow({ label: $r('app.string.entry_about'), icon: $r('sys.symbol.info_circle'),
        onPress: () => this.next(Settings.About) })
    }
  }

  @Builder
  private campuses() {
    Menu() {
      ForEach(campuses, (campus: Campus) => {
        choice(campusLabel(campus), campus === this.nav.session.school?.home.campus, () => {
          const school = this.nav.session.school
          if (school) {
            this.save(school.home.choose(campus))
          }
        })
      })
    }.attributeModifier(menuStyle)
  }

  private notifications(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    push.settings(context).catch(() => this.nav.show($r('app.string.entry_cant_notify')))
  }

  private save(setting: Promise<void>): void {
    setting.catch(() => this.nav.show($r('app.string.entry_cant_save')))
  }
}
