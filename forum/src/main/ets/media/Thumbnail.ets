import { phrase } from 'core'
import { image } from '@kit.ImageKit'
import { Palette } from 'design'
import { Photos } from './Photos'

@ComponentV2
export struct Thumbnail {
  @Require @Param photos: Photos
  @Require @Param link: string
  @Param label: string = phrase($r('app.string.forum_image'))
  @Param small: boolean = false
  @Local private pixels: image.PixelMap | undefined = undefined
  @Local private failed: boolean = false

  build() {
    Stack() {
      if (this.link.startsWith('file://')) {
        Image(this.link).width('100%').height('100%').objectFit(ImageFit.Cover)
      } else if (this.pixels) {
        Image(this.pixels).width('100%').height('100%').objectFit(ImageFit.Cover)
      } else if (this.failed) {
        SymbolGlyph($r('sys.symbol.picture')).fontSize(22).fontColor([Palette.secondary])
      } else {
        LoadingProgress().width(22).height(22).color(Palette.secondary)
      }
    }.backgroundColor(Palette.field).width('100%').aspectRatio(this.small ? 1 : 1.4)
    .borderRadius(this.small ? 8 : 14).clip(true).accessibilityText(this.label)
    .onAppear(() => this.load())
  }

  @Monitor('link')
  private async load(): Promise<void> {
    const link = this.link
    if (link.startsWith('file://')) {
      return
    }
    this.failed = false
    this.pixels = undefined
    try {
      const pixels = await this.photos.preview(link, this.small ? 180 : 1200)
      if (this.link === link) {
        this.pixels = pixels
      }
    } catch {
      this.failed = true
    }
  }
}
