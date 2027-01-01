import { phrase } from 'core'
import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { fileIo, picker } from '@kit.CoreFileKit'

export async function chooseBackup(context: common.UIAbilityContext): Promise<string | undefined> {
  const options = new picker.DocumentSelectOptions()
  options.maxSelectNumber = 1
  options.fileSuffixFilters = ['.json']
  const files = await new picker.DocumentViewPicker(context).select(options)
  if (!files.length) {
    return undefined
  }
  // 文件选择器给的是授权 URI，先由系统打开，再通过描述符读取。
  const file = await fileIo.open(files[0], fileIo.OpenMode.READ_ONLY)
  try {
    const info = await fileIo.stat(file.fd)
    const buffer = new ArrayBuffer(info.size)
    const count = await fileIo.read(file.fd, buffer)
    return util.TextDecoder.create().decodeToString(new Uint8Array(buffer, 0, count))
  } finally {
    await fileIo.close(file)
  }
}

export async function saveText(context: common.UIAbilityContext, name: string, text: string): Promise<boolean> {
  const options = new picker.DocumentSaveOptions()
  options.newFileNames = [name]
  const files = await new picker.DocumentViewPicker(context).save(options)
  if (files.length) {
    await writeText(files[0], text, false)
  }
  return files.length > 0
}

export async function writeText(path: string, text: string, create: boolean): Promise<void> {
  const mode = fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC
  const file = await fileIo.open(path, create ? mode | fileIo.OpenMode.CREATE : mode)
  try {
    const bytes = new util.TextEncoder().encodeInto(text)
    let offset = 0
    while (offset < bytes.byteLength) {
      const count = await fileIo.write(file.fd, bytes.buffer.slice(offset), { offset })
      if (count <= 0) {
        throw new Error(phrase($r('app.string.entry_write_failed')))
      }
      offset += count
    }
  } finally {
    await fileIo.close(file)
  }
}
