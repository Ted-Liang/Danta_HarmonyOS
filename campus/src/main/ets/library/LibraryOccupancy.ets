import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, FailureKind, readJson, ServiceFailure } from 'core'
import { Campus } from '../board/CampusChoice'

export interface Branch {
  campus: Campus
  name: Resource
  count?: number
}

interface Statistic {
  campusName: string
  inNum: string | number
}

interface Occupancy {
  data: Statistic[]
}

interface Library {
  campus: Campus
  code: string
  name: Resource
}

const branches: Library[] = [
  { campus: Campus.Handan, code: '文科馆', name: $r('app.string.campus_arts') },
  { campus: Campus.Handan, code: '理科馆', name: $r('app.string.campus_science') },
  { campus: Campus.Fenglin, code: '医科馆', name: $r('app.string.campus_med') },
  { campus: Campus.Fenglin, code: '医科馆 B1', name: $r('app.string.campus_med_b1') },
  { campus: Campus.Jiangwan, code: '江湾馆', name: $r('app.string.campus_jiangwan_library') },
  { campus: Campus.Zhangjiang, code: '张江馆', name: $r('app.string.campus_zhangjiang_library') }
]

function branchName(name: string): string {
  return name.replace(/\s/g, '').replace('校区', '').replace('图书馆', '馆').toUpperCase()
}

export async function libraryOccupancy(client: CampusClient): Promise<Branch[]> {
  const url = 'https://mlibrary.fudan.edu.cn/api/common/h5/getspaceseat'
  const response = await client.query(phrase($r('app.string.campus_library_count')),
    new rcp.Request(url, 'POST', { 'content-type': 'application/json' }))
  const items = readJson<Occupancy>(response).data
  if (!items) {
    throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.campus_library_error')))
  }
  return branches.map((branch: Library): Branch => {
    const record = items.find((row: Statistic) => branchName(row.campusName) === branchName(branch.code))
    const count = record?.inNum
    return { campus: branch.campus, name: branch.name,
      count: count != null && String(count).trim() && Number(count) >= 0 ? Number(count) : undefined }
  })
}
