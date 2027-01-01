import { LocalPictures } from './LocalPictures'
import { util } from '@kit.ArkTS'
import { common } from '@kit.AbilityKit'
import { fileIo, fileUri } from '@kit.CoreFileKit'
import { image } from '@kit.ImageKit'
import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, Connection, FailureKind, Network, ServiceFailure } from 'core'

export interface Gallery {
  links: string[]
  start: number
}

export function original(link: string): string {
  return link.startsWith('https://image.fduhole.com/') ? link.replace('.md.', '.') : link
}

export class Picture {
  readonly uri: string
  readonly type: string
  readonly width: number
  readonly height: number
  private readonly temporary?: string

  constructor(uri: string, info: image.ImageInfo, temporary?: string) {
    this.uri = uri
    this.type = info.mimeType.split('/')[1]
    this.width = info.size.width
    this.height = info.size.height
    this.temporary = temporary
  }

  async close(): Promise<void> {
    if (this.temporary) {
      await fileIo.rmdir(this.temporary)
    }
  }
}

export class Photos {
  readonly local: LocalPictures
  private readonly context: common.UIAbilityContext
  private readonly connection: Connection
  private storage?: rcp.ResponseCache

  constructor(context: common.UIAbilityContext, network: Network) {
    this.local = new LocalPictures(context)
    this.context = context
    this.connection = new Connection(network)
  }

  private get cache(): rcp.ResponseCache {
    this.storage = this.storage ?? new rcp.ResponseCache({
      persistent: { kind: 'file-system', pathToFolder: this.context.cacheDir + '/forum' }
    })
    return this.storage
  }

  async clear(): Promise<void> {
    await this.cache.clear()
  }

  async close(): Promise<void> {
    this.connection.close()
    await this.storage?.close()
  }

  private async download(link: string): Promise<ArrayBuffer> {
    const request = new rcp.Request(link)
    request.configuration = { cache: this.cache }
    const response = await this.connection.send(phrase($r('app.string.forum_photos')), request)
    if (response.statusCode !== 200 || !response.body) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.forum_photo_error')))
    }
    return response.body
  }

  async preview(link: string, width: number): Promise<image.PixelMap> {
    const source = image.createImageSource(await this.download(link))
    try {
      const info = await source.getImageInfo()
      const size = info.size
      const scale = Math.min(1, width / size.width, width * 2 / size.height)
      return await source.createPixelMap({
        desiredSize: { width: Math.max(1, Math.round(scale * size.width)), height: Math.max(1, Math.round(scale * size.height)) }
      })
    } finally {
      await source.release()
    }
  }

  // 图片浏览器用原始文件交给系统解码，动图、保存和分享共用同一份内容。
  async open(link: string): Promise<Picture> {
    if (link.startsWith('file://')) {
      const file = await fileIo.open(link, fileIo.OpenMode.READ_ONLY)
      const source = image.createImageSource(file.fd)
      try {
        return new Picture(link, await source.getImageInfo())
      } finally {
        await source.release()
        await fileIo.close(file)
      }
    }
    const data = await this.download(link)
    const source = image.createImageSource(data)
    try {
      const info = await source.getImageInfo()
      const folder = this.context.tempDir + '/' + util.generateRandomUUID()
      await fileIo.mkdir(folder)
      const path = folder + '/' + phrase($r('app.string.forum_photos')) + '.' + info.mimeType.split('/')[1]
      const file = await fileIo.open(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY)
      try {
        await fileIo.write(file.fd, data)
      } finally {
        await fileIo.close(file)
      }
      return new Picture(fileUri.getUriFromPath(path), info, folder)
    } finally {
      await source.release()
    }
  }
}
