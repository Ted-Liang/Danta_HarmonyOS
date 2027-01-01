import { Palette } from 'design'

@ComponentV2
export struct DeliveryNotice {
  @Require @Param message: string
  @Param lookup: ResourceStr = ''
  @Param unconfirmed: boolean = false
  @Event check: () => void
  @Event resume: () => void

  build() {
    if (this.message) {
      Column() {
        Text(this.message).fontSize(14).fontColor(Palette.negative).width('100%')
        if (this.unconfirmed) {
          Row() {
            if (this.lookup) {
              Button(this.lookup, { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
                .onClick(this.check)
            }
            Button($r('app.string.forum_continue'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
              .onClick(this.resume)
          }
        }
      }.width('100%').alignItems(HorizontalAlign.Start).padding({ top: 6, bottom: 4 })
    }
  }
}
