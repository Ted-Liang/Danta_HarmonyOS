import { phrase } from 'core'
import { pasteboard } from '@kit.BasicServicesKit'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { Palette, pageTitle, TitleActions } from 'design'

export interface Selection {
  author: string
  position: string
  text: string
}

export async function copy(ui: UIContext, content: string, message: string): Promise<void> {
  try {
    const text = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, content)
    await pasteboard.getSystemPasteboard().setData(text)
    ui.getPromptAction().showToast({ message })
  } catch (error) {
    ui.getPromptAction().showToast({ message: $r('app.string.forum_copy_error') })
  }
}

@ComponentV2
export struct TextSelection {
  @Param @Require source: Selection
  @Local private selected: string = ''
  private readonly scroll = new Scroller()

  build() {
    HdsNavDestination() {
      Scroll(this.scroll) {
        Column({ space: 14 }) {
          Row({ space: 8 }) {
            Text(this.source.author).fontColor(Palette.ink).fontSize(15).fontWeight(FontWeight.Medium)
            Text(this.source.position).fontColor(Palette.secondary).fontSize(14)
          }
          Text(this.source.text).fontSize(18).lineHeight(29).fontColor(Palette.ink)
            .copyOption(CopyOptions.LocalDevice).textSelectable(TextSelectableMode.SELECTABLE_FOCUSABLE)
            .onTextSelectionChange((start: number, end: number) => this.selected = this.source.text.slice(start, end))
        }.alignItems(HorizontalAlign.Start).width('100%').padding({ left: 18, right: 18, top: 10, bottom: 36 })
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%').align(Alignment.TopStart)
    }
    .titleBar(pageTitle({
      title: { mainTitle: $r('app.string.forum_select') }, stackBuilder: () => { this.actions() }
    }, Palette.surface))
    .bindToScrollable([this.scroll]).backgroundColor(Palette.surface)
  }

  @Builder
  private actions() {
    TitleActions() {
      Button(this.selected ? $r('app.string.forum_copy') : $r('app.string.forum_copy_all'),
        { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor(Palette.accent).fontSize(16)
        .onClick(() => copy(this.getUIContext(), this.selected || this.source.text, phrase($r('app.string.forum_did_copy'))))
    }
  }
}
