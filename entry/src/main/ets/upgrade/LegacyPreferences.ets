import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { util } from '@kit.ArkTS'
import { cryptoFramework } from '@kit.CryptoArchitectureKit'

// 与 Flutter 的 LegacyAESEncryptor 互读。键名和值都按原文件格式处理。
export class LegacyPreferences {
  private readonly prefs: preferences.Preferences
  private readonly key: cryptoFramework.SymKey
  private readonly iv: cryptoFramework.IvParamsSpec
  private readonly base64 = new util.Base64Helper()
  private readonly utf8 = new util.TextEncoder()

  constructor(context: common.Context, bytes: Uint8Array) {
    this.prefs = preferences.getPreferencesSync(context, { name: 'FlutterSharedPreferences' })
    this.key = cryptoFramework.createSymKeyGenerator('AES128').convertKeySync({ data: bytes })
    this.iv = { algName: 'IvParamsSpec', iv: { data: bytes } }
  }

  private convert(mode: cryptoFramework.CryptoMode, bytes: Uint8Array): Uint8Array {
    const cipher = cryptoFramework.createCipher('AES128|CBC|PKCS7')
    cipher.initSync(mode, this.key, this.iv)
    return cipher.doFinalSync({ data: bytes }).data
  }

  read(key: string): string | undefined {
    const field = this.convert(cryptoFramework.CryptoMode.ENCRYPT_MODE, this.utf8.encodeInto(key))
    const text = this.prefs.getSync('flutter.' + this.base64.encodeToStringSync(field), '') as string
    if (!text) {
      return undefined
    }
    const value = this.convert(cryptoFramework.CryptoMode.DECRYPT_MODE, this.base64.decodeSync(text))
    return util.TextDecoder.create().decodeToString(value)
  }

  json<T>(key: string): T | undefined {
    const value = this.read(key)
    return value ? JSON.parse(value) as T : undefined
  }
}
