import { phrase } from 'core'
import { common } from '@kit.AbilityKit'
import { Palette, sheet } from 'design'
import { ForumPreferences } from '../account/ForumPreferences'
import { nameColor } from '../feed/TopicChip'
import { Gallery, Photos } from '../media/Photos'
import { sticker } from '../media/Stickers'
import { Thumbnail } from '../media/Thumbnail'
import { Formula, typeset } from './Formula'
import { copy } from './TextSelection'
import { Floor, Location } from './Post'
import { Kind, Paragraph, paragraphs, Part, Picture } from './PostText'

@ComponentV2
export struct PostBody {
  @Param @Require text: string
  @Param floor: Floor | undefined = undefined
  @Param @Require prefs: ForumPreferences
  @Param @Require photos: Photos
  @Event open: (location: Location) => void
  @Event photo: (gallery: Gallery) => void
  @Local private enlarged: Part | undefined = undefined

  @Computed
  get rows(): Paragraph[] {
    return paragraphs(this.text, this.floor?.mention ?? [])
  }

  build() {
    Column({ space: 10 }) {
      ForEach(this.rows, (row: Paragraph) => {
        if (row instanceof Floor) {
          this.quote(row)
        } else if (row instanceof Picture) {
          if (this.prefs.showImages.value) {
            Thumbnail({ photos: this.photos, link: row.link, label: row.label }).onClick(() => this.openGallery(row))
          } else {
            Text($r('app.string.forum_open_photo')).fontSize(16).fontColor(Palette.accent).onClick(() => this.openGallery(row))
          }
        } else {
          Text() {
            ForEach(row, (part: Part) => {
              if (part.kind === Kind.Text) {
                Span(part.text)
              } else if (part.kind === Kind.Sticker) {
                ImageSpan(sticker(part.link)).width(48).height(48).objectFit(ImageFit.Contain)
                  .verticalAlign(ImageSpanAlignment.CENTER).accessibilityText(part.text || phrase($r('app.string.forum_sticker_name')))
                  .onClick(() => this.enlarged = part)
              } else if (part.kind === Kind.Formula || part.kind === Kind.DisplayFormula) {
                this.math(part, typeset(part.text, this.getUIContext(), this.floor?.ranking ? 16 : 17))
              } else {
                Span(part.text).fontColor(Palette.accent).onClick(() => this.follow(part))
              }
            })
          }.fontSize(this.floor?.ranking ? 16 : 17).lineHeight(this.floor?.ranking ? 24 : 26)
          .textAlign(row[0].kind === Kind.DisplayFormula ? TextAlign.Center : TextAlign.Start)
          .fontColor(Palette.ink).copyOption(CopyOptions.LocalDevice).width('100%')
        }
      }, (row: Paragraph, index: number) => index + ':' + (row instanceof Floor ? row.floorId : JSON.stringify(row)))
    }.alignItems(HorizontalAlign.Start).width('100%')
    .bindSheet(this.enlarged !== undefined, this.preview, sheet(this.enlarged?.kind === Kind.Sticker ?
      $r('app.string.forum_sticker_name') : $r('app.string.forum_formula'), () => this.enlarged = undefined,
      SheetSize.FIT_CONTENT))
  }

  @Builder
  private math(part: Part, formula: Formula | undefined) {
    if (formula) {
      ImageSpan(formula.pixels).width(Math.min(300, formula.width))
        .height(formula.height * Math.min(1, 300 / formula.width)).verticalAlign(ImageSpanAlignment.CENTER)
        .accessibilityText(part.text).onClick(() => this.enlarged = part)
    } else {
      Span(part.text).fontFamily('monospace').onClick(() => this.enlarged = part)
    }
  }

  @Builder
  private preview() {
    if (this.enlarged) {
      if (this.enlarged.kind === Kind.Sticker) {
        Image(sticker(this.enlarged.link)).height(164).objectFit(ImageFit.Contain).width('100%').margin({ bottom: 32 })
      } else {
        this.expression(this.enlarged.text, typeset(this.enlarged.text, this.getUIContext(), 24))
      }
    }
  }

  @Builder
  private expression(source: string, formula: Formula | undefined) {
    Column({ space: 16 }) {
      if (formula) {
        Scroll() {
          Image(formula.pixels).width(formula.width).height(formula.height)
        }.scrollable(ScrollDirection.Horizontal).width('100%')
      }
      Text(source).fontFamily('monospace').fontSize(15).fontColor(Palette.ink).copyOption(CopyOptions.LocalDevice)
      Button($r('app.string.forum_copy')).fontColor(Palette.accent).backgroundColor(Palette.surface)
        .onClick(() => copy(this.getUIContext(), source, phrase($r('app.string.forum_did_copy'))))
    }.padding({ left: 16, right: 16, bottom: 32, top: 12 }).width('100%')
  }

  @Builder
  private quote(item: Floor) {
    Column({ space: 5 }) {
      Row({ space: 8 }) {
        Text(item.name).fontSize(15).fontWeight(FontWeight.Bold).fontColor(nameColor(item.name))
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
        Text(item.holeId === this.floor?.holeId ? item.number + 'F' : '#' + item.holeId)
          .fontSize(12).fontColor(Palette.secondary)
      }
      Text(this.prefs.preview(item)).fontSize(14).lineHeight(21).fontColor(Palette.ink)
        .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
    }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .borderRadius(13).backgroundColor($r('app.color.quote_background'))
    .onClick(() => this.open({ id: item.holeId, floor: item.floorId }))
  }

  private openGallery(selected: Picture): void {
    const photos = this.rows.filter((row: Paragraph) => row instanceof Picture) as Picture[]
    this.photo({ links: photos.map((item: Picture) => item.link), start: photos.indexOf(selected) })
  }

  private follow(part: Part): void {
    if (part.kind === Kind.Link) {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      context.openLink(part.link).catch(() =>
        this.getUIContext().getPromptAction().showToast({ message: $r('app.string.forum_link_error') }))
    } else if (part.kind === Kind.Hole) {
      this.open({ id: Number(part.link) })
    } else {
      this.open({ id: 0, floor: Number(part.link) })
    }
  }
}
