@ComponentV2
export struct Watermark {
  @Require @Param user?: number

  build() {
    Column() {
      ForEach([0, 1, 2, 3, 4, 5], (row: number) => {
        Row() {
          ForEach([0, 1, 2], (column: number) => {
            Text(this.user?.toString() ?? '').fontSize(18).fontColor($r('sys.color.font_primary'))
              .opacity(0.035).rotate({ angle: -28 }).textAlign(TextAlign.Center).layoutWeight(1)
          })
        }.width('100%').layoutWeight(1)
      })
    }.height('100%').width('100%').hitTestBehavior(HitTestMode.BLOCK_DESCENDANTS).accessibilityLevel('no-hide-descendants')
  }
}
