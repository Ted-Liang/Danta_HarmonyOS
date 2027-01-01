import { LengthMetrics, SymbolGlyphModifier, uiMaterial } from '@kit.ArkUI'
import { deviceInfo } from '@kit.BasicServicesKit'
import { Palette } from './DanXiTheme'

class MenuStyle implements AttributeModifier<MenuAttribute> {
  applyNormalAttribute(menu: MenuAttribute): void {
    menu.width(224).radius(21).font({ size: 16 }).fontColor(Palette.ink)
      .menuItemDivider({ strokeWidth: LengthMetrics.vp(0.5), color: Palette.separator,
        startMargin: LengthMetrics.vp(12), endMargin: LengthMetrics.vp(12) })
      .menuItemGroupDivider({ strokeWidth: LengthMetrics.vp(4), color: Palette.separator })
  }
}

export const menuStyle = new MenuStyle()
function menuMaterial(): MenuOptions {
  if (deviceInfo.apiAvailable('26.0.0')) {
    return { systemMaterial: new uiMaterial.ImmersiveMaterial() }
  }
  return { backgroundBlurStyle: BlurStyle.COMPONENT_THICK }
}

export const menuOptions = menuMaterial()

export function menuIcon(symbol: Resource, color: ResourceColor = Palette.ink, size: number = 19): SymbolGlyphModifier {
  return new SymbolGlyphModifier(symbol).fontSize(size).fontColor([color])
}

@Builder
export function choice(text: ResourceStr, selected: boolean, choose: () => void) {
  MenuItem({ content: text, symbolEndIcon: selected ? menuIcon($r('sys.symbol.checkmark'), Palette.accent) : undefined })
    .selected(selected)
    .contentFontColor(selected ? Palette.accent : Palette.ink)
    .contentFont({ weight: selected ? FontWeight.Medium : FontWeight.Regular })
    .onClick(choose)
}
