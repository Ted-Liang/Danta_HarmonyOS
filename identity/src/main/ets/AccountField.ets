import { Palette, textOf } from 'design'

@ComponentV2
export struct AccountField {
  @Require @Param label: Resource
  @Require @Param text: string
  @Param kind: InputType = InputType.Normal
  @Param locked: boolean = false
  @Param next: boolean = false
  @Param initialFocus: boolean = false
  @Event update: (value: string) => void
  @Event submit: () => void

  build() {
    Row({ space: 12 }) {
      Text(this.label).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
      if (this.locked) {
        Text(this.text)
          .fontSize(16)
          .fontColor(Palette.secondary)
          .textAlign(TextAlign.End)
          .layoutWeight(1)
      } else {
        TextInput({ text: this.text, placeholder: $r('app.string.identity_enter', textOf(this.getUIContext(), this.label)) })
          .type(this.kind)
          .backgroundColor(Color.Transparent)
          .fontSize(16)
          .fontColor(Palette.ink)
          .textAlign(TextAlign.End)
          .padding(0)
          .layoutWeight(1)
          .defaultFocus(this.initialFocus)
          .enterKeyType(this.next ? EnterKeyType.Next : EnterKeyType.Done)
          .accessibilityText(this.label)
          .onChange(this.update)
          .onSubmit(() => this.submit())
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 58 })
    .padding({ left: 16, right: 16, top: 5, bottom: 5 })
  }
}
