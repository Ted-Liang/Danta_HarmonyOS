import { HdsNavDestination } from '@kit.UIDesignKit'
import { phrase, failureText } from 'core'
import { ActionButton, LoadNotice, pageTitle, Palette, SettingsGroup, SettingsRow, sheet } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { Division } from '../feed/Divisions'
import { Location, relativeTime, Tag } from '../reading/Post'
import { TagPicker, TagUse } from '../search/TagPicker'
import { Decision, Detail, RulingKind, HoleChange, Moderation, Revision, rulingTitles } from './Moderation'
import { DecisionForm } from './DecisionForm'
import { Reports, Subject } from './Reports'

enum EditSheet {
  History = 'history',
  Boards = 'boards',
  Tags = 'tags'
}

const editTitles: Record<string, Resource> = {
  'history': $r('app.string.forum_revisions'), 'boards': $r('app.string.forum_board'),
  'tags': $r('app.string.forum_post_tags')
}

@ComponentV2
export struct ModerationPage {
  @Param @Require account: ForumAccount
  @Param @Require reports: Reports
  @Param @Require subject: Subject
  @Event open: (location: Location) => void
  @Event close: () => void
  private readonly task = new Moderation(this.account.posts, this.subject, this.reports)
  private readonly scroll = new Scroller()
  @Local private panel?: EditSheet | RulingKind
  @Local private revision?: Revision
  @Local private saving: boolean = false
  @Local private tagIssue: string = ''

  aboutToAppear(): void {
    this.task.detail.refresh()
  }

  build() {
    HdsNavDestination() {
      if (this.task.detail.value) {
        this.page(this.task.detail.value)
      } else {
        LoadNotice({ text: this.task.detail.problem, loading: this.task.detail.loading,
          action: $r('app.string.forum_retry'), onPress: () => this.task.detail.refresh() })
      }
    }.titleBar(pageTitle({ title: { mainTitle: this.subject.report ?
      $r('app.string.forum_report_details') : $r('app.string.forum_manage') } }))
    .backgroundColor(Palette.background).bindToScrollable([this.scroll])
    .bindSheet(!!this.panel, this.editor, sheet(this.panel ? editTitles[this.panel] ?? rulingTitles[this.panel] : '', () => this.dismiss(),
      this.panel === EditSheet.History || this.panel === EditSheet.Tags ? SheetSize.LARGE : SheetSize.FIT_CONTENT))
  }

  @Computed
  get floorTitle(): string {
    const rank = this.task.detail.value?.floor.ranking
    return '#' + this.subject.holeId + (rank === 0 ?
      '  ' + phrase($r('app.string.forum_original')) : rank ? '  ' + (rank + 1) + 'F' : '　##' + this.subject.floorId)
  }

  @Builder
  private page(detail: Detail) {
    Column() {
      Scroll(this.scroll) {
        Column({ space: 16 }) {
          SettingsGroup() {
            ListItem() {
              Column({ space: 8 }) {
                Text(this.floorTitle).fontSize(15).fontColor(Palette.secondary)
                Text(detail.floor.content || $r('app.string.forum_missing')).fontSize(16).lineHeight(24).fontColor(Palette.ink)
                  .maxLines(6).textOverflow({ overflow: TextOverflow.Ellipsis })
              }.alignItems(HorizontalAlign.Start).width('100%').padding(16)
            }
            SettingsRow({ label: $r('app.string.forum_context'), icon: $r('sys.symbol.message'),
              onPress: () => this.open({ id: this.subject.holeId, floor: this.subject.floorId }) })
          }
          if (this.subject.report) {
            this.note($r('app.string.forum_report_reason'), this.subject.report.reason)
            if (this.subject.report.dealt) {
              this.note(phrase($r('app.string.forum_resolved')), this.subject.report.result)
            }
          }
          if (this.task.detail.problem) {
            LoadNotice({ text: this.task.detail.problem, action: $r('app.string.forum_refresh'),
              onPress: () => this.task.detail.refresh() })
          } else {
            this.controls(detail)
          }
          if (this.subject.report && !this.subject.report.dealt) {
            SettingsGroup({ label: $r('app.string.forum_reporter') }) {
              SettingsRow({ label: $r('app.string.forum_report_permission'), onPress: () => this.panel = RulingKind.Reporter })
            }
          }
        }.width('100%').padding({ left: 16, right: 16, bottom: 22 })
      }
      .clipContent(ContentClipMode.SAFE_AREA).layoutWeight(1).width('100%').align(Alignment.Top)
      if (this.subject.report && !this.subject.report.dealt) {
        ActionButton({ label: $r('app.string.forum_outcome'), onPress: () => this.panel = RulingKind.Answer })
          .padding({ left: 16, right: 16, top: 6, bottom: 12 })
      }
    }.width('100%').height('100%').enabled(!this.saving)
  }

  @Builder
  private note(label: ResourceStr, value: string) {
    SettingsGroup({ label }) {
      ListItem() {
        Text(value).fontSize(16).lineHeight(24).fontColor(Palette.ink).padding(16)
      }
    }
  }

  @Builder
  private controls(detail: Detail) {
    SettingsGroup({ label: $r('app.string.forum_this_floor') }) {
      if (detail.floor.deleted) {
        SettingsRow({ label: $r('app.string.forum_mod_restore'),
          valueText: $r('app.string.forum_taken_down'), onPress: () => this.history() })
      } else {
        SettingsRow({ label: $r('app.string.forum_mod_remove'), negative: true, onPress: () => this.panel = RulingKind.Delete })
      }
      SettingsRow({ label: $r('app.string.forum_revisions'), onPress: () => this.history() })
      SettingsRow({ label: $r('app.string.forum_speak'), onPress: () => this.panel = RulingKind.Speaker })
      SettingsRow({ label: $r('app.string.forum_mod_badge'),
        valueText: detail.floor.badge, onPress: () => this.panel = RulingKind.Badge })
    }
    SettingsGroup({ label: $r('app.string.forum_whole') }) {
      SettingsRow({ label: detail.hole.locked ? phrase($r('app.string.forum_unlock')) : phrase($r('app.string.forum_lock')),
        arrow: false,
        onPress: () => this.confirm(detail.hole.locked ?
          phrase($r('app.string.forum_unlock')) : phrase($r('app.string.forum_lock')),
          detail.hole.locked ?
            phrase($r('app.string.forum_unlock_tip')) : phrase($r('app.string.forum_lock_tip')), { lock: !detail.hole.locked }) })
      SettingsRow({ label: detail.hole.frozen ? phrase($r('app.string.forum_thaw')) : phrase($r('app.string.forum_freeze')),
        arrow: false,
        onPress: () => this.confirm(detail.hole.frozen ?
          phrase($r('app.string.forum_thaw')) : phrase($r('app.string.forum_freeze')),
          detail.hole.frozen ? phrase($r('app.string.forum_thaw_tip')) : phrase($r('app.string.forum_freeze_tip')),
          { frozen: !detail.hole.frozen }) })
      SettingsRow({ label: detail.hole.hidden ? phrase($r('app.string.forum_unhide')) : phrase($r('app.string.forum_hide')),
        arrow: false, negative: !detail.hole.hidden,
        onPress: () => this.confirm(detail.hole.hidden ?
          phrase($r('app.string.forum_unhide')) : phrase($r('app.string.forum_hide')),
          detail.hole.hidden ?
            phrase($r('app.string.forum_show_tip')) : phrase($r('app.string.forum_hide_tip')), { hidden: !detail.hole.hidden }) })
      SettingsRow({ label: $r('app.string.forum_board'), valueText: this.account.divisions.name(detail.hole.divisionId),
        onPress: () => this.panel = EditSheet.Boards })
      SettingsRow({ label: $r('app.string.forum_tag'), valueText: this.names.join('、'), onPress: () => this.tags() })
    }
  }

  @Computed
  get names(): string[] {
    return this.task.detail.value?.hole.tags.map((tag: Tag) => tag.name) ?? []
  }

  @Builder
  private editor() {
    if (this.panel === EditSheet.History) {
      this.revisions()
    } else if (this.panel === EditSheet.Boards) {
      Column() {
        SettingsGroup() {
          ForEach(this.account.divisions.items, (board: Division) => {
            SettingsRow({ label: this.account.divisions.name(board.divisionId),
              chosen: board.divisionId === this.task.detail.value?.hole.divisionId,
              onPress: () => this.commit(() => this.task.change({ division_id: board.divisionId })) })
          })
        }
      }.width('100%').padding({ left: 16, right: 16, bottom: 20 }).enabled(!this.saving)
    } else if (this.panel === EditSheet.Tags) {
      if (this.tagIssue) {
        LoadNotice({ text: this.tagIssue, action: $r('app.string.forum_retry'), onPress: () => this.tags() })
      } else {
        TagPicker({ account: this.account, selected: this.names, use: TagUse.Moderate,
          commit: (names: string[]) => this.changeTags(names) }).enabled(!this.saving)
      }
    } else if (this.panel) {
      DecisionForm({ mode: this.panel as RulingKind, revision: this.revision, numberText: this.floorTitle,
        excerpt: this.task.detail.value?.floor.content ?? '', submit: (decision: Decision) => this.decide(decision) })
    }
  }

  @Builder
  private revisions() {
    List({ space: 10 }) {
      if (!this.task.history.value?.length) {
        ListItem() {
          LoadNotice({ text: this.task.history.problem || $r('app.string.forum_no_revisions'), loading: this.task.history.loading,
            action: this.task.history.problem ? $r('app.string.forum_retry') : '', onPress: () => this.history() })
        }
      }
      ForEach(this.task.history.value ?? [], (row: Revision) => {
        ListItem() {
          Column({ space: 8 }) {
            Text(relativeTime(row.time_created) + '  ' + row.reason).fontSize(14).fontColor(Palette.secondary)
            Text(row.content).fontSize(16).lineHeight(24).fontColor(Palette.ink)
            if (row.content) {
              Button($r('app.string.forum_restore_version'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
                .onClick(() => {
                  this.revision = row
                  this.panel = RulingKind.Restore
                })
            }
          }.padding(16).alignItems(HorizontalAlign.Start).width('100%').backgroundColor(Palette.surface).borderRadius(20)
        }
      }, (row: Revision) => String(row.id))
    }.padding({ left: 16, right: 16 }).contentEndOffset(24)
  }

  private history(): void {
    this.panel = EditSheet.History
    this.task.history.refresh()
  }

  private async tags(): Promise<void> {
    this.panel = EditSheet.Tags
    this.tagIssue = ''
    try {
      await this.account.catalogTags()
    } catch (error) {
      this.tagIssue = failureText(error as Error)
    }
  }

  private changeTags(names: string[]): void {
    if (!names.length) {
      this.show(phrase($r('app.string.forum_one_tag')))
      return
    }
    const tags = names.map((name: string): Tag => ({ name }))
    this.commit(() => this.task.change({ tags }))
  }

  private confirm(label: string, message: string, change: HoleChange): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.forum_confirm', label), message: this.floorTitle + '\n' + message,
      primaryButton: { value: $r('app.string.forum_cancel'), action: () => {} },
      secondaryButton: { value: label, action: () => this.commit(() => this.task.change(change)) }
    })
  }

  private async decide(decision: Decision): Promise<void> {
    await this.commit(() => this.task.apply(decision), decision.form === RulingKind.Answer)
  }

  private async commit(change: () => Promise<void>, answered: boolean = false): Promise<void> {
    this.saving = true
    try {
      await change()
      this.dismiss()
      if (answered) {
        this.show(phrase($r('app.string.forum_resolved')))
        this.close()
      } else {
        this.show(phrase($r('app.string.forum_saved')))
        await this.task.detail.refresh()
      }
    } catch (error) {
      this.show(failureText(error as Error))
    } finally {
      this.saving = false
    }
  }

  private dismiss(): void {
    this.panel = undefined
    this.revision = undefined
  }

  private show(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message })
  }
}
