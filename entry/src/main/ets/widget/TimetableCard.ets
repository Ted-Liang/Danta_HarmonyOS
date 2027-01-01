const state = new LocalStorage()

interface CourseLine {
  name: string
  time: string
  room: string
}

@Entry(state)
@Component
struct TimetableCard {
  @LocalStorageProp('dimension') dimension: number = 2
  @LocalStorageProp('date') date: string = ''
  @LocalStorageProp('lessons') lessons: CourseLine[] = []
  @LocalStorageProp('hasAgenda') hasAgenda: boolean = false

  build() {
    Column({ space: 6 }) {
      Row() {
        Text($r('app.string.widget_heading')).fontSize(13).fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Blank()
        Text(this.date).fontSize(10).fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }.width('100%')
      if (this.lessons.length === 0) {
        Text(this.hasAgenda ? $r('app.string.entry_no_lessons') : $r('app.string.entry_sync_lessons'))
          .fontSize(13).fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .textAlign(TextAlign.Center).layoutWeight(1)
      } else {
        ForEach(this.lessons.slice(0, this.dimension === 1 ? 1 : this.dimension === 2 ? 2 : 3), (item: CourseLine) => {
          Row({ space: 6 }) {
            Text(item.time).fontSize(14).fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.ohos_id_color_text_primary_activated'))
            Column({ space: 2 }) {
              Text(item.name).fontSize(14).fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.ohos_id_color_text_primary'))
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              if (item.room && this.dimension !== 1) {
                Text(item.room).fontSize(12).fontColor($r('sys.color.ohos_id_color_text_secondary'))
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }
            }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          }.width('100%').layoutWeight(1)
        })
      }
    }.width('100%').height('100%').padding(this.dimension === 1 ? 6 : 12).backgroundColor($r('sys.color.ohos_id_color_background'))
    .onClick(() => postCardAction(this, { action: 'router', abilityName: 'EntryAbility', params: { 'danxi.shortcut': 'timetable' } }))
  }
}
