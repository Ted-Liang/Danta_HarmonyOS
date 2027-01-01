import { phrase } from './Strings'
import { AccountRecords } from './AccountRecords'

// 输入停顿时落盘。离开编辑器时立刻保存，最后一笔写入排在前一笔之后。
@ObservedV2
export class DraftFile<T> {
  @Trace problem: string = ''
  private readonly records: AccountRecords
  private readonly key: string
  private timer?: number
  private staged?: T
  private pending: Promise<void> = Promise.resolve()

  constructor(records: AccountRecords, key: string) {
    this.records = records
    this.key = key
  }

  read(): T | undefined {
    return this.records.read<T>(this.key)
  }

  schedule(value: T | undefined): void {
    clearTimeout(this.timer)
    this.staged = value
    this.timer = setTimeout(() => this.flush(), 450)
  }

  flush(): Promise<void> {
    return this.timer !== undefined || this.problem ? this.write(this.staged) : this.pending
  }

  write(value: T | undefined): Promise<void> {
    clearTimeout(this.timer)
    this.timer = undefined
    this.staged = value
    this.pending = this.pending.then(async () => {
      if (value === undefined) {
        await this.records.remove(this.key)
      } else {
        await this.records.write(this.key, value)
      }
      this.problem = ''
    }).catch(() => {
      this.problem = value === undefined ? phrase($r('app.string.core_clear_draft')) : phrase($r('app.string.core_save_draft'))
    })
    return this.pending
  }
}
