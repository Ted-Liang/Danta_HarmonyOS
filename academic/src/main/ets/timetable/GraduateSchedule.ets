import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, readJson, ServiceFailure, webVpnLogin } from 'core'
import { ScheduleData } from './Timetable'
import { Course, periods } from './Course'

// 学校为 yjsxk.fudan.edu.cn 提供的 WebVPN 入口。
const service = 'https://webvpn.fudan.edu.cn/http/77726476706e69737468656265737421e9fd52842c7e6e457a0987e29d51367bba7b'
const address = service + '/yjsxkapp/sys/xsxkappfudan/xsxkCourse/loadKbxx.do'

interface ClassPeriod {
  JSXM?: string
  KCMC: string
  JASMC?: string
  ZCBH: string
  XQ: number
  KSJCDM: number
}

interface GraduateTable {
  results: ClassPeriod[]
}

export function graduateCourses(table: GraduateTable): Course[] {
  return table.results.map((row: ClassPeriod): Course => {
    if (row.KSJCDM < 1 || row.KSJCDM > periods.length) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.academic_period_error')))
    }
    const weeks: number[] = []
    // 研究生课表每行表示一节，位串的首位就是第一周。
    for (let i = 0; i < row.ZCBH.length; i++) {
      if (row.ZCBH[i] === '1') {
        weeks.push(i + 1)
      }
    }
    return { id: row.KCMC, code: '', name: row.KCMC, teachers: row.JSXM ? [row.JSXM] : [],
      room: row.JASMC ?? '', weekday: row.XQ, weeks, slots: [row.KSJCDM], manual: false }
  })
}

export async function graduateSchedule(client: CampusClient): Promise<ScheduleData> {
  const response = await client.query(phrase($r('app.string.academic_grad_table')),
    new rcp.Request(address + '?_=' + Date.now()), webVpnLogin)
  return { courses: graduateCourses(readJson<GraduateTable>(response)), updated: Date.now() }
}
