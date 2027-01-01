import { describe, expect, it } from '@ohos/hypium'
import { matchesHost } from '../main/ets/fudan/ServiceCookies'

export default function identityTest() {
  describe('CampusSession', () => {
    it('keepsHostCookiesSeparateDuringVerification', 0, () => {
      expect(matchesHost('id.fudan.edu.cn', 'id.fudan.edu.cn')).assertTrue()
      expect(matchesHost('id.fudan.edu.cn', 'ehall.fudan.edu.cn')).assertFalse()
      expect(matchesHost('id.fudan.edu.cn', 'a.id.fudan.edu.cn')).assertFalse()
    })

    it('sharesDomainCookiesWithTheMatchingService', 0, () => {
      expect(matchesHost('.fudan.edu.cn', 'ehall.fudan.edu.cn')).assertTrue()
      expect(matchesHost('.fudan.edu.cn', 'fudan.edu.cn')).assertTrue()
      expect(matchesHost('.fudan.edu.cn', 'otherfudan.edu.cn')).assertFalse()
    })
  })
}
