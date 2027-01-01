import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, plainText, ServiceFailure } from 'core'

export const exerciseGuide = 'https://fdtyjw.fudan.edu.cn/sportscore/'

export interface Exercise {
  counts: Activity[]
  results: Result[]
}

export interface Activity {
  name: string
  count: number
}

export interface Result {
  name: string
  result: string
  score: string
  comment: string
}

// 体育部按主表第 6 行和第 26 行分放考勤与成绩，内层表格也包含 tr。
function sections(table: string): string[] {
  const lines: string[] = []
  const marker = /<\/?tr\b[^>]*>/gi
  let depth = 0
  let start = 0
  let tag = marker.exec(table)
  while (tag) {
    if (tag[0].startsWith('</')) {
      depth--
      if (depth === 0) {
        lines.push(table.slice(start, tag.index))
      }
    } else {
      if (depth === 0) {
        start = marker.lastIndex
      }
      depth++
    }
    tag = marker.exec(table)
  }
  return lines
}

function cells(row: string): string[] {
  return (row.match(/<td\b[^>]*>[\s\S]*?<\/td>/gi) ?? []).map(plainText)
}

export async function exerciseRecords(client: CampusClient): Promise<Exercise> {
  const request = new rcp.Request('https://fdtyjw.fudan.edu.cn/sportScore/stScore.aspx')
  const html = (await client.query(phrase($r('app.string.campus_exercise')), request)).toString() ?? ''
  const start = html.search(/\bid=["']pAll["']/i)
  if (start < 0) {
    throw new ServiceFailure(FailureKind.Rejected, phrase($r('app.string.campus_pe')))
  }
  const rows = sections(html.slice(start))
  const counts: Activity[] = []
  const results: Result[] = []
  for (const row of sections(rows[5] ?? '')) {
    const items = cells(row)
    for (let i = 0; i + 1 < items.length; i += 2) {
      if (/^\d+$/.test(items[i + 1])) {
        counts.push({ name: items[i].replace('：', ''), count: Number(items[i + 1]) })
      }
    }
  }
  for (const row of sections(rows[25] ?? '')) {
    const parts = cells(row)
    if (parts.length >= 5) {
      results.push({ name: parts[1], result: parts[2], score: parts[3], comment: parts[4] })
    }
  }
  return { counts, results }
}
