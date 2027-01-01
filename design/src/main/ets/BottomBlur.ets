import { window } from '@kit.ArkUI'

// 从浮栏上沿到屏幕底边连续取样，操作区仍停在手势条上方。
@ComponentV2
export struct BottomBlur {
  @Require @Param barHeight: number
  @Env(SystemProperties.WINDOW_AVOID_AREA) private areas: window.UIEnvWindowAvoidAreaInfoVP

  @Computed
  get bottom(): number {
    return this.areas.keyboard.bottomRect.height ? 0 : this.areas.navigationIndicator.bottomRect.height
  }

  @Computed
  get extent(): number {
    return this.barHeight + 8 + this.bottom
  }

  build() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .linearGradient({ direction: GradientDirection.Bottom, colors: [
          [Color.Transparent, 0], [Color.Black, Math.min(1, 22 / this.extent)], [Color.Black, 1]
        ] })
        .blendMode(BlendMode.DST_IN, BlendApplyType.OFFSCREEN)
        .hitTestBehavior(HitTestMode.None)
    }
    .width('100%').height(this.extent)
    .position({ bottom: -this.bottom })
    .blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
    .backgroundEffect({ radius: 22, color: $r('app.color.dx_bar_glass') })
    .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}
