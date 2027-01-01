import { Reader } from '../library/Reader'
import { CardTransition } from './CardTransition'
import { BoardEditor } from './BoardEditor'
import { common } from '@kit.AbilityKit'
import { CampusClock, AccountStore, CampusClient, FailureKind, Preference, Query, ServiceFailure, Student } from 'core'
import { BuildingDay, Classrooms } from '../classroom/BuildingDay'
import { DiningArea, diningTraffic } from '../dining/Dining'
import { PowerAccount } from '../electricity/PowerAccount'
import { Exercise, exerciseRecords } from '../exercise/Exercise'
import { Branch, libraryOccupancy } from '../library/LibraryOccupancy'
import { AcademicNotices } from '../notices/AcademicNotices'
import { Announcements } from '../notices/Announcements'
import { Shuttles } from '../shuttle/Shuttles'
import { Wallet } from '../wallet/Wallet'
import { Campus, CampusSelection } from './CampusChoice'
import { Access, readAccess } from './WelcomeCard'
import { Card, cardPreference, Layout, Service } from './CardOrder'

export class CampusHome {
  readonly motion = new CardTransition()
  readonly services: CampusClient
  readonly name: string
  readonly clock: CampusClock
  readonly selection: CampusSelection
  readonly editor: BoardEditor
  private readonly layout: Preference<Layout>
  readonly bus: Shuttles
  readonly wallet: Wallet
  readonly power: PowerAccount
  readonly classrooms: Classrooms
  readonly reader: Reader
  readonly occupancy: Query<Branch[]>
  readonly notices: AcademicNotices
  readonly announcements: Announcements
  readonly traffic: Query<DiningArea[]>
  readonly access: Query<Access[]>
  readonly exercise: Query<Exercise>

  constructor(context: common.UIAbilityContext, student: Student, services: CampusClient,
    store: AccountStore, clock: CampusClock) {
    this.services = services
    this.name = student.name
    this.clock = clock
    this.selection = new CampusSelection(store)
    this.layout = cardPreference(store)
    this.editor = new BoardEditor(this.layout)
    this.bus = new Shuttles(student, clock, this.selection)
    this.wallet = new Wallet(student, store)
    this.power = new PowerAccount(context, student, store)
    this.classrooms = new Classrooms(services, store)
    this.reader = new Reader(services)
    this.occupancy = new Query<Branch[]>(() => libraryOccupancy(services))
    this.notices = new AcademicNotices(services, student.graduate)
    this.announcements = new Announcements(services)
    this.traffic = new Query<DiningArea[]>(() => diningTraffic(student))
    this.access = new Query<Access[]>(() => readAccess(student))
    this.exercise = new Query<Exercise>(() => exerciseRecords(student))
  }

  get campus(): Campus {
    return this.selection.campus
  }

  get building(): BuildingDay {
    return this.classrooms.at(this.campus, this.clock.today)
  }

  get offline(): boolean {
    if (!this.showsClassrooms) {
      return false
    }
    const error = this.building.rooms.failure
    return error instanceof ServiceFailure && error.kind === FailureKind.CampusNetwork
  }

  private get showsClassrooms(): boolean {
    return this.layout.value.cards.some((card: Card) => card.service === Service.Classrooms)
  }

  async choose(campus: Campus): Promise<void> {
    if (this.campus !== campus) {
      await this.selection.choose(campus)
      if (this.showsClassrooms) {
        await this.building.rooms.refresh()
      }
    }
  }

  async saveLayout(): Promise<void> {
    const added = await this.editor.finish()
    await Promise.all(added.map((service: Service) => this.load(service)))
  }

  async refresh(): Promise<void> {
    this.classrooms.startDay(this.clock.today)
    await Promise.all(this.layout.value.cards.map((card: Card) => this.load(card.service)))
  }

  private async load(service: Service): Promise<void> {
    switch (service) {
      case Service.Shuttle:
        return this.bus.today.refresh()
      case Service.Balance:
        await this.wallet.refresh()
        return
      case Service.Electricity:
        return this.power.refresh()
      case Service.Classrooms:
        return this.building.rooms.refresh()
      case Service.Library:
        return this.occupancy.refresh()
      case Service.Notices:
        return this.notices.latest.refresh()
      case Service.Dining:
        return this.traffic.refresh()
      case Service.Access:
        return this.access.refresh()
      case Service.Exercise:
        return this.exercise.refresh()
    }
  }
}
