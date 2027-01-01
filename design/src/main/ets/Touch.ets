import { vibrator } from '@kit.SensorServiceKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

@ObservedV2
class TouchFeedback {
  @Trace enabled: boolean = true

  async lift(): Promise<void> {
    if (!this.enabled || !canIUse('SystemCapability.Sensors.Vibrator')) {
      return
    }
    const effectId = vibrator.HapticFeedback.EFFECT_SOFT
    try {
      if (vibrator.isSupportEffectSync(effectId)) {
        await vibrator.startVibration({ type: 'preset', effectId }, { usage: 'touch' })
      }
    } catch {
      hilog.warn(0, 'Touch', '系统未执行触觉反馈')
    }
  }
}

export const touch = new TouchFeedback()
