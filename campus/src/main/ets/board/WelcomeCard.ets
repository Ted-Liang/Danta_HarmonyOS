import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, Query, readJson } from 'core'
import { LoadNotice, SettingsGroup, SettingsRow } from 'design'
import { dataCenter } from '../StudentPortal'
import { Caption, CardStatus, Metric } from './CardContent'

interface AccessData {
  data: string[][]
}

export interface Access {
  name: string
  permission: string
  status: string
}

function permissionLabel(value: string, denied: Resource): ResourceStr {
  if (value === '是') {
    return $r('app.string.campus_granted')
  }
  return value === '否' ? denied : value
}

export async function readAccess(client: CampusClient): Promise<Access[]> {
  const request = new rcp.Request('https://my.fudan.edu.cn/data_tables/ykt_xx.json', 'POST')
  const result = readJson<AccessData>(await client.query(phrase($r('app.string.campus_access')), request, dataCenter))
  return result.data.map((row: string[]): Access =>
    ({ name: row[1].trim(), permission: row[3].trim(), status: row[2].trim() }))
}

@ComponentV2
export struct WelcomeCard {
  @Require @Param access: Query<Access[]>

  @Computed
  get state(): ResourceStr {
    const flags = new Set<string>()
    this.access.value?.forEach((row: Access) => flags.add(row.permission))
    if (flags.size === 1) {
      return permissionLabel(Array.from(flags)[0], $r('app.string.campus_limited'))
    }
    return $r('app.string.campus_details')
  }

  build() {
    Column() {
      if (this.access.value?.length) {
        Metric({ valueText: this.state, digits: 24 })
        Caption({ text: this.access.value.map((item: Access) => item.name).join('、') })
      } else {
        CardStatus({ loading: this.access.loading, problem: this.access.problem })
      }
    }
  }
}

@ComponentV2
export struct AccessSheet {
  @Require @Param access: Query<Access[]>

  build() {
    Column() {
      if (this.access.value?.length) {
        SettingsGroup() {
          ForEach(this.access.value, (item: Access) => {
            SettingsRow({ label: item.name, description: item.status, arrow: false,
              valueText: permissionLabel(item.permission, $r('app.string.campus_denied')) })
          })
        }
      } else {
        LoadNotice({ loading: this.access.loading, text: this.access.problem || $r('app.string.campus_empty_access'),
          action: this.access.needsVerification ? $r('app.string.campus_verify') : $r('app.string.campus_retry'),
          onPress: () => this.access.retry() })
      }
    }.padding({ left: 16, right: 16, bottom: 28 })
  }
}
