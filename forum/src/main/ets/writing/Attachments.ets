import { IconButton, Palette } from 'design'
import { Gallery } from '../media/Photos'
import { Attachment, DraftImages } from './DraftImages'

@ComponentV2
export struct Attachments {
  @Param @Require images: DraftImages
  @Event view: (gallery: Gallery) => void

  build() {
    List({ space: 10 }) {
      ForEach(this.images.items, (photo: Attachment) => {
        ListItem() {
          Stack({ alignContent: Alignment.TopEnd }) {
            Image(photo.uri).width(96).height(96).borderRadius(14).objectFit(ImageFit.Cover)
              .onClick(() => this.view(this.images.view(photo)))
            if (photo.pending) {
              LoadingProgress().width(32).height(32).color(Palette.accent).margin(32)
            } else if (!photo.link) {
              Button($r('app.string.forum_retry_upload')).fontSize(13).height(30).padding({ left: 12, right: 12 })
                .backgroundColor(Palette.accent).fontColor(Palette.onAccent)
                .accessibilityDescription(photo.error).margin({ top: 56, right: 10 })
                .onClick(() => this.images.upload(photo))
            }
            IconButton({ icon: $r('sys.symbol.xmark'), label: $r('app.string.forum_remove_image'),
              onPress: () => this.images.remove(photo) })
              .scale({ x: 0.7, y: 0.7 })
          }
        }
      }, (item: Attachment) => item.uri)
      .onMove((from: number, to: number) => this.images.move(from, to))
    }.width('100%').height(96).listDirection(Axis.Horizontal).scrollBar(BarState.Off)
  }
}
