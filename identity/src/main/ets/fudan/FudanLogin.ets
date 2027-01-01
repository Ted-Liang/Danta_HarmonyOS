import { HdsNavDestination } from '@kit.UIDesignKit'
import { failureText, Network } from 'core'
import { ActionButton, Palette, pageTitle } from 'design'
import { AccountField } from '../AccountField'
import { FudanSession } from './FudanSession'
import { Verify } from './Verification'

@ComponentV2
export struct FudanLogin {
  @Require @Param graduate: boolean
  @Require @Param network: Network
  @Require @Param verify: Verify
  @Event signedIn: (session: FudanSession) => void
  @Local private studentId: string = ''
  @Local private password: string = ''
  @Local private error: string = ''
  @Local private pending: boolean = false
  private readonly scroller = new Scroller()

  @Computed
  get ready(): boolean {
    return this.studentId.trim().length > 0 && this.password.length > 0
  }

  build() {
    HdsNavDestination() {
      Scroll(this.scroller) {
        Column() {
          Column() {
            AccountField({
              label: $r('app.string.identity_student_id'), text: this.studentId, next: true, initialFocus: true,
              update: (value: string) => this.studentId = value
            })
            Divider().margin({ left: 16, right: 16 }).color(Palette.separator)
            AccountField({
              label: $r('app.string.identity_password'), text: this.password, kind: InputType.Password,
              update: (value: string) => this.password = value, submit: () => this.login()
            })
          }.borderRadius(20).backgroundColor(Palette.surface)
          Text(this.error || $r('app.string.identity_uis_tip'))
            .fontSize(14).fontColor(this.error ? Palette.negative : Palette.secondary)
            .margin({ left: 8, right: 8, top: 10, bottom: 22 })
          ActionButton({ label: $r('app.string.identity_sign_in'),
            active: this.ready, pending: this.pending, onPress: () => this.login() })
        }.alignItems(HorizontalAlign.Start).width('100%').constraintSize({ maxWidth: 520 }).padding(16)
      }
      .clipContent(ContentClipMode.SAFE_AREA).width('100%').height('100%').align(Alignment.Top)
    }
    .bindToScrollable([this.scroller])
    .titleBar(pageTitle({ title: { mainTitle: this.graduate ?
      $r('app.string.identity_graduate') : $r('app.string.identity_undergraduate') } }))
    .backgroundColor(Palette.background)
  }

  private async login(): Promise<void> {
    if (!this.ready || this.pending) {
      return
    }
    this.error = ''
    this.pending = true
    try {
      const school = await FudanSession.signIn(this.studentId.trim(), this.password, this.graduate, this.network, this.verify)
      this.signedIn(school)
    } catch (error) {
      this.error = failureText(error as Error)
    } finally {
      this.pending = false
    }
  }
}
