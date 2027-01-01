export interface RequestEntry {
  action: string
  result: string
  time: number
  duration: number
}

export class RequestLog {
  private readonly recent: RequestEntry[] = []

  record(action: string, result: string, start: number): void {
    const time = Date.now()
    this.recent.unshift({ action, result, time, duration: time - start })
    this.recent.length = Math.min(24, this.recent.length)
  }

  entries(): RequestEntry[] {
    return this.recent.slice()
  }
}
