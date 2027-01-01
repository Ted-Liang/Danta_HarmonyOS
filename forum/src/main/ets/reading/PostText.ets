import { phrase, threadLink, threadReference } from 'core'
import { stickers } from '../media/Stickers'
import { Floor } from './Post'

export enum Kind {
  Text,
  Link,
  Sticker,
  Formula,
  DisplayFormula,
  Hole,
  Floor
}

export class Part {
  readonly kind: Kind
  text: string
  readonly link: string

  constructor(kind: Kind, text: string, link: string = '') {
    this.kind = kind
    this.text = text
    this.link = link
  }
}

export class Picture {
  readonly link: string
  readonly label: string

  constructor(link: string, label: string) {
    this.link = link
    this.label = label
  }
}

export type Paragraph = Part[] | Picture | Floor

function token(hit: RegExpExecArray, mentions: Floor[]): Part | Picture | Floor {
  if (hit[7] || hit[8]) {
    return new Part(hit[7] ? Kind.DisplayFormula : Kind.Formula, hit[7] || hit[8])
  }
  const target = hit[3] || hit[4]
  if (hit[1] === '!') {
    if (target.startsWith('http')) {
      return new Picture(target, hit[2] || phrase($r('app.string.forum_image')))
    }
    const id = target.replace(/^danxi_/, 'dx_')
    return stickers.includes(id) ?
      new Part(Kind.Sticker, hit[2], id) : new Part(Kind.Text, hit[2] || phrase($r('app.string.forum_sticker')))
  }
  if (target) {
    if (!target.startsWith('http')) {
      const link = threadLink(target)
      if (!link) {
        return new Part(Kind.Text, hit[2] || target)
      }
      const kind = link.floor === undefined ? Kind.Hole : Kind.Floor
      return new Part(kind, hit[2] || threadReference(link), String(link.floor ?? link.id))
    }
    return new Part(Kind.Link, hit[2] || target, target)
  }
  // 服务端的 mention 顺序与原文无关。# 对应主帖，## 对应一层具体的发言。
  const hole = hit[5] === '#'
  const id = Number(hit[6])
  const quote = mentions.find((item: Floor) => hole ? item.holeId === id && item.ranking === 0 : item.floorId === id)
  return quote ?? new Part(hole ? Kind.Hole : Kind.Floor, hit[0], hit[6])
}

function append(rows: Paragraph[], line: Part[]): void {
  if (!line.length) {
    return
  }
  const first = line[0]
  const last = line[line.length - 1]
  if (first.kind === Kind.Text) {
    first.text = first.text.trimStart()
  }
  if (last.kind === Kind.Text) {
    last.text = last.text.trimEnd()
  }
  if (line.length > 1 || last.kind !== Kind.Text || last.text) {
    rows.push(line)
  }
}

export function paragraphs(text: string, mentions: Floor[]): Paragraph[] {
  const rows: Paragraph[] = []
  let line: Part[] = []
  const tokens = /(!?)\[([^\]]*)\]\(((?:https?|danxi|fduhole):\/\/[^\s)]+|(?:danxi|dx)_\w+)\)|((?:https?|danxi|fduhole):\/\/[^\s，。！？；）]+)|(##?)(\d+)|\$\$([^$]+)\$\$|(?<![\$\\])\$([^$\n]+)\$(?!\$)/g
  let start = 0
  for (let hit = tokens.exec(text); hit; hit = tokens.exec(text)) {
    const before = text.slice(start, hit.index)
    if (before) {
      line.push(new Part(Kind.Text, before))
    }
    const part = token(hit, mentions)
    if (part instanceof Part && part.kind !== Kind.DisplayFormula) {
      line.push(part)
    } else {
      append(rows, line)
      line = []
      rows.push(part instanceof Part ? [part] : part)
    }
    start = tokens.lastIndex
  }
  const tail = text.slice(start)
  if (tail) {
    line.push(new Part(Kind.Text, tail))
  }
  append(rows, line)
  return rows
}
