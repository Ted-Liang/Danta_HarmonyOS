import { HdsNavDestination } from '@kit.UIDesignKit'
import { failureText, Network, VerificationRequired } from 'core'
import { ActionButton, Palette, pageTitle } from 'design'
import { AccountField } from '../AccountField'
import { campusEmail, CommunitySession, CommunitySignIn } from './CommunitySession'
import { openLink, Registration } from './Registration'

enum Step {
  Login,
  Email,
  Create,
  Rules,
  Code
}

@ComponentV2
export struct CommunityLogin {
  @Require @Param network: Network
  @Param studentId: string = ''
  @Event signedIn: (account: CommunitySession) => void
  @Event diagnose: () => void
  @Local private step: Step = Step.Login
  @Local private challenge?: VerificationRequired
  @Local private email: string = ''
  @Local private password: string = ''
  @Local private code: string = ''
  @Local private agreed: boolean = false
  @Local private pending: boolean = false
  @Local private error: ResourceStr = ''
  private readonly signIn: CommunitySignIn = new CommunitySignIn(this.network)

  private readonly scroller: Scroller = new Scroller()

  aboutToAppear(): void {
    this.email = campusEmail(this.studentId)
  }

  aboutToDisappear(): void {
    this.signIn.close()
  }

  @Computed
  get titleText(): Resource {
    if (this.step === Step.Code) {
      return $r('app.string.identity_email_check')
    }
    return this.step === Step.Login ? $r('app.string.identity_account') : $r('app.string.identity_create')
  }

  @Computed
  get action(): Resource {
    if (this.challenge) {
      return $r('app.string.identity_verify')
    }
    switch (this.step) {
      case Step.Login:
        return $r('app.string.identity_sign_in')
      case Step.Rules:
        return $r('app.string.identity_get_code')
      case Step.Code:
        return $r('app.string.identity_register')
      default:
        return $r('app.string.identity_next')
    }
  }

  @Computed
  get ready(): boolean {
    switch (this.step) {
      case Step.Login:
        return this.email.trim().length > 0 && this.password.length > 0
      case Step.Email:
        return this.email.trim().length > 0
      case Step.Rules:
        return this.agreed
      case Step.Code:
        return this.code.length > 0
      default:
        return this.password.length > 0
    }
  }

  build() {
    HdsNavDestination() {
      Scroll(this.scroller) {
        Column({ space: 18 }) {
          if (this.step === Step.Rules) {
            Registration({ accepted: this.agreed, agree: (value: boolean) => this.agreed = value })
          } else if (this.step === Step.Code) {
            Text($r('app.string.identity_code_sent', this.email)).fontColor(Palette.secondary).fontSize(14)
            Column() {
              AccountField({
                label: $r('app.string.identity_code'), text: this.code, kind: InputType.Number, initialFocus: true,
                update: (text: string) => this.code = text, submit: () => this.advance()
              })
            }.borderRadius(20).backgroundColor(Palette.surface)
          } else {
            this.emailAndPassword()
          }
          if (this.error) {
            Text(this.error).fontColor(Palette.negative).fontSize(14).margin({ left: 8, right: 8 })
          }
          ActionButton({
            label: this.action,
            active: this.ready,
            pending: this.pending,
            onPress: () => this.advance()
          })
          if (this.step === Step.Login) {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              Button($r('app.string.identity_join'), { buttonStyle: ButtonStyleMode.TEXTUAL })
                .fontSize(15).padding({ left: 8, right: 8 }).fontColor(Palette.accent).onClick(() => this.switchForm(Step.Email))
              Button($r('app.string.identity_forgot'), { buttonStyle: ButtonStyleMode.TEXTUAL })
                .fontSize(15).padding({ left: 8, right: 8 }).fontColor(Palette.accent)
                .onClick(() => openLink(this.getUIContext(), 'https://auth.fduhole.com/register?type=forget_password'))
              Button($r('app.string.identity_trouble'), { buttonStyle: ButtonStyleMode.TEXTUAL })
                .fontSize(15).padding({ left: 8, right: 8 }).fontColor(Palette.accent).onClick(() => this.diagnose())
            }.width('100%').enabled(!this.pending)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .padding(16)
        .alignItems(HorizontalAlign.Start)
      }
      .clipContent(ContentClipMode.SAFE_AREA).height('100%').width('100%').align(Alignment.Top)
    }
    .bindToScrollable([this.scroller])
    .titleBar(pageTitle({ title: { mainTitle: this.titleText } }))
    .backgroundColor(Palette.background)
    .onBackPressed(() => this.previous())
  }

  @Builder
  private emailAndPassword() {
    Column() {
      AccountField({
        label: $r('app.string.identity_email'), text: this.email, kind: InputType.Email,
        locked: this.step === Step.Create, initialFocus: !this.email, next: this.step === Step.Login,
        update: (text: string) => this.email = text, submit: () => {
          if (this.step === Step.Email) {
            this.advance()
          }
        }
      })
      if (this.step !== Step.Email) {
        Divider().color(Palette.separator).margin({ left: 16, right: 16 })
        AccountField({
          label: this.step === Step.Create ? $r('app.string.identity_choose_password') : $r('app.string.identity_password'),
          text: this.password, kind: InputType.Password, initialFocus: !!this.email,
          update: (text: string) => this.password = text, submit: () => this.advance()
        })
      }
    }.borderRadius(20).backgroundColor(Palette.surface)
  }

  private async advance(): Promise<void> {
    if (this.pending || !this.ready) {
      return
    }
    this.pending = true
    this.error = ''
    try {
      if (this.challenge) {
        const challenge = this.challenge
        if (!await challenge.verify()) {
          return
        }
        this.challenge = undefined
      }
      if (this.step === Step.Login || this.step === Step.Email) {
        this.email = this.email.trim()
        if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(this.email)) {
          this.error = $r('app.string.identity_complete_email')
          return
        }
      }
      switch (this.step) {
        case Step.Login:
          this.signedIn(await this.signIn.signIn(this.email, this.password))
          break
        case Step.Email:
          if (await this.signIn.registered(this.email)) {
            this.switchForm(Step.Login)
            this.error = $r('app.string.identity_email_taken')
          } else {
            this.step = Step.Create
          }
          break
        case Step.Create:
          this.step = Step.Rules
          break
        case Step.Rules:
          await this.signIn.sendCode(this.email)
          this.step = Step.Code
          break
        case Step.Code:
          this.signedIn(await this.signIn.signIn(this.email, this.password, this.code))
      }
    } catch (error) {
      if (error instanceof VerificationRequired) {
        this.challenge = error
        this.error = $r('app.string.identity_vpn_needed')
      } else {
        this.error = failureText(error as Error)
      }
    } finally {
      this.pending = false
    }
  }

  private switchForm(step: Step): void {
    this.password = ''
    this.agreed = false
    this.challenge = undefined
    this.error = ''
    this.step = step
  }

  private previous(): boolean {
    this.error = ''
    this.challenge = undefined
    switch (this.step) {
      case Step.Login:
        return false
      case Step.Email:
        this.switchForm(Step.Login)
        break
      case Step.Code:
        this.code = ''
        this.step = Step.Rules
        break
      case Step.Rules:
        this.step = Step.Create
        break
      default:
        this.switchForm(Step.Email)
    }
    return true
  }
}
