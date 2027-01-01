// 部分系统接口只接受已经格式化的文本。
export function textOf(ui: UIContext, value: ResourceStr, ...args: Array<string | number>): string {
  return typeof value === 'string' ? value : ui.getHostContext()!.resourceManager.getStringSync(value.id, ...args)
}
