import { ColorMetrics, LengthMetricsUnit } from '@kit.ArkUI'
import { DrawSink, GlyphMetrics, parseLatexBox, TextMeasurer } from '@hxa-atpc/tianshaokai_mathkeyboard'
import { Palette } from 'design'

export interface Formula {
  pixels: PixelMap
  width: number
  height: number
}

const symbols: Record<string, string> = {
  'int': '∫', 'iint': '∬', 'infty': '∞', 'to': '→', 'partial': '∂', 'nabla': '∇', 'lim': 'lim',
  'sin': 'sin', 'cos': 'cos', 'log': 'log', 'ln': 'ln', 'leq': '≤', 'geq': '≥', 'neq': '≠',
  'gamma': 'γ', 'delta': 'δ', 'epsilon': 'ε', 'lambda': 'λ', 'mu': 'μ', 'sigma': 'σ', 'omega': 'ω'
}

export function typeset(latex: string, ui: UIContext, size: number): Formula | undefined {
  const source = latex.replace(/\\([a-zA-Z]+)/g, (token: string, command: string) => symbols[command] ?? token)
  try {
    return new MathCanvas().render(source, ui, size)
  } catch {
    // 茶楼允许自由输入 LaTeX。录入未完或命令超出排版库支持时，正文保留原式。
    return undefined
  }
}

class MathCanvas implements TextMeasurer, DrawSink {
  private ctx = new OffscreenCanvasRenderingContext2D(1, 1, new RenderingContextSettings(true), LengthMetricsUnit.PX)

  measure(text: string, size: number): GlyphMetrics {
    this.ctx.font = size + 'px serif'
    const m = this.ctx.measureText(text)
    return { width: m.width, ascent: Math.max(m.actualBoundingBoxAscent, size * 0.72),
      descent: Math.max(m.actualBoundingBoxDescent, size * 0.14) }
  }

  drawText(text: string, x: number, baseline: number, size: number): void {
    this.ctx.font = size + 'px serif'
    this.ctx.fillText(text, x, baseline)
  }

  drawLine(x0: number, y0: number, x1: number, y1: number, strokeWidth: number): void {
    this.ctx.lineWidth = strokeWidth
    this.ctx.beginPath()
    this.ctx.moveTo(x0, y0)
    this.ctx.lineTo(x1, y1)
    this.ctx.stroke()
  }

  render(latex: string, ui: UIContext, size: number): Formula | undefined {
    const box = parseLatexBox(latex, ui.fp2px(size))
    box.layout(this)
    const w = Math.ceil(box.width + 4)
    const h = Math.ceil(box.ascent + box.descent + 4)
    // 长式缩放到单张位图内，显示尺寸仍按原字号计算。
    const scale = Math.min(1, 4096 / w, 2048 / h)
    const width = Math.ceil(w * scale)
    const height = Math.ceil(h * scale)
    this.ctx = new OffscreenCanvasRenderingContext2D(width, height, new RenderingContextSettings(true), LengthMetricsUnit.PX)
    this.ctx.scale(scale, scale)
    const ink = ColorMetrics.resourceColor(Palette.ink).color
    this.ctx.fillStyle = ink
    this.ctx.strokeStyle = ink
    box.draw(this, this, 2, box.ascent + 2)
    return { pixels: this.ctx.getPixelMap(0, 0, width, height), width: ui.px2vp(w), height: ui.px2vp(h) }
  }
}
