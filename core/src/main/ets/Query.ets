import { FailureKind, failureText, ServiceFailure, VerificationRequired } from './ServiceFailure'

// 同一份数据的卡片和详情共用请求，刷新期间保留上次读数。
@ObservedV2
export class Query<T> {
  @Trace value?: T
  @Trace failure?: Error
  @Trace private pending?: Promise<void>
  private readonly fetch: () => Promise<T>

  constructor(fetch: () => Promise<T>, initial?: T) {
    this.fetch = fetch
    this.value = initial
  }

  get problem(): string {
    return this.failure ? failureText(this.failure) : ''
  }

  get loading(): boolean {
    return this.pending !== undefined
  }

  get needsVerification(): boolean {
    return this.failure instanceof VerificationRequired
  }

  get needsLogin(): boolean {
    return this.failure instanceof ServiceFailure && this.failure.kind === FailureKind.SignIn
  }

  async retry(): Promise<void> {
    if (this.failure instanceof VerificationRequired && !await this.failure.verify()) {
      return
    }
    await this.refresh()
  }

  refresh(): Promise<void> {
    if (!this.pending) {
      this.failure = undefined
      this.pending = this.fetch().then((value: T) => {
        this.value = value
      }).catch((error: Error) => {
        this.failure = error
      }).finally(() => {
        this.pending = undefined
      })
    }
    return this.pending
  }
}
