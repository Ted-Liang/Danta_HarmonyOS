import { Picture } from './Photos'

function clamp(value: number, half: number): number {
  const distance = Math.max(0, half)
  return Math.min(distance, Math.max(-distance, value))
}

@ObservedV2
export class Zoom {
  @Trace scale: number = 1
  @Trace x: number = 0
  @Trace y: number = 0
  width: number = 0
  height: number = 0
  private startX: number = 0
  private startY: number = 0
  private startScale: number = 1

  reset(): void {
    this.scale = 1
    this.x = 0
    this.y = 0
  }

  begin(): void {
    this.startX = this.x
    this.startY = this.y
    this.startScale = this.scale
  }

  toggle(photo: Picture, x: number = this.width / 2, y: number = this.height / 2): void {
    if (this.scale > 1) {
      this.reset()
      return
    }
    this.begin()
    this.pinch(photo, 2.7, x, y)
  }

  pinch(photo: Picture, factor: number, x: number, y: number): void {
    this.scale = Math.min(5, Math.max(1, this.startScale * factor))
    const delta = 1 - this.scale / this.startScale
    this.pan(photo, (x - this.width / 2 - this.startX) * delta, (y - this.height / 2 - this.startY) * delta)
  }

  // ImageFit.Contain 留下的空白不参与平移。
  pan(photo: Picture, dx: number, dy: number): void {
    const ratio = Math.min(this.width / photo.width, this.height / photo.height) * this.scale
    this.x = clamp(this.startX + dx, (photo.width * ratio - this.width) / 2)
    this.y = clamp(this.startY + dy, (photo.height * ratio - this.height) / 2)
  }
}
