import { AccountRecords } from './AccountRecords'
import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'

export class AccountStore {
  private readonly store: preferences.Preferences
  private readonly owner: string

  private readonly context: common.Context
  private readonly service: string
  private saved?: AccountRecords

  constructor(context: common.Context, service: string, account: string) {
    this.context = context
    this.service = service
    this.store = preferences.getPreferencesSync(context, { name: service })
    this.owner = account + '/'
  }

  get records(): AccountRecords {
    this.saved = this.saved ?? new AccountRecords(this.context, this.service, this.owner)
    return this.saved
  }

  read<T>(key: string): T | undefined {
    const text = this.store.getSync(this.owner + key, '') as string
    return text ? JSON.parse(text) as T : undefined
  }

  async write<T>(key: string, value: T): Promise<void> {
    await this.store.put(this.owner + key, JSON.stringify(value))
    await this.store.flush()
  }

  async remove(key: string): Promise<void> {
    await this.store.delete(this.owner + key)
    await this.store.flush()
  }
}

@ObservedV2
export class Preference<T> {
  @Trace value: T
  private readonly store: AccountStore
  private readonly key: string

  constructor(store: AccountStore, key: string, initial: T) {
    this.store = store
    this.key = key
    this.value = store.read<T>(key) ?? initial
  }

  async set(value: T): Promise<void> {
    await this.store.write(this.key, value)
    this.value = value
  }
}
