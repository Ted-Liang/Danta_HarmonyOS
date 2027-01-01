import { common } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { rcp } from '@kit.RemoteCommunicationKit'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, FailureKind, Query, ServiceFailure, Student } from 'core'
import { LoadNotice, pageTitle, Palette } from 'design'

const address = 'https://ecard.fudan.edu.cn/epay/wxpage/fudan/zfm/qrcode'

async function getCode(account: Student): Promise<string> {
  const response = await account.query(phrase($r('app.string.campus_qr')), new rcp.Request(address))
  const page = response.toString() ?? ''
  const input = page.match(/<input\b[^>]*>/gi)?.find((tag: string) => /\bid=["']myText["']/i.test(tag))
  const code = input?.match(/\bvalue=["']([^"']+)["']/i)?.[1]
  if (code) {
    return code
  }
  if (page.includes('btn-agree-ok')) {
    return ''
  }
  throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_qr_error')))
}

@ComponentV2
export struct PassCode {
  @Require @Param student: Student
  @Event terms: (address: string) => void
  private readonly code = new Query<string>(() => getCode(this.student))
  private readonly scroll = new Scroller()
  private readonly context = this.getUIContext().getHostContext() as common.UIAbilityContext
  private readonly win = this.context.windowStage.getMainWindowSync()
  private original: number = -1
  @Local private active: boolean = false

  private readonly windowChanged = (event: window.WindowEventType): void => {
    if (event === window.WindowEventType.WINDOW_ACTIVE) {
      this.show()
    } else if (event === window.WindowEventType.WINDOW_INACTIVE || event === window.WindowEventType.WINDOW_HIDDEN) {
      this.hide()
    }
  }

  private async show(): Promise<void> {
    this.active = true
    await this.code.refresh()
    if (this.active && this.code.value && !this.code.problem) {
      this.setBrightness(1)
    }
  }

  private hide(): void {
    this.active = false
    this.setBrightness(this.original)
  }

  private setBrightness(value: number): void {
    this.win.setWindowBrightness(value).catch(() => {
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.campus_brightness') })
    })
  }

  build() {
    HdsNavDestination() {
      Scroll(this.scroll) {
        Column({ space: 12 }) {
          if (this.active && this.code.value && !this.code.problem && !this.code.loading) {
            QRCode(this.code.value).width('80%').aspectRatio(1).constraintSize({ maxWidth: 310 })
              .backgroundColor(Color.White).color(Color.Black).padding(12).borderRadius(12)
              .accessibilityText($r('app.string.campus_qr'))
            Text($r('app.string.campus_pass_code')).fontColor(Palette.ink).fontSize(20).fontWeight(FontWeight.Medium)
            Text($r('app.string.campus_fudan')).fontColor(Palette.secondary).fontSize(14)
            Button($r('app.string.campus_refresh'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
              .onClick(() => this.show())
          } else if (this.code.value === '' && !this.code.problem) {
            LoadNotice({ text: $r('app.string.campus_qr_terms'),
              action: $r('app.string.campus_view_terms'), onPress: () => this.terms(address) })
          } else {
            LoadNotice({ loading: this.code.loading, text: this.code.problem,
              action: this.code.needsVerification ? $r('app.string.campus_verify') : $r('app.string.campus_get_again'),
              onPress: () => this.code.needsVerification ? this.code.retry() : this.show() })
          }
        }.backgroundColor(Palette.surface).padding({ top: 28, bottom: 18 }).width('100%')
        .constraintSize({ maxWidth: 440 }).borderRadius(24).margin({ top: 16 })
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%').align(Alignment.Top).padding({ left: 16, right: 16 })
      .contentEndOffset(24)
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_qr') } })).backgroundColor(Palette.background)
    .bindToScrollable([this.scroll])
    .onShown(() => {
      this.original = this.win.getWindowProperties().brightness
      this.win.on('windowEvent', this.windowChanged)
      this.show()
    })
    .onHidden(() => {
      this.win.off('windowEvent', this.windowChanged)
      this.hide()
    })
  }
}
