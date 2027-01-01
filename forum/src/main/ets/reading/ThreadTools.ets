import { phrase, failureText } from 'core'
import { Palette } from 'design'
import { Favorites, HoleCollection } from '../collection/HoleCollection'
import { Subscriptions } from '../collection/Subscriptions'
import { Hole } from './Post'

@ComponentV2
export struct ThreadTools {
  @Param @Require hole: Hole
  @Param @Require favorites: Favorites
  @Param @Require subscriptions: Subscriptions
  @Param draft: string = ''
  @Event write: () => void

  build() {
    Column() {
      if (this.subscriptions.pending.has(this.hole.holeId) && !this.subscriptions.has(this.hole.holeId)) {
        Row() {
          Text(this.subscriptions.pending.get(this.hole.holeId)).fontColor(Palette.secondary).fontSize(14).layoutWeight(1)
          Button($r('app.string.forum_follow_again'), { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(Palette.accent)
            .enabled(!this.subscriptions.busy.has(this.hole.holeId))
            .onClick(() => this.notify(this.subscriptions.retry(this.hole)))
        }.width('100%')
      }
      this.actions()
    }.width('100%').padding({ left: 16, right: 16, bottom: 8, top: 7 })
  }

  @Builder
  private actions() {
    Row({ space: 12 }) {
      if (this.hole.locked || this.hole.deleted) {
        Text(this.hole.locked ? $r('app.string.forum_locked') : $r('app.string.forum_removed'))
          .fontSize(15).fontColor(Palette.secondary).layoutWeight(1)
      } else {
        Button({ type: ButtonType.Capsule }) {
          Row({ space: 8 }) {
            SymbolGlyph($r('sys.symbol.pencil_line')).fontSize(19).fontColor([Palette.secondary])
            Text(this.draft ? $r('app.string.forum_draft', this.draft) : $r('app.string.forum_write'))
              .fontSize(16).fontColor(Palette.secondary)
              .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }.width('100%').padding({ left: 14, right: 12 })
        }.height(43).layoutWeight(1).backgroundColor(Palette.field).onClick(() => this.write())
      }
      this.favoriteButton()
      this.subscribeButton()
    }.width('100%')
  }

  @Builder
  private favoriteButton() {
    CollectionIcon({
      collection: this.favorites, count: this.hole.favoriteCount, holeId: this.hole.holeId,
      icon: this.favorites.has(this.hole.holeId) ? $r('sys.symbol.star_fill') : $r('sys.symbol.star'),
      onPress: () => this.notify(this.favorites.star(this.hole))
    })
  }

  @Builder
  private subscribeButton() {
    CollectionIcon({
      collection: this.subscriptions, count: this.hole.subscriptionCount, holeId: this.hole.holeId,
      icon: this.subscriptions.has(this.hole.holeId) ? $r('sys.symbol.bell_fill') : $r('sys.symbol.bell'),
      onPress: () => this.notify(this.subscriptions.subscribe(this.hole))
    })
  }

  private async notify(action: Promise<Resource>): Promise<void> {
    const prompt = this.getUIContext().getPromptAction()
    try {
      prompt.showToast({ message: await action })
    } catch (error) {
      prompt.showToast({ message: failureText(error as Error) })
    }
  }
}

@ComponentV2
struct CollectionIcon {
  @Param @Require holeId: number
  @Param @Require collection: HoleCollection
  @Param @Require count: number | undefined
  @Param @Require icon: Resource
  @Event onPress: () => void

  @Computed
  get chosen(): boolean {
    return this.collection.has(this.holeId)
  }

  @Computed
  get pending(): boolean {
    return this.collection.busy.has(this.holeId)
  }

  build() {
    Column({ space: 1 }) {
      if (this.pending) {
        LoadingProgress().width(23).height(23).color(Palette.accent)
      } else {
        SymbolGlyph(this.icon).fontSize(23).fontColor([this.chosen ? Palette.accent : Palette.ink])
      }
      Text(this.count === undefined ? this.collection.label : String(this.count)).fontSize(12)
        .fontColor(this.chosen ? Palette.accent : Palette.secondary)
    }.constraintSize({ minWidth: 42, minHeight: 44 }).justifyContent(FlexAlign.Center)
    .accessibilityText((this.chosen ?
      phrase($r('app.string.forum_cancel_action'), this.collection.label) : this.collection.label) +
      (this.count === undefined ? '' : ' ' + phrase($r('app.string.forum_people'), this.count)))
    .enabled(!this.pending).onClick(this.onPress)
  }
}
