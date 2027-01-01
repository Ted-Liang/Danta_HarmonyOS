import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { fileIo, fileUri } from '@kit.CoreFileKit'
import { photoAccessHelper } from '@kit.MediaLibraryKit'

// 系统相册给选择器的读取授权只在当前会话有效。草稿和背景使用应用自己的副本。
export class LocalPictures {
  private readonly folder: string

  constructor(context: common.UIAbilityContext) {
    this.folder = context.filesDir + '/pictures'
  }

  async pick(single: boolean = false): Promise<string[]> {
    const picker = new photoAccessHelper.PhotoViewPicker()
    const options: photoAccessHelper.PhotoSelectOptions = {
      MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
      isOriginalSupported: true
    }
    if (single) {
      options.maxSelectNumber = 1
    }
    const result = await picker.select(options)
    const saved: string[] = []
    if (!result.photoUris.length) {
      return saved
    }
    if (!await fileIo.access(this.folder)) {
      await fileIo.mkdir(this.folder)
    }
    try {
      for (const uri of result.photoUris) {
        saved.push(await this.copy(uri))
      }
      return saved
    } catch (error) {
      await this.remove(saved)
      throw error as Error
    }
  }

  async remove(uris: string[]): Promise<void> {
    for (const uri of uris) {
      const path = new fileUri.FileUri(uri).path
      if (path.startsWith(this.folder + '/')) {
        await fileIo.unlink(path)
      }
    }
  }

  private async copy(uri: string): Promise<string> {
    const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY)
    try {
      const suffix = file.name.match(/\.[a-zA-Z0-9]+$/)
      const path = this.folder + '/' + util.generateRandomUUID() + (suffix ? suffix[0] : '')
      await fileIo.copyFile(file.fd, path)
      return fileUri.getUriFromPath(path)
    } finally {
      await fileIo.close(file)
    }
  }
}
