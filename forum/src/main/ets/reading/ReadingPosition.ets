import { failureText } from 'core'
import { FrameCallback } from '@kit.ArkUI'
import { Thread } from './Thread'
import { Floor } from './Post'

@ObservedV2
export class ReadingPosition {
  readonly list = new ListScroller()
  @Trace author: string = ''
  @Trace pastRoot: boolean = false
  @Trace highlight?: number
  @Trace bookmark?: Floor
  current?: Floor

  filter(rows: Floor[]): Floor[] {
    return this.author ? rows.filter((item: Floor) => item.name === this.author) : rows
  }

  record(rows: Floor[]): void {
    const index = this.list.getItemIndex(16, 2)
    this.pastRoot = index > 0
    this.current = index > 0 ? rows[Math.max(0, index - 2)] : undefined
    if (this.bookmark && this.current === this.bookmark) {
      this.bookmark = undefined
    }
  }

  returnToPost(): void {
    this.bookmark = this.current
    this.list.scrollEdge(Edge.Top)
  }

  async locate(thread: Thread, id: number, ui: UIContext): Promise<void> {
    if (thread.hole.root.floorId === id) {
      this.returnToPost()
      return
    }
    try {
      this.show(thread, await thread.read(id), ui)
    } catch (error) {
      ui.getPromptAction().showToast({ message: failureText(error as Error) })
    }
  }

  show(thread: Thread, floor: Floor, ui: UIContext): void {
    if (this.author && this.author !== floor.name) {
      this.author = ''
    }
    const index = this.filter(thread.replies).indexOf(floor)
    // 主帖和回复标题占两项。等新窗口完成布局再定位，原楼号只用来显示。
    ui.postFrameCallback(new ReadAt(() => {
      this.list.scrollToIndex(index + 2, false, ScrollAlign.START)
      this.current = floor
      this.pastRoot = true
      this.highlight = floor.floorId
      ui.animateTo({ delay: 740, duration: 760 }, () => this.highlight = undefined)
    }))
  }
}

class ReadAt extends FrameCallback {
  private readonly scroll: () => void

  constructor(scroll: () => void) {
    super()
    this.scroll = scroll
  }

  onFrame(): void {
    this.scroll()
  }
}
