export interface ThreadAddress {
  id: number
  floor?: number
}

// Flutter 从路径读编号，Swift 从同名的查询参数读编号。两端给的都是全站楼层号。
export function threadLink(link: string): ThreadAddress | undefined {
  const path = link.match(/^danxi:\/\/(?:[^/?#]*\/)?(hole|floor)\/([^/?#]+)\/?(?:[?#].*)?$/)
  if (path) {
    return location(path[1], path[2])
  }
  const swift = link.match(/^fduhole:\/\/navigation\/forum-(hole|floor)\/?\?([^#]*)/)
  if (!swift) {
    return undefined
  }
  const key = swift[1] + '-id='
  const field = swift[2].split('&').find((item: string) => item.startsWith(key))
  return field ? location(swift[1], field.slice(key.length)) : undefined
}

function location(kind: string, value: string): ThreadAddress | undefined {
  const id = Number(value)
  if (!/^[1-9]\d*$/.test(value) || !Number.isSafeInteger(id)) {
    return undefined
  }
  return kind === 'hole' ? { id } : { id: 0, floor: id }
}

export function threadReference(target: ThreadAddress): string {
  return target.floor === undefined ? '#' + target.id : '##' + target.floor
}
