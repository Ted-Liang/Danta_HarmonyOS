import { common } from '@kit.AbilityKit'
import { AccountStore, campusDay, CampusClient, failureText, Query, Student, VerificationRequired } from 'core'
import { currentReading, pageSize, Reading, Room, roomKey, usagePage } from './Electricity'
import { ElectricityHistory, PowerData } from './ElectricityHistory'

@ObservedV2
export class RoomLog {
  readonly room: Room
  readonly history: ElectricityHistory
  readonly records: Query<PowerData>
  private readonly client: CampusClient
  @Trace failure?: Error
  @Trace private pending?: Promise<void>

  constructor(room: Room, history: ElectricityHistory, client: CampusClient) {
    this.room = room
    this.history = history
    this.client = client
    this.records = new Query<PowerData>(() => history.read(room))
  }

  get syncing(): boolean {
    return this.pending !== undefined
  }

  sync(full: boolean = false): Promise<void> {
    if (!this.pending) {
      this.pending = this.update(full).finally(() => this.pending = undefined)
    }
    return this.pending
  }

  private async update(full: boolean): Promise<void> {
    this.failure = undefined
    try {
      const last = full ? undefined : await this.history.latestBill(this.room)
      if (last !== undefined && last >= campusDay() - 1) {
        return
      }
      const seen = new Set<string>()
      let offset = 0
      while (true) {
        const page = await usagePage(this.client, this.room, offset)
        if (!page.first || seen.has(page.first)) {
          break
        }
        seen.add(page.first)
        await this.history.settle(this.room, page.daily)
        // 同一页可能混有往年的寝室，偏移量按原始条数递增。
        offset += page.length
        if (last !== undefined && page.daily.some((p) => campusDay(p.at) <= last)) {
          break
        }
        if (page.total !== undefined ? offset >= page.total : page.length < pageSize) {
          break
        }
      }
    } catch (error) {
      this.failure = error as Error
    } finally {
      if (this.records.value || this.records.loading) {
        await this.records.refresh()
      }
    }
  }
}

@ObservedV2
export class PowerAccount {
  readonly meter: Query<Reading>
  @Trace log?: RoomLog
  private readonly client: Student
  private readonly history: ElectricityHistory

  constructor(context: common.UIAbilityContext, client: Student, store: AccountStore) {
    this.client = client
    this.history = new ElectricityHistory(context, client.studentId)
    const previous = store.read<Reading>('meter')
    if (previous) {
      this.log = new RoomLog(previous.room, this.history, client)
    }
    this.meter = new Query<Reading>(async () => {
      const reading = await currentReading(client)
      await this.history.record(reading)
      await store.write('meter', reading)
      this.select(reading.room)
      return reading
    }, previous)
  }

  get failure(): Error | undefined {
    return this.meter.failure ?? this.log?.failure
  }

  get problem(): string {
    return this.failure ? failureText(this.failure) : ''
  }

  async verify(): Promise<void> {
    const challenge = this.failure
    if (challenge instanceof VerificationRequired && await challenge.verify()) {
      if (this.meter.failure) {
        await this.refresh()
      } else {
        await this.log?.sync(true)
      }
    }
  }

  async refresh(full: boolean = false): Promise<void> {
    await this.meter.refresh()
    if (this.log && !this.meter.failure) {
      await this.log.sync(full)
    }
  }

  private select(room: Room): void {
    if (!this.log || roomKey(this.log.room) !== roomKey(room)) {
      this.log = new RoomLog(room, this.history, this.client)
    }
  }
}
