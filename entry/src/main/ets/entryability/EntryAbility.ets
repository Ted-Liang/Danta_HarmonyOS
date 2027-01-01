import { UIAbility, Want } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { push } from '../platform/PushRegistration'
import { entryLink } from '../navigation/EntryLink'

export default class EntryAbility extends UIAbility {
  onCreate(want: Want): void {
    push.listen(this)
    entryLink.receive(want)
  }

  onDestroy(): void {
    push.stop()
  }

  onNewWant(want: Want): void {
    entryLink.receive(want)
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    stage.loadContent('pages/Index')
  }
}
