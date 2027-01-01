import { SettingsGroup, SettingsRow } from 'design'
import { Location, Tag } from '../reading/Post'

// 同名优先，其次是前缀和包含匹配。每组保留服务端给出的热度顺序。
export function matchingTags(tags: Tag[], input: string, selected: string[] = []): string[] {
  const word = input.trim().toLowerCase()
  const chosen = new Set(selected)
  if (!word) {
    return tags.map((tag: Tag) => tag.name).filter((name: string) => !chosen.has(name))
  }
  const exact: string[] = []
  const prefix: string[] = []
  const rest: string[] = []
  for (const tag of tags) {
    const name = tag.name
    if (chosen.has(name)) {
      continue
    }
    const key = name.toLowerCase()
    if (key === word) {
      exact.push(name)
    } else if (key.startsWith(word)) {
      prefix.push(name)
    } else if (key.includes(word)) {
      rest.push(name)
    }
  }
  return exact.concat(prefix, rest)
}

// 同一段分享文字可能同时包含主帖和回复。保留两个井号，楼层号就不会再被识别成帖号。
export function references(text: string): string[] {
  return Array.from(new Set<string>(text.match(/##?[1-9]\d*/g) ?? []))
}

export function destination(reference: string): Location {
  return reference.startsWith('##') ? { id: 0, floor: Number(reference.slice(2)) } : { id: Number(reference.slice(1)) }
}

@ComponentV2
export struct SearchSuggestions {
  @Param @Require word: string
  @Event search: (exact: boolean) => void
  @Event jump: (reference: string) => void

  build() {
    SettingsGroup() {
      ForEach(references(this.word), (ref: string) => {
        SettingsRow({
          label: ref.startsWith('##') ? $r('app.string.forum_open_floor', ref) : $r('app.string.forum_open', ref),
          icon: $r('sys.symbol.arrowshape_turn_up_left'), onPress: () => this.jump(ref)
        })
      }, (ref: string) => ref)
      SettingsRow({ label: $r('app.string.forum_query', this.word), icon: $r('sys.symbol.magnifyingglass'),
        onPress: () => this.search(false) })
      SettingsRow({ label: $r('app.string.forum_query_exact', this.word), icon: $r('sys.symbol.doc_text'),
        onPress: () => this.search(true) })
    }
  }
}
