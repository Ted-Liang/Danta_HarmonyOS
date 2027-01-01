import { FailureKind, ServiceFailure } from './ServiceFailure'

export enum Delivery {
  Editing,
  Sending,
  Sent,
  Unconfirmed
}

// 请求已发出但结果丢失时，重复提交可能产生重复内容。
export function afterFailure(error: Error): Delivery {
  if (error instanceof ServiceFailure && (error.kind === FailureKind.Connection || error.kind === FailureKind.Response)) {
    return Delivery.Unconfirmed
  }
  return Delivery.Editing
}
