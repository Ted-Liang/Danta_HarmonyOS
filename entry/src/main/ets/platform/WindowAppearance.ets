import { i18n } from '@kit.LocalizationKit'
import { common, ConfigurationConstant } from '@kit.AbilityKit'
import { AccountStore } from 'core'
import { Palette, touch } from 'design'

export interface ThemeMode {
  name: Resource
  mode: ConfigurationConstant.ColorMode
}

export const themes: ThemeMode[] = [
  { name: $r('app.string.entry_system'), mode: ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET },
  { name: $r('app.string.entry_light'), mode: ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT },
  { name: $r('app.string.entry_dark'), mode: ConfigurationConstant.ColorMode.COLOR_MODE_DARK }
]

export interface AppLanguage {
  id: string
  name: ResourceStr
}

export const languages: AppLanguage[] = [
  { id: 'default', name: $r('app.string.entry_system') },
  { id: 'zh-Hans', name: '简体中文' },
  { id: 'zh-Hant', name: '繁體中文' },
  { id: 'en', name: 'English' },
  { id: 'ja', name: '日本語' }
]

@ObservedV2
export class WindowAppearance {
  @Trace language: AppLanguage
  @Trace mode: ConfigurationConstant.ColorMode
  private readonly app: common.ApplicationContext
  private readonly store: AccountStore

  constructor(context: common.UIAbilityContext, options: AccountStore) {
    this.app = context.getApplicationContext()
    this.store = options
    const preferred = options.read<string>('language')
    this.language = languages.find((item: AppLanguage) => item.id === preferred) ?? languages[0]
    this.mode = options.read<ConfigurationConstant.ColorMode>('mode') ?? ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET
  }

  get theme(): Resource {
    return themes.find((theme: ThemeMode) => theme.mode === this.mode)?.name ?? themes[0].name
  }

  apply(): void {
    Palette.pigment = this.store.read<number>('pigment') ?? 0
    Palette.contrast = this.store.read<boolean>('contrast') ?? false
    touch.enabled = this.store.read<boolean>('haptics') ?? true
    this.app.setColorMode(this.mode)
  }

  async setLanguage(choice: AppLanguage): Promise<void> {
    i18n.System.setAppPreferredLanguage(choice.id)
    this.app.setLanguage(choice.id === 'default' ? i18n.System.getSystemLanguage() : choice.id)
    this.language = choice
    await this.store.write('language', choice.id)
  }

  async setMode(mode: ConfigurationConstant.ColorMode): Promise<void> {
    await this.store.write('mode', mode)
    this.mode = mode
    this.app.setColorMode(mode)
  }

  async setColor(pigment: number): Promise<void> {
    await this.store.write('pigment', pigment)
    Palette.pigment = pigment
  }

  async useContrast(enabled: boolean): Promise<void> {
    await this.store.write('contrast', enabled)
    Palette.contrast = enabled
  }

  async useHaptics(enabled: boolean): Promise<void> {
    await this.store.write('haptics', enabled)
    touch.enabled = enabled
  }
}
