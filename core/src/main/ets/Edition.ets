import { bundleManager } from '@kit.AbilityKit'

const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT)

export const version = info.versionName + '（' + info.versionCode + '）'
export const filing = '琼ICP备2026008396号-2A'
export const filingSite = 'https://beian.miit.gov.cn/'
