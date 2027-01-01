import { ServiceCookies } from './ServiceCookies'

export interface Verification {
  address: string
  service: string
  cookies: ServiceCookies
  complete: (success: boolean) => void
}

export type Verify = (challenge: Verification) => void
