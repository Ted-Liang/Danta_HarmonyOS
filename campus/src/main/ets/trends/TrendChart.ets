import { campusDay, clockAt, dateOf, dayLabel, dayName, phrase } from 'core'
import { Scale } from './Period'
import { ColorMetrics } from '@kit.ArkUI'
import { Palette } from 'design'
import { TrendSeries, Sample, Tick } from './TrendSeries'

interface Point extends Sample {
  value: number
}

class Axis {
  readonly low: number
  readonly high: number
  readonly labels: number[] = []
  readonly points: Point[] = []
  readonly runs: Point[][] = []

  constructor(series: TrendSeries) {
    let low = Infinity
    let high = -Infinity
    let run: Point[] = []
    for (const item of series.samples) {
      if (item.value === undefined) {
        run = []
        continue
      }
      if (run.length === 0) {
        this.runs.push(run)
      }
      const point: Point = { at: item.at, x: item.x, value: item.value, days: item.days }
      run.push(point)
      this.points.push(point)
      low = Math.min(low, item.value)
      high = Math.max(high, item.value)
    }
    if (!this.runs.length) {
      this.low = 0
      this.high = 0
      return
    }
    if (!series.levels) {
      low = 0
    }
    const step = Math.max(0.4, high - low) / 4
    const base = Math.pow(10, Math.floor(Math.log10(step)))
    const unit = base * ([1, 1.5, 2, 2.5, 3, 4, 5, 6, 8].find((v: number) => v * base >= step) ?? 10)
    this.low = Math.floor(low / unit) * unit
    this.high = Math.max(this.low + 3 * unit, Math.ceil(high / unit) * unit)
    const steps = Math.round((this.high - this.low) / unit)
    for (let i = 0; i <= steps; i++) {
      this.labels.push(this.low + i * unit)
    }
  }

  y(value: number): number {
    return (this.high - value) / (this.high - this.low)
  }
}

@ComponentV2
export struct TrendChart {
  @Require @Param series: TrendSeries
  @Require @Param unit: string
  @Require @Param empty: ResourceStr
  @Param decimals: number | undefined = undefined
  @Param probe: number | undefined = undefined
  @Param tall: boolean = false
  @Event select: (sample?: Sample) => void
  @Local private span: number = 0
  private readonly canvas = new CanvasRenderingContext2D(new RenderingContextSettings(true))

  @Computed
  get axis(): Axis {
    return new Axis(this.series)
  }

  get plotHeight(): number {
    return this.tall ? 366 : 200
  }

  build() {
    if (this.axis.runs.length) {
      Row() {
        Stack({ alignContent: Alignment.TopStart }) {
          Canvas(this.canvas)
            .width('100%').height(this.plotHeight + 10).position({ y: 27 })
            .onReady(() => this.paint())
            .onSizeChange(() => this.paint())
          ForEach(this.series.ticks, (tick: Tick) => {
            Text(this.tickLabel(tick.index)).fontSize(11).fontColor(Palette.secondary)
              .position({ x: tick.x * this.span, y: this.plotHeight + 42 })
              .translate({ x: tick.x === 0 ? 0 : tick.x === 1 ? '-80%' : '-50%' })
          })
          ForEach(this.axis.points, (sample: Point) => {
            Ellipse().width(14).height(14).fill(Color.Transparent)
              .position({ x: this.x(sample) - 7, y: 25 + this.axis.y(sample.value) * this.plotHeight })
              .accessibilityLevel('yes').accessibilityText(this.description(sample))
            if (sample.at === this.probe) {
              this.marker(sample)
            }
          })
        }.height('100%').layoutWeight(1)
        .onSizeChange((_, next: SizeOptions) => this.span = next.width as number)
        .gesture(GestureGroup(GestureMode.Exclusive,
          PanGesture({ direction: PanDirection.Horizontal, distance: 6 })
            .onActionStart((e: GestureEvent) => this.point(e, false))
            .onActionUpdate((e: GestureEvent) => this.point(e, false)),
          TapGesture().onAction((e: GestureEvent) => this.point(e, true))))
        Stack({ alignContent: Alignment.TopEnd }) {
          ForEach(this.axis.labels, (value: number) => {
            Text(String(Math.round(value * 1000) / 1000)).fontSize(11).fontColor(Palette.secondary)
              .position({ y: 32 + this.axis.y(value) * this.plotHeight }).translate({ y: '-50%' })
          })
        }.width(38).height('100%')
      }.width('100%').height(this.plotHeight + 68)
    } else {
      Text(this.empty)
        .fontColor(Palette.secondary)
        .fontSize(14)
        .width('100%').height(this.tall ? 320 : 146).textAlign(TextAlign.Center)
    }
  }

  private tickLabel(index: number): string {
    switch (this.series.scale) {
      case Scale.Day:
        return String(index).padStart(2, '0') + ':00'
      case Scale.Week:
        return dayName(campusDay(this.series.samples[index].at))
      case Scale.Month:
        return phrase($r('app.string.core_day'), index + 1)
      default:
        return this.month(this.series.samples[index])
    }
  }

  private month(item: Sample): string {
    return phrase($r('app.string.core_month'), dateOf(campusDay(item.at)).getUTCMonth() + 1)
  }

  private label(item: Sample): string {
    if (this.series.scale === Scale.Day) {
      return clockAt(item.at)
    }
    if (this.series.scale < Scale.HalfYear) {
      return dayLabel(campusDay(item.at))
    }
    const month = this.month(item)
    return item.days === undefined ? month : phrase($r('app.string.campus_partial'), month, item.days)
  }

  private description(item: Point): string {
    const value = item.value
    const text = this.decimals === undefined ? String(Math.round(value * 1000) / 1000) : value.toFixed(this.decimals)
    return this.label(item) + '   ' + text + ' ' + this.unit
  }

  private x(sample: Sample): number {
    return 4 + sample.x * (this.span - 8)
  }

  @Builder
  private marker(item: Point) {
    Divider().vertical(true).height(this.plotHeight).color(Palette.accent)
      .strokeWidth(1).position({ x: this.x(item), y: 32 })
    Ellipse().fill(Palette.accent).stroke(Palette.surface).strokeWidth(1.5).width(10).height(10)
      .position({ x: this.x(item) - 5, y: 27 + this.plotHeight * this.axis.y(item.value) })
    Text(this.description(item)).fontSize(12).fontWeight(FontWeight.Medium)
      .fontColor(Palette.accent).backgroundColor(Palette.tint).borderRadius(14)
      .padding({ top: 5, bottom: 5, left: 10, right: 10 })
      .position({ x: Math.max(0, Math.min(this.span - 142, this.x(item) - 71)), y: 0 })
      .accessibilityLevel('yes')
  }

  private point(event: GestureEvent, tap: boolean): void {
    const picked = this.series.nearest((event.fingerList[0].localX - 4) / (this.span - 8))
    this.select(tap && picked?.at === this.probe ? undefined : picked)
  }

  @Monitor('series')
  private paint(): void {
    const ctx = this.canvas
    const width = ctx.width
    const height = ctx.height - 10
    if (!width || !this.axis.runs.length) {
      return
    }
    ctx.clearRect(0, 0, width, ctx.height)
    const color = ColorMetrics.resourceColor(Palette.accent)
    const shade = ctx.createLinearGradient(0, 0, 0, height)
    shade.addColorStop(0, ColorMetrics.rgba(color.red, color.green, color.blue, 0.18).color)
    shade.addColorStop(1, ColorMetrics.rgba(color.red, color.green, color.blue, 0).color)
    ctx.strokeStyle = ColorMetrics.resourceColor(Palette.separator).color
    ctx.lineWidth = 0.6
    ctx.beginPath()
    for (const value of this.axis.labels) {
      const row = 5 + this.axis.y(value) * height
      ctx.moveTo(0, row)
      ctx.lineTo(width, row)
    }
    ctx.stroke()
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.strokeStyle = color.color
    ctx.lineWidth = 2.2
    // 每段曲线独立闭合到底边，缺失日期保持断开。
    for (const run of this.axis.runs) {
      ctx.beginPath()
      for (const item of run) {
        ctx.lineTo(4 + item.x * (width - 8), 5 + this.axis.y(item.value) * height)
      }
      ctx.stroke()
      ctx.lineTo(4 + run[run.length - 1].x * (width - 8), height + 5)
      ctx.lineTo(4 + run[0].x * (width - 8), height + 5)
      ctx.fillStyle = shade
      ctx.fill()
      for (const item of run) {
        if (run.length > 12 && item !== run[0] && item !== run[run.length - 1] && item.days === undefined) {
          continue
        }
        ctx.beginPath()
        ctx.arc(4 + item.x * (width - 8), 5 + this.axis.y(item.value) * height, 2.6, 0, Math.PI * 2)
        ctx.fillStyle = item.days !== undefined ? ColorMetrics.resourceColor(Palette.surface).color : color.color
        ctx.fill()
        ctx.stroke()
      }
    }
  }
}
