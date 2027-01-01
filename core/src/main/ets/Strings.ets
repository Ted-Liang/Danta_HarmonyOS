import { application } from '@kit.AbilityKit'
import { resourceManager } from '@kit.LocalizationKit'

let strings: resourceManager.ResourceManager

// 请求记录、系统分享等接口需要文本。界面组件直接使用资源，随语言切换更新。
export function phrase(resource: Resource, ...args: Array<string | number>): string {
  strings = strings ?? application.getApplicationContext().resourceManager
  return strings.getStringSync(resource.id, ...args)
}
