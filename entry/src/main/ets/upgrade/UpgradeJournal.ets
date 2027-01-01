import { common } from '@kit.AbilityKit'
import { phrase, AccountStore, Network, ProxyMethod, proxyAddress, RequestLog } from 'core'
import { CommunitySession, FudanSession, legacyPreferencesKey, Tokens } from 'identity'
import { AppLanguage, languages, WindowAppearance } from '../platform/WindowAppearance'
import { importBoard } from './CampusPreferences'
import { LegacyPreferences } from './LegacyPreferences'
import { importTimetable } from './WeeklyCourses'

const languageCodes: Record<string, string> = {
  'Language.SIMPLIFIED_CHINESE': 'zh-Hans',
  'Language.TRADITIONAL_CHINESE': 'zh-Hant',
  'Language.ENGLISH': 'en',
  'Language.JAPANESE': 'ja'
}

interface Tag {
  name: string
}

async function importCommunity(source: LegacyPreferences, store: AccountStore): Promise<void> {
  const tokens = source.json<Tokens>('fduhole_token_v3')
  if (!tokens?.access || !tokens.refresh) {
    return
  }
  await CommunitySession.importAccount(tokens)
  const tags = source.json<Tag[]>('hidden_tags')
  const holes = source.json<number[]>('hidden_holes')
  if (tags) {
    await store.write('hiddenTags', tags.map((tag: Tag) => tag.name))
  }
  if (holes) {
    await store.write('hiddenPosts', holes)
  }
  const summary = source.read('ai_summary_enabled')
  if (summary) {
    await store.write('summaries', summary === 'true')
  }
}

export class UpgradeJournal {
  private readonly context: common.UIAbilityContext
  private readonly log: RequestLog
  private readonly journal: AccountStore
  private finished: boolean = true

  constructor(context: common.UIAbilityContext, log: RequestLog) {
    this.context = context
    this.log = log
    this.journal = new AccountStore(context, 'startup', 'import')
  }

  async run(options: AccountStore, network: Network, appearance: WindowAppearance): Promise<void> {
    if (this.journal.read<boolean>('done')) {
      return
    }
    const key = await legacyPreferencesKey()
    if (key) {
      const source = new LegacyPreferences(this.context, key)
      const studentId = source.read('id')
      if (studentId) {
        const store = new AccountStore(this.context, 'school', studentId)
        const graduate = source.read('user_group') === 'UserGroup.FUDAN_POSTGRADUATE_STUDENT'
        await this.step('复旦账号', async () => {
          const password = source.read('password')
          if (password) {
            await FudanSession.importAccount({ studentId, password, name: source.read('name') ?? '', graduate })
          }
        })
        await this.step('首页布局', () => importBoard(source, store))
        await this.step('手动课程', () => importTimetable(source, store, graduate))
      }
      await this.step('旦挞账号', () => importCommunity(source, new AccountStore(this.context, 'community', 'previous')))
      await this.step('网络设置', async () => {
        const host = source.read('proxy')?.split(':')
        if (host && host.length === 2) {
          const proxy = proxyAddress(ProxyMethod.Http, host[0], host[1])
          if (proxy) {
            await network.setProxy(proxy)
          }
        }
        await network.useWebVPN(source.read('use_webvpn') !== 'false')
      })
      await this.step('显示偏好', async () => {
        const preference = source.read('language')
        if (preference) {
          const selected = languages.find((item: AppLanguage) => item.id === languageCodes[preference])
          if (selected) {
            await appearance.setLanguage(selected)
          }
        }
        const mode = source.read('theme_type')
        await appearance.setMode(mode === 'light' ? 1 : mode === 'dark' ? 0 : -1)
        await appearance.useContrast(source.read('accessibility_coloring') === 'true')
        await appearance.useHaptics(source.read('haptic_feedback_enabled') !== 'false')
        await options.write('hideForum', source.read('hide_fduhole') === 'true')
      })
    }
    if (this.finished) {
      await this.journal.write('done', true)
    }
  }

  private async step(name: string, transfer: () => Promise<void>): Promise<void> {
    if (this.journal.read<boolean>(name)) {
      return
    }
    const start = Date.now()
    try {
      await transfer()
      await this.journal.write(name, true)
    } catch {
      this.finished = false
      this.log.record(name, phrase($r('app.string.entry_migration_failed')), start)
    }
  }
}
