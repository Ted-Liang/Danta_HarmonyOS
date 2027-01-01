import { phrase } from 'core'
import { asset } from '@kit.AssetStoreKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { util } from '@kit.ArkTS'

export enum Identity {
  School = 'fudan',
  Community = 'community'
}

async function readSecret(alias: Uint8Array): Promise<Uint8Array | undefined> {
  const query: asset.AssetMap = new Map()
  query.set(asset.Tag.ALIAS, alias)
  query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL)
  try {
    const items = await asset.query(query)
    return items[0].get(asset.Tag.SECRET) as Uint8Array
  } catch (error) {
    if ((error as BusinessError).code === asset.ErrorCode.NOT_FOUND) {
      return undefined
    }
    throw new Error(phrase($r('app.string.identity_credentials')))
  }
}

export function legacyPreferencesKey(): Promise<Uint8Array | undefined> {
  return readSecret(new util.TextEncoder().encodeInto('XSharedPreferences_cipher'))
}

export class Credentials<T> {
  private readonly alias: Uint8Array

  constructor(identity: Identity) {
    this.alias = new util.TextEncoder().encodeInto(identity)
  }

  async read(): Promise<T | undefined> {
    const data = await readSecret(this.alias)
    return data ? JSON.parse(util.TextDecoder.create().decodeToString(data)) as T : undefined
  }

  async save(value: T): Promise<void> {
    const entry = this.byAlias()
    entry.set(asset.Tag.SECRET, new util.TextEncoder().encodeInto(JSON.stringify(value)))
    entry.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_UNLOCKED)
    entry.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE)
    await asset.add(entry)
  }

  async forget(): Promise<void> {
    await asset.remove(this.byAlias())
  }

  private byAlias(): asset.AssetMap {
    const query: asset.AssetMap = new Map()
    query.set(asset.Tag.ALIAS, this.alias)
    return query
  }
}
