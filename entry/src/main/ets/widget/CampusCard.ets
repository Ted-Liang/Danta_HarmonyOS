const cardState = new LocalStorage()

@Entry(cardState)
@Component
struct CampusCard {
  @LocalStorageProp('dimension') dimension: number = 2
  @LocalStorageProp('feature') feature: string = ''
  @LocalStorageProp('value') value: string = ''
  @LocalStorageProp('caption') caption: string = ''
  @LocalStorageProp('later') later: string = ''
  @LocalStorageProp('finished') finished: boolean = false

  build() {
    Column({ space: 3 }) {
      Text(this.feature === 'bus' ? $r('app.string.widget_bus') :
        this.feature === 'power' ? $r('app.string.widget_power') : $r('app.string.widget_balance'))
        .fontColor($r('sys.color.ohos_id_color_text_secondary')).fontSize(12).maxLines(1)
      if (this.value) {
        Row({ space: 4 }) {
          Text(this.value).fontColor($r('sys.color.ohos_id_color_text_primary'))
            .fontWeight(FontWeight.Bold).maxLines(1).minFontSize(16).maxFontSize(this.dimension === 1 ? 19 : 30)
          if (this.feature !== 'bus') {
            Text(this.feature === 'power' ? 'kWh' : $r('app.string.widget_yuan')).fontSize(12)
              .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          }
        }.alignItems(VerticalAlign.Bottom).layoutWeight(1)
      } else {
        Text(this.finished ? $r('app.string.widget_bus_end') : $r('app.string.widget_open'))
          .fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('sys.color.ohos_id_color_text_primary_activated'))
          .layoutWeight(1)
      }
      if (this.caption) {
        Text(this.caption).fontSize(11).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }
      if (this.later && this.dimension !== 1) {
        Text(this.later).fontSize(12).maxLines(1).fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.ohos_id_color_text_primary_activated'))
      }
    }.width('100%').height('100%').alignItems(HorizontalAlign.Start)
    .padding({ left: 12, right: 10, top: this.dimension === 1 ? 4 : 12, bottom: this.dimension === 1 ? 4 : 12 }).backgroundColor($r('sys.color.ohos_id_color_background'))
    .onClick(() => postCardAction(this, { action: 'router', abilityName: 'EntryAbility', params: { 'danxi.shortcut': this.feature } }))
  }
}
