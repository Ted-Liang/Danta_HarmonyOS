import { phrase, AccountStore, Preference } from 'core'
import { choice, menuOptions, menuStyle, Palette } from 'design'

export enum Campus {
  Handan = '邯郸',
  Fenglin = '枫林',
  Jiangwan = '江湾',
  Zhangjiang = '张江'
}

export const campuses: Campus[] = [Campus.Handan, Campus.Fenglin, Campus.Jiangwan, Campus.Zhangjiang]

const campusNames: Record<string, Resource> = {
  '邯郸': $r('app.string.campus_handan'), '枫林': $r('app.string.campus_fenglin'),
  '江湾': $r('app.string.campus_jiangwan'), '张江': $r('app.string.campus_zhangjiang')
}

export function campusLabel(campus: Campus): string {
  return phrase(campusNames[campus])
}

export function campusNamed(name: string): Campus | undefined {
  return campuses.find((campus: Campus) => name.includes(campus))
}

export interface Route {
  from: Campus
  to: Campus
}

interface Selection {
  campus: Campus
  route?: Route
}

export class CampusSelection {
  private readonly saved: Preference<Selection>

  constructor(store: AccountStore) {
    this.saved = new Preference<Selection>(store, 'campus', { campus: Campus.Handan })
  }

  get campus(): Campus {
    return this.saved.value.campus
  }

  get route(): Route | undefined {
    return this.saved.value.route
  }

  choose(campus: Campus): Promise<void> {
    return this.saved.set({ campus })
  }

  setRoute(from: Campus, to: Campus): Promise<void> {
    return this.saved.set({ campus: this.campus, route: { from, to } })
  }
}

@ComponentV2
export struct CampusChoice {
  @Param @Require campus: Campus
  @Param label: ResourceStr = ''
  @Param choices: Campus[] = campuses
  @Event choose: (campus: Campus) => void

  build() {
    if (this.label) {
      Column({ space: 4 }) {
        Text(this.label).fontColor(Palette.secondary).fontSize(13)
        Row({ space: 2 }) {
          Text(campusLabel(this.campus)).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
            .layoutWeight(1).maxLines(1).minFontSize(13).maxFontSize(16)
          SymbolGlyph($r('sys.symbol.chevron_down')).fontColor([Palette.accent]).fontSize(14)
        }.width('100%')
      }.width('100%').constraintSize({ minHeight: 68 }).alignItems(HorizontalAlign.Start)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 }).backgroundColor(Palette.surface)
      .borderRadius(20).bindMenu(this.menu, menuOptions)
    } else {
      Row({ space: 4 }) {
        SymbolGlyph($r('sys.symbol.mappin_and_rectangle')).fontColor([Palette.accent]).fontSize(16)
        Text(campusLabel(this.campus)).fontSize(14).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
        SymbolGlyph($r('sys.symbol.chevron_down')).fontColor([Palette.secondary]).fontSize(12)
      }.height(40).bindMenu(this.menu, menuOptions).accessibilityText($r('app.string.campus_choose', campusLabel(this.campus)))
    }
  }

  @Builder
  private menu() {
    Menu() {
      ForEach(this.choices, (campus: Campus) => {
        choice(campusLabel(campus), campus === this.campus, () => this.choose(campus))
      }, (campus: Campus) => campus)
    }.attributeModifier(menuStyle)
  }
}
