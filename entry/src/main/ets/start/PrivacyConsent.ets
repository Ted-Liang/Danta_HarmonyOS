import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { AdvancedDialogV2Button, ComponentContent, CustomContentDialogV2, UIContext } from '@kit.ArkUI'
import { Palette } from 'design'

export class PrivacyConsent {
  private readonly store: preferences.Preferences
  private readonly context: common.UIAbilityContext

  constructor(context: common.UIAbilityContext) {
    this.context = context
    this.store = preferences.getPreferencesSync(context, { name: 'startup' })
  }

  get accepted(): boolean {
    return this.store.getSync('termsVersion', 0) === 1
  }

  async show(ui: UIContext, onAccept: () => void): Promise<void> {
    const prompt = ui.getPromptAction()
    const dialog = new ComponentContent(ui, wrapBuilder(consentView), {
      read: (path: string) => {
        const uri = 'https://danta.ruanku.site/' + path + '/'
        this.context.startAbility({
          action: 'ohos.want.action.viewData',
          entities: ['entity.system.browsable'],
          uri
        }).catch(() => prompt.showToast({ message: $r('app.string.entry_use_browser', uri) }))
      },
      decline: () => this.context.terminateSelf(),
      accept: async () => {
        await this.store.put('termsVersion', 1)
        await this.store.flush()
        onAccept()
      }
    } as ConsentActions)
    await prompt.openCustomDialog(dialog, {
      autoCancel: false,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => this.context.terminateSelf(),
      onDidDisappear: () => dialog.dispose()
    })
  }
}

interface ConsentActions {
  read: (path: string) => void
  decline: () => void
  accept: () => void
}

@Builder
function consentView(actions: ConsentActions) {
  ConsentDialog({ actions: actions })
}

@ComponentV2
struct ConsentDialog {
  @Param @Require actions: ConsentActions

  build() {
    CustomContentDialogV2({
      primaryTitle: $r('app.string.entry_welcome'),
      contentBuilder: this.policyLinks,
      buttons: [
        new AdvancedDialogV2Button({ content: $r('app.string.entry_decline'), action: this.actions.decline }),
        new AdvancedDialogV2Button({ content: $r('app.string.entry_accept'), action: this.actions.accept })
      ]
    })
    .width('90%')
    .constraintSize({ maxWidth: 400 })
    .backgroundColor(Palette.surface)
    .borderRadius(28)
    .clip(true)
  }

  @Builder
  private policyLinks() {
    Text() {
      Span($r('app.string.entry_read'))
      Span($r('app.string.entry_terms_link')).fontColor(Palette.accent).onClick(() => this.actions.read('terms'))
      Span($r('app.string.entry_and'))
      Span($r('app.string.entry_privacy_link')).fontColor(Palette.accent).onClick(() => this.actions.read('privacy'))
      Span($r('app.string.entry_about_privacy'))
    }.fontSize(16).lineHeight(24).fontColor(Palette.ink).width('100%')
  }
}
