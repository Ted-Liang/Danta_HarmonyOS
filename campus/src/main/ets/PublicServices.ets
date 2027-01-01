import { rcp } from '@kit.RemoteCommunicationKit'
import { phrase, CampusClient, Connection, FailureKind, Network, ServiceFailure } from 'core'

// 教室占用、在馆人数和公告均公开查询，使用独立于校园登录的连接。
export class PublicServices implements CampusClient {
  private readonly connection: Connection

  constructor(network: Network) {
    this.connection = new Connection(network)
  }

  async query(action: string, request: rcp.Request): Promise<rcp.Response> {
    const intranet = request.url.hostname === '10.64.130.6'
    if (intranet) {
      request.configuration = { transfer: { timeout: { connectMs: 3000, transferMs: 6000 }, autoRedirect: false } }
    }
    const response = await this.connection.send(action, request)
    if (response.statusCode >= 300) {
      throw new ServiceFailure(FailureKind.Rejected, action + '  ' + phrase($r('app.string.campus_unavailable')))
    }
    return response
  }

  close(): void {
    this.connection.close()
  }
}
