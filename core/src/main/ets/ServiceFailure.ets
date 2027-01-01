import { phrase } from './Strings'

export enum FailureKind {
  Connection,
  CampusNetwork,
  SignIn,
  Verification,
  Rejected,
  Response
}

export class ServiceFailure extends Error {
  readonly kind: FailureKind

  constructor(kind: FailureKind, message: string) {
    super(message)
    this.kind = kind
  }
}

// 验证随本次查询返回，只有用户点了对应服务的按钮才打开学校网页。
export class VerificationRequired extends ServiceFailure {
  readonly verify: () => Promise<boolean>

  constructor(message: string, verify: () => Promise<boolean>) {
    super(FailureKind.Verification, message)
    this.verify = verify
  }
}

export function failureText(error: Error): string {
  return error instanceof ServiceFailure ? error.message : phrase($r('app.string.core_failed'))
}
