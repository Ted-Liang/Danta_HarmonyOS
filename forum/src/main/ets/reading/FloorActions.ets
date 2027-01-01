import { HdsSnackBar, SnackBarOperationType } from '@kit.UIDesignKit'
import { phrase, failureText } from 'core'
import { Palette } from 'design'
import { ForumPreferences } from '../account/ForumPreferences'
import { brief, Floor } from './Post'
import { copy, Selection } from './TextSelection'
import { Thread } from './Thread'

export class FloorActions {
  private readonly prefs: ForumPreferences
  private readonly thread: Thread
  private readonly ui: UIContext
  private readonly close: () => void

  constructor(prefs: ForumPreferences, thread: Thread, ui: UIContext, close: () => void) {
    this.prefs = prefs
    this.thread = thread
    this.ui = ui
    this.close = close
  }

  copyId(id: string): void {
    copy(this.ui, id, phrase($r('app.string.forum_copied'), id))
  }

  selection(floor: Floor): Selection {
    const text = this.prefs.isBlocked(floor) || floor.fold.length ? this.prefs.preview(floor) : floor.content
    return { author: floor.name, position: this.floorName(floor), text }
  }

  private floorName(floor: Floor): string {
    if (floor.floorId === this.thread.hole.root.floorId) {
      return phrase($r('app.string.forum_root'), this.thread.id)
    }
    return floor.ranking ? phrase($r('app.string.forum_floor'), floor.number) : phrase($r('app.string.forum_original'))
  }

  async mute(floor: Floor): Promise<void> {
    const prefs = this.prefs
    const key = this.thread.id + '@' + floor.name
    const blocked = !prefs.isBlocked(floor)
    try {
      await prefs.block(key, blocked)
      if (blocked) {
        this.undo(phrase($r('app.string.forum_block_done'), floor.name), () => prefs.block(key, false))
      } else {
        this.show(phrase($r('app.string.forum_unblocked')))
      }
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  async hidePost(): Promise<void> {
    const prefs = this.prefs
    const id = this.thread.id
    const hidden = !prefs.hiddenPosts.value.includes(id)
    try {
      await prefs.hidePost(id, hidden)
      if (hidden) {
        this.undo(phrase($r('app.string.forum_hidden'), id), () => prefs.hidePost(id, false))
        this.close()
      } else {
        this.show(phrase($r('app.string.forum_shown')))
      }
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  private undo(message: string, restore: () => Promise<void>): void {
    const ui = this.ui
    const bar = new HdsSnackBar(ui)
    bar.show({}, { content: message }, { operationType: SnackBarOperationType.TEXT_ONLY, content: phrase($r('app.string.forum_undo')),
      onContentClick: () => {
        bar.dismiss()
        restore().catch((error: Error) => ui.getPromptAction().showToast({ message: failureText(error) }))
      } })
  }

  confirmRemoval(floor: Floor): void {
    this.ui.showAlertDialog({
      title: $r('app.string.forum_confirm_delete', this.floorName(floor)), message: brief(floor).slice(0, 70),
      primaryButton: { value: $r('app.string.forum_cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.forum_delete'), fontColor: Palette.negative, action: () => this.remove(floor) }
    })
  }

  private async remove(floor: Floor): Promise<void> {
    try {
      await this.thread.remove(floor)
      if (floor.floorId === this.thread.hole.root.floorId) {
        this.close()
      }
    } catch (error) {
      this.show(failureText(error as Error))
    }
  }

  private show(message: string): void {
    this.ui.getPromptAction().showToast({ message })
  }
}
