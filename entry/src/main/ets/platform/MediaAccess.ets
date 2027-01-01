import { common } from '@kit.AbilityKit'
import { uniformTypeDescriptor } from '@kit.ArkData'
import { fileIo } from '@kit.CoreFileKit'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { systemShare } from '@kit.ShareKit'
import { Picture } from 'forum'

export async function sharePicture(context: common.UIAbilityContext, picture: Picture): Promise<void> {
  const data = new systemShare.SharedData({
    utd: uniformTypeDescriptor.getUniformDataTypeByMIMEType('image/' + picture.type), uri: picture.uri
  })
  await new systemShare.ShareController(data).show(context, { selectionMode: systemShare.SelectionMode.SINGLE })
}

export async function savePicture(context: common.UIAbilityContext, picture: Picture): Promise<void> {
  const gallery = photoAccessHelper.getPhotoAccessHelper(context)
  const source = await fileIo.open(picture.uri, fileIo.OpenMode.READ_ONLY)
  try {
    const uri = await gallery.createAsset(photoAccessHelper.PhotoType.IMAGE, picture.type)
    const target = await fileIo.open(uri, fileIo.OpenMode.WRITE_ONLY)
    try {
      await fileIo.copyFile(source.fd, target.fd)
    } finally {
      await fileIo.close(target)
    }
  } finally {
    await fileIo.close(source)
  }
}
