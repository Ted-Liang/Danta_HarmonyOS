import { common } from '@kit.AbilityKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { scanBarcode, scanCore } from '@kit.ScanKit'
import { threadLink, ThreadAddress } from 'core'

export async function scanThread(ui: UIContext): Promise<ThreadAddress | undefined> {
  const context = ui.getHostContext() as common.UIAbilityContext
  let result: scanBarcode.ScanResult
  try {
    result = await scanBarcode.startScanForResult(context, { scanTypes: [scanCore.ScanType.QR_CODE] })
  } catch (error) {
    if ((error as BusinessError).code !== scanCore.ScanErrorCode.SCAN_SERVICE_CANCELED) {
      ui.getPromptAction().showToast({ message: $r('app.string.entry_scan_failed') })
    }
    return undefined
  }
  const target = threadLink(result.originalValue.trim())
  if (!target) {
    ui.getPromptAction().showToast({ message: $r('app.string.entry_scan_thread') })
  }
  return target
}
