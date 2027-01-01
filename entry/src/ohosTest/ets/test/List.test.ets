import { url, util } from '@kit.ArkTS'
import { cryptoFramework } from '@kit.CryptoArchitectureKit'
import { communityRouteTest } from './CommunityRoute.test'
import { describe, expect, it } from '@ohos/hypium'
import { ServiceCookies } from 'identity/src/main/ets/fudan/ServiceCookies'
import { encodePassword } from 'identity/src/main/ets/fudan/UnifiedSignIn'

export default function identitySuite() {
  communityRouteTest()
  describe('UnifiedSignIn', () => {
    it('supportsTheCampusKeyAndUtf8', 0, async () => {
      const keys = await cryptoFramework.createAsyKeyGenerator('RSA3072').generateKeyPair()
      const base64 = new util.Base64Helper()
      const spki = base64.encodeToStringSync(keys.pubKey.getEncoded().data)
      const text = '测试 + Hello, 复旦！'
      const encoded = await encodePassword(text, spki)

      const cipher = cryptoFramework.createCipher('RSA3072|PKCS1')
      await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, keys.priKey, null)
      const result = await cipher.doFinal({ data: base64.decodeSync(encoded) })
      expect(util.TextDecoder.create().decodeToString(result.data)).assertEqual(text)
    })

    it('reopensTheSameSessionWithoutSharingItWithAnotherAccount', 0, async () => {
      const service = url.URL.parseURL('https://example.edu/campus/')
      const session = new ServiceCookies().jar
      const other = new ServiceCookies().jar
      try {
        await session.setCookies({ name: 'session', value: 'first', domain: service.hostname, path: '/campus' })
        const restored = new ServiceCookies(session.identifier).jar
        expect((await restored.getCookiesByUrl(service))[0].value).assertEqual('first')
        expect((await other.getCookiesByUrl(service)).length).assertEqual(0)
      } finally {
        await session.deleteCookies()
      }
    })
  })
}
