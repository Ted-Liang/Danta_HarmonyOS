import { common } from '@kit.AbilityKit'
import { relationalStore } from '@kit.ArkData'

export interface StoredItem<T> {
  key: string
  value: T
}

// 草稿和课表可能超过单条偏好的长度。每行独立保存，列表按最后修改时间排列。
export class AccountRecords {
  private readonly db: relationalStore.RdbStore
  private readonly owner: string

  constructor(context: common.Context, service: string, owner: string) {
    this.owner = owner
    this.db = relationalStore.getRdbStoreSync(context, {
      name: service + '.db', securityLevel: relationalStore.SecurityLevel.S3
    })
    this.db.executeSync('CREATE TABLE IF NOT EXISTS records (' +
      'owner TEXT, item TEXT, value TEXT, changed INTEGER, PRIMARY KEY(owner,item))')
  }

  read<T>(key: string): T | undefined {
    const rows = this.db.querySqlSync('SELECT value FROM records WHERE owner=? AND item=?', [this.owner, key])
    try {
      return rows.goToNextRow() ? JSON.parse(rows.getString(0)) as T : undefined
    } finally {
      rows.close()
    }
  }

  list<T>(prefix: string): StoredItem<T>[] {
    const rows = this.db.querySqlSync('SELECT item,value FROM records WHERE owner=? AND item LIKE ? ORDER BY changed DESC',
      [this.owner, prefix + '%'])
    const items: StoredItem<T>[] = []
    try {
      while (rows.goToNextRow()) {
        items.push({ key: rows.getString(0), value: JSON.parse(rows.getString(1)) as T })
      }
      return items
    } finally {
      rows.close()
    }
  }

  count(prefix: string): number {
    const result = this.db.querySqlSync('SELECT COUNT(*) FROM records WHERE owner=? AND item LIKE ?',
      [this.owner, prefix + '%'])
    try {
      result.goToNextRow()
      return result.getLong(0)
    } finally {
      result.close()
    }
  }

  async write<T>(key: string, value: T): Promise<void> {
    await this.db.execute('INSERT OR REPLACE INTO records(owner,item,value,changed) VALUES(?,?,?,?)',
      [this.owner, key, JSON.stringify(value), Date.now()])
  }

  async remove(key: string): Promise<void> {
    await this.db.execute('DELETE FROM records WHERE owner=? AND item=?', [this.owner, key])
  }
}
