export interface Pigment {
  name: Resource
  accent: Resource
  tint: Resource
}

export const pigments: Pigment[] = [
  { name: $r('app.string.design_blue'), accent: $r('app.color.dx_blue'), tint: $r('app.color.dx_blue_tint') },
  { name: $r('app.string.design_violet'), accent: $r('app.color.dx_violet'), tint: $r('app.color.dx_violet_tint') },
  { name: $r('app.string.design_lake'), accent: $r('app.color.dx_lake'), tint: $r('app.color.dx_lake_tint') },
  { name: $r('app.string.design_green'), accent: $r('app.color.dx_green'), tint: $r('app.color.dx_green_tint') },
  { name: $r('app.string.design_red'), accent: $r('app.color.dx_red'), tint: $r('app.color.dx_red_tint') },
  { name: $r('app.string.design_amber'), accent: $r('app.color.dx_amber'), tint: $r('app.color.dx_amber_tint') }
]

@ObservedV2
class DanXiTheme {
  @Trace pigment: number = 0
  @Trace contrast: boolean = false

  readonly background: Resource = $r('app.color.dx_background')
  readonly surface: Resource = $r('app.color.dx_surface')
  readonly field: Resource = $r('app.color.dx_field')
  readonly ink: Resource = $r('app.color.dx_ink')
  readonly positive: Resource = $r('app.color.dx_positive')
  readonly available: Resource = $r('app.color.dx_available')
  readonly occupied: Resource = $r('app.color.dx_occupied')
  readonly negative: Resource = $r('app.color.dx_negative')
  readonly onAccent: Resource = $r('app.color.dx_accent_ink')

  get accent(): Resource {
    return pigments[this.pigment].accent
  }

  get tint(): Resource {
    return pigments[this.pigment].tint
  }

  get secondary(): Resource {
    return this.contrast ? $r('app.color.dx_strong_secondary') : $r('app.color.dx_secondary')
  }

  get separator(): Resource {
    return this.contrast ? $r('app.color.dx_strong_separator') : $r('app.color.dx_separator')
  }
}

export const Palette = new DanXiTheme()
