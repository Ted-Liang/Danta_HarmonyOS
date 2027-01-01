import { Network, proxyAddress, ProxyAddress, ProxyMethod } from 'core'
import { ActionButton, Palette, SettingsGroup, SettingsRow } from 'design'

@ComponentV2
export struct NetworkSettings {
  @Param @Require network: Network
  @Event done: () => void
  @Local private method: ProxyMethod = ProxyMethod.Direct
  @Local private host: string = ''
  @Local private port: string = ''

  aboutToAppear(): void {
    const address = this.network.proxy.value
    this.method = address.method
    this.host = address.host
    this.port = address.port ? address.port.toString() : ''
  }

  @Computed
  get address(): ProxyAddress | undefined {
    return proxyAddress(this.method, this.host, this.port)
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 16 }) {
          SettingsGroup() {
            ForEach([ProxyMethod.Direct, ProxyMethod.Http, ProxyMethod.Socks], (option: ProxyMethod) => {
              SettingsRow({ label: option === ProxyMethod.Direct ? $r('app.string.entry_direct') : option, chosen: this.method === option,
                onPress: () => this.method = option })
            })
          }
          if (this.method !== ProxyMethod.Direct) {
            SettingsGroup({ label: $r('app.string.entry_server') }) {
              this.field($r('app.string.entry_address'), this.host, $r('app.string.entry_host'), InputType.Normal, (text: string) => this.host = text)
              this.field($r('app.string.entry_port'), this.port, '1 – 65535', InputType.Number, (text: string) => this.port = text)
            }
          }
        }.width('100%')
      }.align(Alignment.Top).layoutWeight(1)
      ActionButton({ label: $r('app.string.entry_done'), active: !!this.address, onPress: () => this.save() })
        .margin({ top: 12 })
    }.height('100%').padding({ left: 16, right: 16, bottom: 24 })
  }

  @Builder
  private field(label: ResourceStr, value: string, hint: ResourceStr, kind: InputType, update: (text: string) => void) {
    ListItem() {
      Row({ space: 16 }) {
        Text(label).fontSize(16).fontColor(Palette.ink)
        TextInput({ text: value, placeholder: hint }).type(kind).textAlign(TextAlign.End)
          .fontColor(Palette.ink).backgroundColor(Color.Transparent).padding(0).layoutWeight(1).onChange(update)
      }.padding({ left: 16, right: 16 }).constraintSize({ minHeight: 56 })
    }
  }

  private async save(): Promise<void> {
    if (this.address) {
      try {
        await this.network.setProxy(this.address)
        this.done()
      } catch {
        this.getUIContext().getPromptAction().showToast({ message: $r('app.string.entry_proxy_save_failed') })
      }
    }
  }
}
