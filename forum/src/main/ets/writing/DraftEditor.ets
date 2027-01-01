import { Palette } from 'design'
import { sticker, stickers } from '../media/Stickers'

// 插入的表情在 getSpans 中以原始资源 URI 返回。照片须经上传后才有可分享的地址。
const markup = new Map<string, string>(stickers.map((id: string): [string, string] =>
  ['resource://RAWFILE/stickers/' + id + '.webp', '![](' + id + ')']))

function markdown(span: RichEditorSpan): string | undefined {
  const uri = (span as RichEditorImageSpanResult).valueResourceStr
  return typeof uri === 'string' ? markup.get(uri) : (span as RichEditorTextSpanResult).value
}

// 编辑器把一张表情当作一个字符。光标和选区都沿用这个坐标，只有保存时才还原茶楼标记。
export class DraftEditor {
  readonly input = new RichEditorController()
  private readonly style: RichEditorTextStyle
  private save?: (text: string) => void

  constructor(size: number) {
    this.style = { fontSize: size, fontColor: Palette.ink }
  }

  open(text: string, save: (text: string) => void, cursor?: number): void {
    this.save = undefined
    this.input.setTypingStyle(this.style)
    let length = 0
    for (const part of text.split(/(!\[\]\((?:dx|danxi)_\w+\))/g)) {
      if (part) {
        length += this.write(part, length)
      }
    }
    this.input.setCaretOffset(Math.min(cursor ?? length, length))
    this.save = save
  }

  insert(value: string): void {
    const range = this.input.getSelection().selection
    const start = range[0]
    if (start !== range[1]) {
      this.input.deleteSpans({ start, end: range[1] })
    }
    const length = this.write(value, start)
    this.input.setCaretOffset(start + length)
  }

  private write(value: string, offset: number): number {
    const id = value.startsWith('![](') ? value.slice(4, -1).replace(/^danxi_/, 'dx_') : ''
    if (stickers.includes(id)) {
      this.input.addImageSpan(sticker(id), {
        offset, imageStyle: { size: [38, 38], objectFit: ImageFit.Contain, verticalAlign: ImageSpanAlignment.CENTER }
      })
      return 1
    }
    this.input.addTextSpan(value, { offset, style: this.style })
    return value.length
  }

  accept(change: RichEditorChangeValue, ui: UIContext): boolean {
    if (change.replacedImageSpans.some((image: RichEditorImageSpanResult) => !markdown(image))) {
      ui.getPromptAction().showToast({ message: $r('app.string.forum_paste_photo') })
      return false
    }
    return true
  }

  changed(): void {
    this.save?.(this.input.getSpans().map(markdown).join(''))
  }
}
