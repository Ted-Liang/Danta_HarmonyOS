import { rcp } from '@kit.RemoteCommunicationKit'
import { url } from '@kit.ArkTS'
import { campusDay, dateKey, Day, CampusClient, FailureKind, jsonRequest, phrase, ServiceFailure } from 'core'
import { Catalog, Copy, gateway, libraryData } from './Catalog'

const callback = 'https://opac.fudan.edu.cn/#/redirect'
const api = gateway + '/alsp/open-api'
export const readerLogin = 'https://fdulib.a-lsp.com/authServer/?target=true&response_type=code&loginType=member' +
  '&client_id=rfid&redirect_uri=' + encodeURIComponent(callback)

export function authorizationCode(address: string): string | undefined {
  if (!address.startsWith(callback + '?')) {
    return undefined
  }
  return new url.URLParams(address.slice(callback.length + 1)).get('code') || undefined
}

interface Access {
  access_token: string
  expires_in: number
}

interface Volume {
  title: string
  author?: string
}

export interface Loan {
  loanLog: LoanLog
  itemInfo?: LoanInfo
  circulationLoanPolicy?: LoanPolicy
}

interface LoanPolicy {
  renewalCount: number
}

interface LoanInfo {
  instance?: Volume
  item?: CopyInfo
}

interface CopyInfo {
  barcode: string
  temporaryLocationName?: string
}

interface LoanLog {
  itemBarcode?: string
  dueDate: string
  renewalCount: number
}

export interface LoanHistory {
  catalogueInstance?: Volume
  itemBarcode: string
  loanDate: string
  returnDate?: string
}

export interface HoldTarget {
  title: string
  copy: Copy
}

export function canRequest(copy: Copy): boolean {
  return copy.requestFlag !== false && !!copy.barcode && !!copy.temporaryLibraryCode && !!copy.temporaryLocationCode
}

export interface Reservation {
  id: number
  itemBarcode: string
  instance?: Volume
  status: string
  pickupLocation: string
  pickUpLocationName?: string
  expectDate?: string
}

interface RequestPage {
  range: number
  pageSize: number
  pageNo: number
}

interface Item {
  itemBarcode: string
}

interface Cancel {
  requestId: number
}

interface RequestPolicy {
  requestDateRange: number
}

export interface Pickup {
  name: string
  code: string
}

interface PickupList {
  available: Pickup[]
}

export interface PickupOptions {
  locations: Pickup[]
  lastDay: Day
}

interface Hold extends Item {
  expectDate: string
  pickupLocation: string
  allowReplace: string
}

interface Profile {
  barcode: string
}

interface Renewal {
  itemBarcode: string
  userBarcode: string
}

export function barcode(loan: Loan): string {
  return loan.itemInfo?.item?.barcode || loan.loanLog.itemBarcode || ''
}

export function canRenew(loan: Loan): boolean {
  const limit = loan.circulationLoanPolicy?.renewalCount
  return !!barcode(loan) && (limit === undefined || loan.loanLog.renewalCount < limit)
}

// 读者授权属于当前校园账号，令牌只随这份校园会话存活。
@ObservedV2
export class Reader {
  private readonly client: CampusClient
  @Trace private token = ''
  private expires = 0

  constructor(client: CampusClient) {
    this.client = client
  }

  get authorized(): boolean {
    return !!this.token && Date.now() < this.expires
  }

  signInAgain(): void {
    this.token = ''
  }

  async authorize(code: string): Promise<void> {
    const target = api + '/openapi/oauth2/getToken?client_id=rfid&code=' + encodeURIComponent(code) +
      '&grant_type=authorization_code'
    const access = await libraryData<Access>(this.client, jsonRequest(target, 'GET'))
    if (!access?.access_token) {
      throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.campus_verify')))
    }
    this.expires = Date.now() + access.expires_in * 1000
    this.token = access.access_token
  }

  current(): Catalog<Loan> {
    return new Catalog<Loan>(this.client, (page: number) =>
      this.request('/elib5/getReaderCurrentLoan?pageSize=20&pageNo=' + page))
  }

  history(): Catalog<LoanHistory> {
    return new Catalog<LoanHistory>(this.client, (page: number) =>
      this.request('/elib5/v2/getReaderHistoryLoan?pageSize=10&pageNo=' + page), 10)
  }

  async renew(loan: Loan): Promise<void> {
    const profile = await libraryData<Profile>(this.client, this.request('/elib5/getReaderInfo'))
    const body: Renewal = { userBarcode: profile.barcode, itemBarcode: barcode(loan) }
    await libraryData<void>(this.client, this.request('/elib5/renewLoan', body))
  }

  reservations(previous: boolean): Catalog<Reservation> {
    return new Catalog<Reservation>(this.client, (page: number) => {
      const query: RequestPage = { range: previous ? 1 : 0, pageSize: 20, pageNo: page }
      return this.request('/elib5/searchReaderRequest', query)
    })
  }

  async pickupOptions(copy: Copy): Promise<PickupOptions> {
    const item: Item = { itemBarcode: copy.barcode }
    const policy = await libraryData<RequestPolicy>(this.client, this.request('/elib5/selectRequestDays', item))
    const path = '/system/location/canPickupSimpleList?libraryCode=' + encodeURIComponent(copy.temporaryLibraryCode) +
      '&locationCode=' + encodeURIComponent(copy.temporaryLocationCode)
    const pickup = await libraryData<PickupList>(this.client, this.request(path))
    return { locations: pickup.available, lastDay: campusDay() + policy.requestDateRange }
  }

  reserve(copy: Copy, pickup: Pickup, until: Day, replace: boolean): Promise<void> {
    const hold: Hold = { itemBarcode: copy.barcode, expectDate: dateKey(until),
      pickupLocation: pickup.code, allowReplace: replace ? '1' : '0' }
    return libraryData<void>(this.client, this.request('/elib5/addRequest', hold))
  }

  cancel(reservation: Reservation): Promise<void> {
    const data: Cancel = { requestId: reservation.id }
    return libraryData<void>(this.client, this.request('/elib5/cancelRequest', data))
  }

  private request(path: string, data?: Object): rcp.Request {
    if (!this.authorized) {
      throw new ServiceFailure(FailureKind.SignIn, phrase($r('app.string.campus_verify')))
    }
    const headers: rcp.RequestHeaders = {
      'access_token': this.token, 'Referer': 'https://opac.fudan.edu.cn/', 'Content-Type': 'application/json'
    }
    const request = new rcp.Request(api + path, data ? 'POST' : 'GET', headers,
      data ? JSON.stringify(data) : undefined)
    request.configuration = { transfer: { autoRedirect: false } }
    return request
  }
}
