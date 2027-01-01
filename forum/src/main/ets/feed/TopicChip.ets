import { phrase } from 'core'
import { LengthMetrics } from '@kit.ArkUI'

const colors: Resource[][] = [
  [$r('app.color.tag_0'), $r('app.color.tag_bg_0')],
  [$r('app.color.tag_1'), $r('app.color.tag_bg_1')],
  [$r('app.color.tag_2'), $r('app.color.tag_bg_2')],
  [$r('app.color.tag_3'), $r('app.color.tag_bg_3')],
  [$r('app.color.tag_4'), $r('app.color.tag_bg_4')],
  [$r('app.color.tag_5'), $r('app.color.tag_bg_5')],
  [$r('app.color.tag_6'), $r('app.color.tag_bg_6')],
  [$r('app.color.tag_7'), $r('app.color.tag_bg_7')],
  [$r('app.color.tag_8'), $r('app.color.tag_bg_8')],
  [$r('app.color.tag_9'), $r('app.color.tag_bg_9')],
  [$r('app.color.tag_10'), $r('app.color.tag_bg_10')],
  [$r('app.color.tag_11'), $r('app.color.tag_bg_11')],
  [$r('app.color.tag_12'), $r('app.color.tag_bg_12')],
  [$r('app.color.tag_13'), $r('app.color.tag_bg_13')],
  [$r('app.color.tag_14'), $r('app.color.tag_bg_14')],
  [$r('app.color.tag_15'), $r('app.color.tag_bg_15')],
  [$r('app.color.tag_16'), $r('app.color.tag_bg_16')],
  [$r('app.color.tag_17'), $r('app.color.tag_bg_17')],
  [$r('app.color.tag_18'), $r('app.color.tag_bg_18')],
  [$r('app.color.tag_19'), $r('app.color.tag_bg_19')]
]

// 茶楼各端都按原名的 Unicode 码点选色，最后一组留给星号标签。
export function topicIndex(name: string): number {
  if (name.startsWith('*')) {
    return 19
  }
  let sum = 0
  for (const char of name) {
    sum += char.codePointAt(0) ?? 0
  }
  return sum % 19
}

export function nameColor(name: string): Resource {
  return colors[topicIndex(name)][0]
}

export function nameTint(name: string): Resource {
  return colors[topicIndex(name)][1]
}

@ComponentV2
export struct TopicChip {
  @Require @Param name: string
  @Param selected: boolean = false
  @Event onPress: () => void

  @Computed
  get tint(): Resource[] {
    return colors[topicIndex(this.name)]
  }

  build() {
    Button({ type: ButtonType.Capsule }) {
      Row({ space: 3 }) {
        Text(this.name).fontColor(this.tint[0]).fontSize(14).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
        if (this.selected) {
          SymbolGlyph($r('sys.symbol.xmark')).fontColor([this.tint[0]]).fontSize(13)
        }
      }.padding({ left: 11, right: 11, top: 5, bottom: 5 })
    }
    .backgroundColor(this.tint[1])
    .constraintSize({ maxWidth: '100%', minHeight: 28 })
    .accessibilityText(this.selected ? phrase($r('app.string.forum_remove')) + ' ' + this.name : this.name)
    .onClick(() => this.onPress())
  }
}

@ComponentV2
export struct Topics {
  @Require @Param names: string[]
  @Param selection: string[] = []
  @Event choose: (tag: string) => void

  build() {
    Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
      ForEach(this.names, (tag: string) => {
        TopicChip({ name: tag, selected: this.selection.includes(tag), onPress: () => this.choose(tag) })
      }, (tag: string) => tag)
    }
  }
}
