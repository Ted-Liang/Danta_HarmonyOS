import { textOf } from './Label'
import { hdsMaterial, HdsNavigationTitleBarOptions, ScrollEffectType, TitleBarContentOptions } from '@kit.UIDesignKit'
import { uiMaterial } from '@kit.ArkUI'
import { deviceInfo } from '@kit.BasicServicesKit'
import { Palette } from './DanXiTheme'

export const titleInset = 56

export function pageTitle(content: TitleBarContentOptions,
  background: ResourceColor = Palette.background): HdsNavigationTitleBarOptions {
  return {
    content,
    avoidLayoutSafeArea: true,
    enableComponentSafeArea: true,
    style: {
      originalStyle: {
        backgroundStyle: { backgroundColor: background },
        contentStyle: {
          titleStyle: { mainTitleColor: Palette.ink, subTitleColor: Palette.secondary },
          backIconStyle: { iconColor: Palette.ink }
        }
      },
      scrollEffectOpts: { enableRefreshOffsetChange: false, scrollEffectType: ScrollEffectType.IMMERSIVE_GRADIENT_BLUR },
      systemMaterialEffect: { materialType: hdsMaterial.MaterialType.ADAPTIVE }
    }
  }
}

@ComponentV2
export struct TitleActions {
  @BuilderParam @Require content: () => void

  build() {
    Row({ space: 8 }) {
      Blank()
      this.content()
    }.width('100%').padding({ right: 16 }).hitTestBehavior(HitTestMode.Transparent)
  }
}

@ComponentV2
export struct PageHeader {
  @Require @Param titleText: ResourceStr
  @BuilderParam actions: () => void = this.empty

  @Builder
  private empty() {}

  build() {
    Row({ space: 8 }) {
      Text(this.titleText)
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(Palette.ink)
        .layoutWeight(1)
        .accessibilityLevel('yes')
      this.actions()
    }
    .padding({ left: 20, right: 16, top: 8, bottom: 8 })
    .constraintSize({ minHeight: titleInset })
    .width('100%')
  }
}

class TitleButton implements AttributeModifier<ButtonAttribute> {
  applyNormalAttribute(button: ButtonAttribute): void {
    if (deviceInfo.apiAvailable('26.0.0')) {
      if (uiMaterial.isImmersiveMaterialSupported()) {
        button.systemMaterial(new uiMaterial.ImmersiveMaterial())
      }
    }
  }
}

export const titleMaterial = new TitleButton()

@ComponentV2
export struct IconButton {
  @Param @Require icon: Resource
  @Param @Require label: ResourceStr
  @Param highlight: boolean = false
  @Param onSurface: boolean = false
  @Param plain: boolean = false
  @Param selected: boolean = false
  @Param onPress: (() => void) | undefined = undefined

  build() {
    Button({ type: ButtonType.Circle }) {
      SymbolGlyph(this.icon)
        .fontSize(21)
        .fontColor([this.highlight ? Palette.onAccent : this.selected ? Palette.accent : Palette.ink])
    }
    .width(40).height(40)
    .backgroundColor(this.highlight ? Palette.accent : this.plain ? Color.Transparent :
      this.onSurface ? Palette.field : Palette.surface)
    .attributeModifier(this.highlight || this.plain ? undefined : titleMaterial)
    .accessibilityText(textOf(this.getUIContext(), this.label))
    .onClick(this.onPress)
  }
}
