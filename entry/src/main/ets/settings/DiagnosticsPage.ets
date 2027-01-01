import { connection } from '@kit.NetworkKit'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { version, RequestEntry, RequestLog } from 'core'
import { Palette, pageTitle } from 'design'

@ComponentV2
export struct DiagnosticsPage {
  @Param @Require log: RequestLog
  @Local private network: ResourceStr = ''

  private readonly scroller: Scroller = new Scroller()

  aboutToAppear(): void {
    this.network = networkName()
  }

  build() {
    HdsNavDestination() {
      Scroll(this.scroller) {
        Column({ space: 10 }) {
          Text($r('app.string.entry_application')).fontSize(14).fontColor(Palette.secondary).margin({ left: 8 })
          Column() {
            this.row($r('app.string.entry_harmony_version'), version)
            Divider().color(Palette.separator).margin({ left: 16, right: 16 })
            this.row($r('app.string.entry_network'), this.network)
          }.backgroundColor(Palette.surface).borderRadius(20)
          Text($r('app.string.entry_recent_requests')).fontSize(14).fontColor(Palette.secondary).margin({ top: 14, left: 8 })
          Column() {
            if (this.log.entries().length === 0) {
              Text($r('app.string.entry_no_requests')).fontColor(Palette.secondary).fontSize(15).padding(18)
            }
            ForEach(this.log.entries(), (entry: RequestEntry, index: number) => {
              if (index > 0) {
                Divider().color(Palette.separator).margin({ left: 16, right: 16 })
              }
              this.row(entry.action, timeText(entry.time), entry.result + '  ' + entry.duration + ' ms')
            })
          }.backgroundColor(Palette.surface).borderRadius(20).width('100%')
        }.alignItems(HorizontalAlign.Start).width('100%').constraintSize({ maxWidth: 600 }).padding(16)
      }
      .clipContent(ContentClipMode.SAFE_AREA).height('100%').width('100%').align(Alignment.Top)
    }
    .bindToScrollable([this.scroller])
    .titleBar(pageTitle({ title: { mainTitle: $r('app.string.entry_diagnostics') } }))
    .backgroundColor(Palette.background)
  }

  @Builder
  private row(label: ResourceStr, value: ResourceStr, detail: string = '') {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(label).fontSize(16).fontColor(Palette.ink)
        if (detail) {
          Text(detail).fontSize(14).fontColor(Palette.secondary)
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Text(value).fontSize(15).fontColor(Palette.secondary)
    }.width('100%').padding(16)
  }
}

function networkName(): Resource {
  if (!connection.hasDefaultNetSync()) {
    return $r('app.string.entry_offline')
  }
  const types = connection.getNetCapabilitiesSync(connection.getDefaultNetSync()).bearerTypes
  if (types.includes(connection.NetBearType.BEARER_WIFI)) {
    return $r('app.string.entry_wifi')
  }
  if (types.includes(connection.NetBearType.BEARER_CELLULAR)) {
    return $r('app.string.entry_mobile')
  }
  return $r('app.string.entry_online')
}

function timeText(timestamp: number): string {
  const date = new Date(timestamp)
  return date.getHours().toString().padStart(2, '0') + ':' + date.getMinutes().toString().padStart(2, '0')
}
