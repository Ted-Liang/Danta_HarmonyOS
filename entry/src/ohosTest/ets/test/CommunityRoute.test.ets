import { rcp } from '@kit.RemoteCommunicationKit'
import { abilityDelegatorRegistry } from '@kit.TestKit'
import { describe, expect, it } from '@ohos/hypium'
import { ticketUrl } from 'identity/src/main/ets/fudan/UnifiedSignIn'
import { campusEmail, isRegistered } from 'identity/src/main/ets/community/CommunitySession'
import { AccountStore, CampusClient, FailureKind, Network, Query, ServiceFailure, VerificationRequired } from 'core'

class Campus implements CampusClient {
  async query(action: string, request: rcp.Request): Promise<rcp.Response> {
    const check = request.url.pathname.endsWith('/verify/email')
    return { request, statusCode: check ? 400 : 200, headers: {}, toString: () => null,
      toJSON: () => JSON.parse('{"registered":true}') }
  }
}

class CampusNetwork extends Network {
  checks: number = 0
  protected async checkDirect(): Promise<boolean> {
    this.checks++
    return true
  }
}

export function communityRouteTest() {
  describe('CommunityRoute', () => {
    it('followsAnExistingSignInWithSpacedFormAttributes', 0, () => {
      const html = '<form id = "logon" method = "post" action="https://ehall.fudan.edu.cn/?a=1&amp;b=2">' +
        '<input value="service-ticket" id="ticket"></form>'
      expect(ticketUrl(html)).assertEqual('https://ehall.fudan.edu.cn/?a=1&b=2&ticket=service-ticket')
      expect(ticketUrl('<form id="login"></form>')).assertUndefined()
    })

    it('suggestsTheSchoolEmailForEachIntake', 0, () => {
      expect(campusEmail('')).assertEqual('')
      expect(campusEmail('2000')).assertEqual('2000@fudan.edu.cn')
      expect(campusEmail('2100')).assertEqual('2100@m.fudan.edu.cn')
    })

    it('keepsTheLastPageUntilTheReaderCompletesVerification', 0, async () => {
      let attempts = 0
      let prompts = 0
      const challenge = new VerificationRequired('验证校园身份', async () => ++prompts === 2)
      const page = new Query<number>(async () => {
        if (++attempts === 1) {
          throw challenge
        }
        return 2
      }, 1)
      await page.refresh()
      expect(prompts).assertEqual(0)
      expect(page.problem).assertEqual(challenge.message)
      expect(page.needsVerification).assertTrue()
      expect(page.needsLogin).assertFalse()
      await page.retry()
      expect(page.value).assertEqual(1)
      expect(attempts).assertEqual(1)
      await page.retry()
      expect(page.value).assertEqual(2)
      expect(page.failure).assertUndefined()
    })

    it('usesTheEmailRouteForReviewsButDoesNotResendWrites', 0, async () => {
      const campus = new Campus()
      const context = abilityDelegatorRegistry.getAbilityDelegator().getAppContext().getApplicationContext()
      const network = new CampusNetwork(new AccountStore(context, 'routeTest', 'user'), () => campus)
      const lookup = new rcp.Request('https://auth.fduhole.com/api/verify/email?check=true&email=a%40example.edu')
      const review = new rcp.Request('https://danke.fduhole.com/api/courses')
      const post = new rcp.Request('https://forum.fduhole.com/api/holes', 'POST')

      const offline = new ServiceFailure(FailureKind.Connection, '连接中断')
      let attempts = 0
      const direct = async (): Promise<rcp.Response> => {
        attempts++
        throw offline
      }

      const retried = await network.send('邮箱', lookup, direct)
      expect(retried.request.url.search).assertEqual(lookup.url.search)
      expect(retried.statusCode).assertEqual(400)
      expect(isRegistered(retried)).assertTrue()
      const login = new rcp.Request('https://auth.fduhole.com/api/login', 'POST')
      expect((await network.send('登录', login, direct)).request.url.hostname).assertEqual('webvpn.fudan.edu.cn')
      expect((await network.send('评教', review, direct)).request.url.hostname).assertEqual('webvpn.fudan.edu.cn')
      expect(attempts).assertEqual(1)
      expect(network.checks).assertEqual(1)

      network.resetRoutes()
      let failure: Error | undefined
      try {
        await network.send('发帖', post, direct)
      } catch (error) {
        failure = error as Error
      }
      expect(failure === offline).assertTrue()
      expect(network.checks).assertEqual(2)
      expect(attempts).assertEqual(2)
    })
  })
}
