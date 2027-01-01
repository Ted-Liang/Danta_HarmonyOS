import { rcp } from '@kit.RemoteCommunicationKit'
import {
  phrase, atTime, campusDay, CampusClient, dateKey, Day,
  dayFrom, FailureKind, plainText, ServiceFailure
} from 'core'

const payment = 'https://ecard.fudan.edu.cn/epay'
const statement = payment + '/consume/index'

export interface Balance {
  amount: string
  readAt: number
  first?: Day
}

export interface MoneyPoint {
  at: number
  cents: number
}

export interface Transaction extends MoneyPoint {
  type: string
  merchant: string
}

export function signedAmount(cents: number): string {
  return (cents < 0 ? '−' : '+') + (Math.abs(cents) / 100).toFixed(2)
}

export function readBalance(html: string): string {
  const paragraph = html.match(/<[^>]*\bpayway-box-bottom-item\b[^>]*>\s*<p\b[^>]*>([\s\S]*?)<\/p>/i)
  const amount = plainText(paragraph?.[1] ?? '').replace(/,/g, '').match(/-?\d+(?:\.\d+)?/)
  if (!amount) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_balance_error')))
  }
  return Number(amount[0]).toFixed(2)
}

export async function currentBalance(client: CampusClient): Promise<Balance> {
  const response = await client.query(phrase($r('app.string.campus_balance')),
    new rcp.Request(payment + '/myepay/index'), payment)
  return { amount: readBalance(response.toString() ?? ''), readAt: Date.now() }
}

export function readTransactions(xml: string): Transaction[] {
  const body = xml.match(/<tbody\b[^>]*>([\s\S]*?)<\/tbody>/i)
  if (!body) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_ledger_error')))
  }
  const result: Transaction[] = []
  for (const row of body[1].match(/<tr\b[^>]*>[\s\S]*?<\/tr>/gi) ?? []) {
    const cells = row.match(/<td\b[^>]*>[\s\S]*?<\/td>/gi)?.map(plainText)
    if (!cells || cells.length === 1 && /colspan|无记录|暂无|没有|无数据|无交易/i.test(row)) {
      continue
    }
    const time = cells[0].match(/(\d{4}[.\/-]\d\d[.\/-]\d\d)\s*(\d\d):(\d\d)(?::(\d\d))?/)
    const amount = cells[3]?.replace(/[¥￥元,，\s]/g, '').match(/^([+−-]?)(\d+)(?:\.(\d{1,2}))?$/)
    if (!time || !amount) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_ledger_invalid')))
    }
    const day = dayFrom(time[1].replace(/[.\/]/g, '-'))
    const at = atTime(day, Number(time[2]) * 60 + Number(time[3])) + Number(time[4] ?? '0') * 1000
    const type = cells[1]
    const credit = amount[1] === '+' || (!amount[1] && /充值|退款|退费|补助|收入|转入|补贴/.test(type))
    const cents = Number(amount[2]) * 100 + Number((amount[3] ?? '').padEnd(2, '0'))
    result.push({ type, merchant: cells[2], at, cents: credit ? cents : -cents })
  }
  return result
}

export async function transactions(client: CampusClient, first: Day, last: Day): Promise<Transaction[]> {
  const form = await client.query(phrase($r('app.string.campus_statement')), new rcp.Request(statement), payment)
  const meta = form.toString()?.match(/<meta\b[^>]*>/gi)?.find((tag: string) => /\bname=["']_csrf["']/i.test(tag))
  const token = meta?.match(/\bcontent=["']([^"']+)["']/i)?.[1]
  if (!token) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_statement_error')))
  }
  const items: Transaction[] = []
  let pages = 1
  for (let page = 1; page <= pages; page++) {
    const data = new rcp.Form({
      'aaxmlrequest': 'true', 'pageNo': String(page), 'tabNo': '1', 'pager.offset': '10', 'tradename': '',
      'starttime': dateKey(first), 'endtime': dateKey(last), 'timetype': '1',
      '_tradedirect': 'on', '_csrf': token
    })
    const request = new rcp.Request(payment + '/consume/query', 'POST', {
      'origin': 'https://ecard.fudan.edu.cn', 'referer': statement, 'accept': 'text/xml'
    }, data)
    const response = await client.query(phrase($r('app.string.campus_transactions')), request, payment)
    const xml = response.toString() ?? ''
    if (page === 1) {
      pages = Number(xml.match(/<\/b>\s*\/\s*(\d+)\s*页/i)?.[1] ?? '1')
    }
    items.push(...readTransactions(xml))
  }
  return items.filter((item: Transaction) => campusDay(item.at) >= first && campusDay(item.at) <= last)
    .sort((a: Transaction, b: Transaction) => a.at - b.at)
}
