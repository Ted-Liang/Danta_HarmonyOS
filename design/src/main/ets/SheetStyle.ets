import { Palette } from './DanXiTheme'

export function sheet(title: ResourceStr | undefined, dismiss?: () => void, height: SheetSize | Length = SheetSize.LARGE,
  back?: () => boolean): SheetOptions {
  let opening = false
  return {
    height,
    keyboardAvoidMode: height === SheetSize.LARGE ?
      SheetKeyboardAvoidMode.RESIZE_ONLY : SheetKeyboardAvoidMode.TRANSLATE_AND_RESIZE,
    title: title === undefined ? undefined : { title },
    showClose: true,
    dragBar: false,
    onWillAppear: () => { opening = true },
    onAppear: () => { opening = false },
    onWillDismiss: (action: DismissSheetAction) => {
      // 半窗升起时，原入口的下一次点击可能落在蒙层或右上角的关闭按钮。
      if (opening && (action.reason === DismissReason.TOUCH_OUTSIDE || action.reason === DismissReason.CLOSE_BUTTON)) {
        return
      }
      if (action.reason === DismissReason.PRESS_BACK && back?.()) {
        return
      }
      action.dismiss()
    },
    onDisappear: dismiss,
    backgroundColor: Palette.background
  }
}
