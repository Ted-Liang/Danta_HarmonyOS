import { rcp } from '@kit.RemoteCommunicationKit'
import { CampusClient, FailureKind, jsonRequest, phrase, plainText, Query, readJson, ServiceFailure } from 'core'

export const gateway = 'https://fdulspgw.fudan.edu.cn'
const size = 20

interface SearchField {
  field: string
  matchType: string
  value: string
  operator: string
  noTransaction: boolean
}

interface SearchRequest {
  resourceType: number
  pageSize: number
  pageNum: number
  searchConditions: SearchField[]
  orderByField: string
  orderByType: string
  aiQuery: boolean
  aiMinimumShouldMatch: string
  publicationYearFrom: string
  publicationYearTo: string
}

interface CatalogPage<T> {
  list?: T[] | null
  records?: T[]
  total?: number
  totalCount?: number
}

interface Response<T> {
  code: number
  data: T
  msg?: string
  message?: string
}

export async function libraryData<T>(client: CampusClient, request: rcp.Request): Promise<T> {
  const label = phrase($r('app.string.campus_catalog'))
  const result = readJson<Response<T>>(await client.query(label, request))
  if (result.code !== 200) {
    const kind = result.code === 401 || result.code === 403 ? FailureKind.SignIn : FailureKind.Rejected
    throw new ServiceFailure(kind, result.msg || result.message || phrase($r('app.string.campus_unavailable')))
  }
  return result.data
}

export function pageItems<T>(page: CatalogPage<T>): T[] | undefined {
  // 借阅历史可能返回 list: null 且省略总数。只有总数为零才能据此显示空列表。
  return page.list ?? page.records ?? ((page.total ?? page.totalCount) === 0 ? [] : undefined)
}

export interface Book {
  docId: string
  resource_ztm: string
  resource_zrz_arr?: string[]
  resource_cbz?: string
  resource_cbrq?: string
  publication_year_int?: number
  resource_isbn_arr?: string[]
}

export interface Copy {
  id: string
  barcode: string
  temporaryLibraryCode: string
  temporaryLocationCode: string
  requestFlag?: boolean
  temporaryLibraryName: string
  temporaryLocationName: string
  callNo: string
  itemStatusName: string
  volumeInfo?: string
}

export function titleOf(book: Book): string {
  // 书目接口用 em 标出命中词，去掉标记时保留书名原来的间距。
  return plainText(book.resource_ztm.replace(/<\/?em>/gi, ''))
}

export function edition(book: Book): string {
  return [book.resource_zrz_arr?.join('、'), plainText(book.resource_cbz ?? ''),
    book.publication_year_int ?? book.resource_cbrq].filter(Boolean).join(' · ')
}

@ObservedV2
export class Catalog<T> {
  readonly page: Query<T[]>
  @Trace more = true
  private number = 1

  constructor(client: CampusClient, request: (page: number) => rcp.Request, limit: number = size) {
    this.page = new Query<T[]>(async () => {
      const result = await libraryData<CatalogPage<T>>(client, request(this.number))
      const rows = result && pageItems(result)
      if (!rows) {
        throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_library_missing')))
      }
      const total = result.total ?? result.totalCount
      this.more = rows.length > 0 && (total === undefined ? rows.length === limit : this.number * limit < total)
      this.number++
      return (this.page.value ?? []).concat(rows)
    })
  }
}

export function searchBooks(client: CampusClient, title: string): Catalog<Book> {
  return new Catalog<Book>(client, (page: number) => {
    const body: SearchRequest = {
      resourceType: 1, pageSize: size, pageNum: page,
      searchConditions: [{ field: 'resource_ztm', matchType: 'contains', value: title, operator: 'AND', noTransaction: false }],
      orderByField: 'similarity', orderByType: 'desc', aiQuery: false, aiMinimumShouldMatch: '70%',
      publicationYearFrom: '', publicationYearTo: ''
    }
    return jsonRequest(gateway + '/urdh/open-api/opac/search/advanced', 'POST', body)
  })
}

export function holdings(client: CampusClient, book: Book): Catalog<Copy> {
  const url = gateway + '/alsp/open-api/opac/v2/holdings?catalogueId=' + encodeURIComponent(book.docId) +
    '&loanTypeCode=&display=true&pageSize=' + size + '&pageNo='
  return new Catalog<Copy>(client, (page: number) => jsonRequest(url + page, 'GET'))
}
