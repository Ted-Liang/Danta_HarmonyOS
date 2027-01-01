import { common, UIAbility } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { deviceInfo } from '@kit.BasicServicesKit'
import { notificationManager } from '@kit.NotificationKit'
import { pushService } from '@kit.PushKit'
import { phrase, AccountStore, AuthorizedClient, RequestLog } from 'core'
import { DANXI_HARMONY_PUSH_SERVICE as service } from 'BuildProfile'

const endpoint = '/users/push-tokens'

interface PushDevice {
  device_id: string
  service?: string
  token?: string
}

interface Registration {
  client: AuthorizedClient
  options: AccountStore
  log: RequestLog
}

@ObservedV2
class PushRegistration {
  @Trace allowed: boolean = false
  private account?: Registration
  private token: string = ''
  private pending: Promise<void> = Promise.resolve()
  private readonly changed = () => this.refresh()

  listen(ability: UIAbility): void {
    if (service) {
      pushService.on('tokenUpdate', ability, this.changed)
    }
  }

  stop(): void {
    if (service) {
      pushService.off('tokenUpdate', this.changed)
    }
    this.account = undefined
    this.token = ''
  }

  connect(client: AuthorizedClient, options: AccountStore, log: RequestLog): void {
    this.account = { client, options, log }
    this.refresh()
  }

  async settings(context: common.UIAbilityContext): Promise<void> {
    if (deviceInfo.apiAvailable('26.0.0')) {
      await notificationManager.openNotificationSettingsWithResult(context)
    } else {
      await notificationManager.openNotificationSettings(context)
    }
    this.refresh()
  }

  refresh(): void {
    this.allowed = notificationManager.isNotificationEnabledSync()
    const account = this.account
    if (!service || !account) {
      return
    }
    const start = Date.now()
    this.pending = this.pending.then(async () => {
      if (account !== this.account) {
        return
      }
      if (this.allowed) {
        await this.register(account)
      } else {
        await this.unregister(account)
      }
    }).catch(() => account.log.record(phrase($r('app.string.entry_notification')), phrase($r('app.string.entry_sync_failed')), start))
  }

  // 退出时先等正在写入的登记完成，用原账号撤回，再释放登录凭证。
  async disconnect(): Promise<void> {
    const account = this.account
    this.account = undefined
    if (service && account) {
      await this.pending
      await this.unregister(account)
    }
  }

  private async register(account: Registration): Promise<void> {
    const token = await pushService.getToken()
    if (token === this.token) {
      return
    }
    let device = account.options.read<string>('pushDevice')
    if (!device) {
      device = util.generateRandomUUID()
      await account.options.write('pushDevice', device)
    }
    await account.client.commit(phrase($r('app.string.entry_register_push')), 'PATCH', endpoint + '/_webvpn', { service, device_id: device, token } as PushDevice)
    this.token = token
  }

  private async unregister(account: Registration): Promise<void> {
    const device = account.options.read<string>('pushDevice')
    if (device) {
      this.token = ''
      const start = Date.now()
      await pushService.deleteToken()
        .catch(() => account.log.record(phrase($r('app.string.entry_unregister_token')), phrase($r('app.string.entry_system_failed')), start))
      await account.client.commit(phrase($r('app.string.entry_unregister_push')), 'DELETE', endpoint, { device_id: device } as PushDevice)
        .catch(() => account.log.record(phrase($r('app.string.entry_unregister_push')), phrase($r('app.string.entry_server_failed')), start))
      await account.options.remove('pushDevice')
    }
  }
}

export const push = new PushRegistration()
