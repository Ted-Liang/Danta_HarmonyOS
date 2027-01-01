import { original, Photos, Picture } from './Photos'

@ObservedV2
export class Slide {
  @Trace picture?: Picture
  @Trace loading: boolean = false
  @Trace hasOriginal: boolean
  private readonly link: string
  private closed: boolean = false

  constructor(link: string) {
    this.link = link
    this.hasOriginal = original(link) !== link
  }

  async load(photos: Photos, full: boolean): Promise<void> {
    this.loading = true
    try {
      const next = await photos.open(full ? original(this.link) : this.link)
      if (this.closed) {
        await next.close()
        return
      }
      const previous = this.picture
      this.picture = next
      if (full) {
        this.hasOriginal = false
      }
      await previous?.close()
    } finally {
      this.loading = false
    }
  }

  close(): void {
    this.closed = true
    this.picture?.close()
  }
}
