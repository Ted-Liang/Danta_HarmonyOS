import { phrase } from 'core'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { IconButton, LoadNotice, Palette, TitleActions } from 'design'
import { Gallery, Photos, Picture } from '../media/Photos'
import { Thumbnail } from '../media/Thumbnail'
import { Slide } from '../media/Slide'
import { Zoom } from '../media/Zoom'

@ComponentV2
export struct ImageViewer {
  @Param @Require gallery: Gallery
  @Param @Require photos: Photos
  @Event share: (picture: Picture) => Promise<void>
  @Event save: (picture: Picture) => Promise<void>
  @Local private index: number = 0
  @Local private slide: Slide = new Slide(this.gallery.links[this.gallery.start])
  private readonly zoom = new Zoom()
  private readonly thumbs = new Scroller()
  private readonly pages = new SwiperController()

  aboutToAppear(): void {
    this.index = this.gallery.start
    this.load()
  }

  aboutToDisappear(): void {
    this.slide.close()
  }

  build() {
    HdsNavDestination() {
      Column({ space: 10 }) {
        Swiper(this.pages) {
          ForEach(this.gallery.links, (link: string, index: number) => {
            Stack() {
              if (index === this.index && this.slide.picture) {
                this.preview(this.slide.picture)
              } else if (index === this.index && !this.slide.loading) {
                LoadNotice({ text: $r('app.string.forum_photo_error'),
                  action: $r('app.string.forum_retry'), onPress: () => this.load() })
              } else {
                Thumbnail({ photos: this.photos, link }).width('100%')
              }
            }.width('100%').height('100%').clip(true)
          })
        }.loop(false).indicator(false).index(this.index).disableSwipe(this.zoom.scale > 1)
        .width('100%').layoutWeight(1)
        .onSizeChange((_, area) => {
          this.zoom.width = Number(area.width)
          this.zoom.height = Number(area.height)
          this.zoom.reset()
        })
        .onChange((index: number) => {
          if (index !== this.index) {
            this.slide.close()
            this.slide = new Slide(this.gallery.links[index])
            this.index = index
            this.thumbs.scrollToIndex(index, true, ScrollAlign.CENTER)
            this.load()
          }
        })
        if (this.gallery.links.length > 1) {
          this.navigator()
        }
        Row({ space: 14 }) {
          if (this.slide.loading) {
            LoadingProgress().width(24).height(24).color(Palette.accent)
          } else if (this.slide.picture) {
            if (this.slide.hasOriginal) {
              Button($r('app.string.forum_view_original')).fontColor(Palette.accent).backgroundColor(Palette.tint)
                .onClick(() => this.load(true))
            }
            SaveButton({ icon: SaveIconStyle.LINES, text: SaveDescription.SAVE_IMAGE, buttonType: ButtonType.Capsule })
              .backgroundColor(Palette.accent).fontColor(Palette.onAccent).iconColor(Palette.onAccent)
              .fontSize(15).iconSize(18).padding({ left: 16, right: 16, top: 10, bottom: 10 })
              .onClick((_event, result: SaveButtonOnClickResult) => {
                if (result === SaveButtonOnClickResult.SUCCESS && this.slide.picture) {
                  this.save(this.slide.picture).then(() => this.show(phrase($r('app.string.forum_saved_photo'))))
                    .catch(() => this.show(phrase($r('app.string.forum_photo_failure'))))
                }
              })
            IconButton({ icon: $r('sys.symbol.share'),
              label: $r('app.string.forum_share_photo'), onPress: () => this.shareCurrent() })
          }
        }.height(48)
      }.width('100%').height('100%').padding({ bottom: 18 })
    }.titleBar({ content: {
      title: { mainTitle: (this.index + 1) + ' / ' + this.gallery.links.length },
      stackBuilder: () => { this.tools() }
    }, avoidLayoutSafeArea: true, enableComponentSafeArea: true }).backgroundColor(Palette.background)
  }

  @Builder
  private tools() {
    TitleActions() {
      IconButton({ icon: this.zoom.scale > 1 ? $r('sys.symbol.arrow_down_right_and_arrow_up_left') :
        $r('sys.symbol.arrow_up_left_and_arrow_down_right'),
          label: this.zoom.scale > 1 ? $r('app.string.forum_reset_zoom') : $r('app.string.forum_zoom'),
        onPress: () => {
          if (this.slide.picture) {
            this.zoom.toggle(this.slide.picture)
          }
        } })
    }
  }

  @Builder
  private preview(picture: Picture) {
    Image(this.slide.picture?.uri).objectFit(ImageFit.Contain).width('100%').height('100%')
      .scale({ x: this.zoom.scale, y: this.zoom.scale }).translate({ x: this.zoom.x, y: this.zoom.y })
      .draggable(false)
      .gesture(GestureGroup(GestureMode.Exclusive,
        PinchGesture().onActionStart(() => this.zoom.begin())
          .onActionUpdate((event: GestureEvent) =>
            this.zoom.pinch(picture, event.scale, event.pinchCenterX, event.pinchCenterY)),
        TapGesture({ count: 2 }).onAction((event: GestureEvent) => {
          const finger = event.fingerList[0]
          this.zoom.toggle(picture, finger.localX, finger.localY)
        })
      ))
      .onGestureJudgeBegin((gesture: GestureInfo) => {
        if (gesture.type === GestureControl.GestureType.PAN_GESTURE && this.zoom.scale === 1) {
          return GestureJudgeResult.REJECT
        }
        return GestureJudgeResult.CONTINUE
      })
      .parallelGesture(PanGesture().onActionStart(() => this.zoom.begin())
        .onActionUpdate((event: GestureEvent) => this.zoom.pan(picture, event.offsetX, event.offsetY)))
  }

  @Builder
  private navigator() {
    Row({ space: 4 }) {
      IconButton({ icon: $r('sys.symbol.chevron_left'), label: $r('app.string.forum_prev'), plain: true,
        onPress: (): void => { this.pages.showPrevious() } }).enabled(this.index > 0).opacity(this.index > 0 ? 1 : 0.3)
      List({ space: 8, scroller: this.thumbs, initialIndex: this.index }) {
        ForEach(this.gallery.links, (link: string, index: number) => {
          ListItem() {
            Thumbnail({ photos: this.photos, link, small: true }).width(48)
              .border({ color: index === this.index ? Palette.accent : Color.Transparent, width: 2, radius: 10 })
              .onClick(() => this.pages.changeIndex(index, false))
          }
        })
      }.listDirection(Axis.Horizontal).layoutWeight(1).height(52).scrollBar(BarState.Off)
      IconButton({ icon: $r('sys.symbol.chevron_right'), label: $r('app.string.forum_next_photo'), plain: true,
        onPress: (): void => { this.pages.showNext() } })
        .enabled(this.index < this.gallery.links.length - 1).opacity(this.index < this.gallery.links.length - 1 ? 1 : 0.3)
    }.width('100%').padding({ left: 8, right: 8 })
  }

  private async load(full: boolean = false): Promise<void> {
    this.zoom.reset()
    try {
      await this.slide.load(this.photos, full)
    } catch {
      if (full) {
        this.show(phrase($r('app.string.forum_original_failure')))
      }
    }
  }

  private shareCurrent(): void {
    if (this.slide.picture) {
      this.share(this.slide.picture).catch(() => this.show(phrase($r('app.string.forum_share_failure'))))
    }
  }

  private show(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message })
  }
}
