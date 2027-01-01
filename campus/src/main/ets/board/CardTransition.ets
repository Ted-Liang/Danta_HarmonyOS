import { accessibility } from '@kit.AccessibilityKit'
import { curves } from '@kit.ArkUI'
import { titleInset } from 'design'

interface CardBounds {
  x: number
  y: number
  scale: number
  height: number
}

class CardFrame implements AttributeModifier<CommonAttribute> {
  private readonly bounds?: CardBounds
  private readonly opacity: number

  constructor(bounds: CardBounds | undefined, opacity: number) {
    this.bounds = bounds
    this.opacity = opacity
  }

  applyNormalAttribute(page: CommonAttribute): void {
    // 正文始终按整页宽度排版，纵向裁剪处理不同卡片的长宽比。
    const cell = this.bounds
    const scale = cell?.scale ?? 1
    page.translate({ x: cell?.x ?? 0, y: cell?.y ?? 0 })
      .scale({ x: scale, y: scale, centerX: 0, centerY: 0 })
      .height(cell ? cell.height / scale : '100%').renderFit(RenderFit.TOP_LEFT)
      .borderRadius(cell ? 22 / scale : 0).clip(true).opacity(this.opacity)
  }
}

function origin(ui: UIContext, key: string): CardBounds | undefined {
  const card = ui.getFrameNodeById('campus:' + key)
  const board = ui.getFrameNodeById('campusBoard')
  if (!card || !board) {
    return undefined
  }
  const point = card.getPositionToWindow()
  const offset = board.getPositionToWindow()
  const size = card.getMeasuredSize()
  const top = point.y - offset.y
  const height = ui.px2vp(size.height)
  if (top + height <= titleInset || top >= ui.px2vp(board.getMeasuredSize().height) - 64) {
    return undefined
  }
  return { x: point.x - offset.x, y: top, scale: size.width / board.getMeasuredSize().width, height }
}

@ObservedV2
export class CardTransition {
  @Trace brightness: number = 1
  @Trace private bounds?: CardBounds
  @Trace private opacity: number = 1

  @Computed
  get frame(): CardFrame {
    return new CardFrame(this.bounds, this.opacity)
  }

  prepare(ui: UIContext, key: string): void {
    this.bounds = origin(ui, key)
    this.opacity = this.bounds ? 0 : 1
  }

  animate(ui: UIContext, from: NavContentInfo, to: NavContentInfo,
    operation: NavigationOperation): NavigationAnimatedTransition | undefined {
    const opening = operation === NavigationOperation.PUSH
    const article = opening ? to : from
    const behind = opening ? from : to
    if (behind.index !== -1) {
      return undefined
    }
    const cell = opening ? this.bounds : origin(ui, article.param as string)
    if (!cell || accessibility.isAnimationReduceEnabledSync()) {
      this.bounds = undefined
      this.brightness = 1
      this.opacity = 1
      return undefined
    }

    return {
      transition: (proxy: NavigationTransitionProxy) => {
        ui.animateTo({ duration: 98, delay: opening ? 0 : 205, curve: Curve.EaseOut }, () => {
          this.opacity = opening ? 1 : 0
        })
        ui.animateTo({
          duration: opening ? 390 : 315,
          curve: curves.cubicBezierCurve(0.2, 0, 0.2, 1),
          onFinish: () => proxy.finishTransition()
        }, () => {
          this.bounds = opening ? undefined : cell
          this.brightness = opening ? 0.82 : 1
        })
      },
      onTransitionEnd: (success: boolean) => {
        this.bounds = undefined
        this.opacity = 1
        this.brightness = opening === success ? 0.82 : 1
      }
    }
  }
}
