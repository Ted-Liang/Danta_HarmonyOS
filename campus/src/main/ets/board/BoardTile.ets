import { ClassroomCard } from '../classroom/ClassroomCard'
import { DiningCard } from '../dining/DiningPage'
import { ElectricityCard } from '../electricity/ElectricityCard'
import { ExerciseCard } from '../exercise/ExerciseCard'
import { LibraryCard } from '../library/LibraryCard'
import { NoticeCard } from '../notices/NoticeList'
import { ShuttleCard } from '../shuttle/ShuttleCard'
import { BalanceCard } from '../wallet/BalanceCard'
import { TileTools } from './BoardTools'
import { CampusHome } from './CampusHome'
import { Caption, CardHeading } from './CardContent'
import { Card, Service } from './CardOrder'
import { TodayCard, TodayLesson } from './TodayCard'
import { WelcomeCard } from './WelcomeCard'

@ComponentV2
export struct BoardTile {
  @Require @Param home: CampusHome
  @Require @Param card: Card
  @Param lesson: TodayLesson | undefined = undefined
  @Param summary: string = ''
  @Param editing: boolean = false
  @Event edit: () => void

  @Computed
  get detail(): ResourceStr {
    if (this.card.service === Service.Shuttle) {
      return $r('app.string.campus_departures')
    }
    if (this.card.service === Service.Today && this.lesson) {
      return this.lesson.start <= this.home.clock.now ? $r('app.string.campus_in_class') : $r('app.string.campus_next_class')
    }
    return ''
  }

  build() {
    Column() {
      if (this.editing) {
        TileTools({ editor: this.home.editor, card: this.card, edit: this.edit })
      } else {
        CardHeading({ service: this.card.service, detail: this.detail,
          name: this.card.service === Service.Notices ? this.home.notices.title :
            this.card.service === Service.Shortcut ? this.card.name : '' })
      }
      if (this.card.service === Service.Shuttle) {
        ShuttleCard({ bus: this.home.bus })
      } else if (this.card.service === Service.Balance) {
        BalanceCard({ wallet: this.home.wallet })
      } else if (this.card.service === Service.Electricity) {
        ElectricityCard({ meter: this.home.power.meter })
      } else if (this.card.service === Service.Classrooms) {
        ClassroomCard({ table: this.home.building, now: this.home.clock.now })
      } else if (this.card.service === Service.Library) {
        LibraryCard({ campus: this.home.campus, occupancy: this.home.occupancy })
      } else if (this.card.service === Service.Notices) {
        NoticeCard({ notices: this.home.notices })
      } else if (this.card.service === Service.Today) {
        TodayCard({ lesson: this.lesson, summary: this.summary })
      } else if (this.card.service === Service.Venues) {
        Caption({ text: $r('app.string.campus_venue_date') })
        Caption({ text: $r('app.string.campus_my_bookings') })
      } else if (this.card.service === Service.Exercise) {
        ExerciseCard({ records: this.home.exercise })
      } else if (this.card.service === Service.Access) {
        WelcomeCard({ access: this.home.access })
      } else if (this.card.service === Service.Dining) {
        DiningCard({ campus: this.home.campus, traffic: this.home.traffic })
      } else {
        Caption({ text: $r('app.string.campus_web') })
      }
    }.width('100%').constraintSize({ minHeight: 128 })
      .padding({ left: 14, right: 14, top: 12, bottom: 15 })
      .accessibilityGroup(!this.editing)
  }
}
