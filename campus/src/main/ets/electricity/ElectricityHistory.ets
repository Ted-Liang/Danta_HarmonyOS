import { common } from '@kit.AbilityKit'
import { relationalStore } from '@kit.ArkData'
import { campusDay, Day } from 'core'
import { PowerPoint, Reading, Room, roomKey } from './Electricity'

export interface PowerData {
  daily: PowerPoint[]
  readings: PowerPoint[]
}

export interface Archive extends PowerData {
  version: number
  owner: string
  room: Room
}

enum Source {
  Bill,
  Meter
}

export class ElectricityHistory {
  readonly owner: string
  private readonly db: Promise<relationalStore.RdbStore>

  constructor(context: common.UIAbilityContext, owner: string) {
    this.owner = owner
    this.db = openHistory(context)
  }

  async read(room: Room): Promise<PowerData> {
    const db = await this.db
    const rows = await db.querySql('SELECT source,stamp,kwh FROM electricity WHERE owner=? AND room=? ORDER BY stamp',
      [this.owner, roomKey(room)])
    const data: PowerData = { daily: [], readings: [] }
    try {
      while (rows.goToNextRow()) {
        const group = rows.getLong(0) === Source.Bill ? data.daily : data.readings
        group.push({ at: rows.getLong(1), kWh: rows.getDouble(2) })
      }
    } finally {
      rows.close()
    }
    return data
  }

  async latestBill(room: Room): Promise<Day | undefined> {
    const db = await this.db
    const rows = await db.querySql('SELECT stamp FROM electricity WHERE owner=? AND room=? AND source=? ' +
      'ORDER BY stamp DESC LIMIT 1', [this.owner, roomKey(room), Source.Bill])
    try {
      return rows.goToNextRow() ? campusDay(rows.getLong(0)) : undefined
    } finally {
      rows.close()
    }
  }

  async record(reading: Reading): Promise<void> {
    const db = await this.db
    await db.insert('electricity', this.row(roomKey(reading.room), Source.Meter, reading),
      relationalStore.ConflictResolution.ON_CONFLICT_REPLACE)
  }

  async settle(room: Room, daily: PowerPoint[]): Promise<void> {
    await this.merge(room, { daily, readings: [] }, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE)
  }

  // 备份只补空缺。预览期间学校刚更正的记录也应保留。
  async restore(room: Room, extra: PowerData): Promise<void> {
    await this.merge(room, extra, relationalStore.ConflictResolution.ON_CONFLICT_IGNORE)
  }

  private row(room: string, source: Source, point: PowerPoint): relationalStore.ValuesBucket {
    return { owner: this.owner, room, source, stamp: point.at, kwh: point.kWh }
  }

  private async merge(room: Room, data: PowerData, policy: relationalStore.ConflictResolution): Promise<void> {
    const key = roomKey(room)
    const values = data.daily.map((p: PowerPoint) => this.row(key, Source.Bill, p))
      .concat(data.readings.map((p: PowerPoint) => this.row(key, Source.Meter, p)))
    if (!values.length) {
      return
    }
    const db = await this.db
    const transaction = await db.createTransaction()
    try {
      await transaction.batchInsertWithConflictResolution('electricity', values, policy)
      await transaction.commit()
    } catch (error) {
      await transaction.rollback()
      throw error as Error
    }
  }
}

async function openHistory(context: common.UIAbilityContext): Promise<relationalStore.RdbStore> {
  const db = await relationalStore.getRdbStore(context, {
    name: 'electricity.db', securityLevel: relationalStore.SecurityLevel.S3
  })
  await db.executeSql('CREATE TABLE IF NOT EXISTS electricity (' +
    'owner TEXT, room TEXT, source INTEGER, stamp INTEGER, kwh REAL, PRIMARY KEY (owner,room,source,stamp))')
  return db
}
