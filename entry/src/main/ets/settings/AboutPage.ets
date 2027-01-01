import { Page } from '../navigation/Routes'
import { filing, filingSite, version } from 'core'
import { Palette, SettingsGroup, SettingsRow } from 'design'
import { OpenTarget, Settings } from '../navigation/OpenTarget'

const project = 'https://github.com/DanXi-Dev/DanXi'

@ComponentV2
export struct AboutPage {
  @Param @Require nav: OpenTarget

  build() {
    Column({ space: 16 }) {
      Column({ space: 6 }) {
        Image($r('app.media.mark')).width(72).height(72).borderRadius(21)
        Text($r('app.string.entry_brand')).fontSize(22).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
        Text($r('app.string.entry_version', version)).fontSize(14).fontColor(Palette.secondary)
      }.width('100%').margin({ top: 8 })
      SettingsGroup({ label: $r('app.string.entry_terms_and_licenses') }) {
        SettingsRow({ label: $r('app.string.entry_terms'), onPress: () => this.nav.browse('https://danta.ruanku.site/terms/') })
        SettingsRow({ label: $r('app.string.entry_privacy'),
          onPress: () => this.nav.browse('https://danta.ruanku.site/privacy/') })
        SettingsRow({ label: $r('app.string.entry_licenses'), icon: $r('sys.symbol.doc_text'),
          onPress: () => this.nav.settingsPaths.pushPathByName(Settings.Licenses, undefined) })
        SettingsRow({ label: filing, icon: $r('sys.symbol.link'), onPress: () => this.nav.browse(filingSite) })
      }
      SettingsGroup({ label: $r('app.string.entry_help') }) {
        SettingsRow({ label: $r('app.string.entry_project'), icon: $r('sys.symbol.link'),
          onPress: () => this.nav.browse(project) })
        SettingsRow({ label: $r('app.string.entry_feedback'), icon: $r('sys.symbol.message_fill'),
          onPress: () => this.nav.browse(project + '/issues') })
        SettingsRow({ label: $r('app.string.entry_diagnostics'), icon: $r('sys.symbol.magnifyingglass'),
          onPress: () => this.nav.fromSettings(Page.Diagnostics) })
      }
      SettingsGroup({ label: $r('app.string.entry_open_source') }) {
        SettingsRow({ label: $r('app.string.entry_contributors'),
          onPress: () => this.nav.browse(project + '/graphs/contributors') })
      }
    }.width('100%')
  }
}
