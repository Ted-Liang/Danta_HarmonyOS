import { phrase, Query } from 'core'
import { Palette } from 'design'
import { Campus, campusLabel } from '../board/CampusChoice'
import { Caption, CardStatus, Metric } from '../board/CardContent'
import { Branch } from './LibraryOccupancy'

@ComponentV2
export struct LibraryCard {
  @Require @Param campus: Campus
  @Require @Param occupancy: Query<Branch[]>

  @Computed
  get branches(): Branch[] {
    return this.occupancy.value?.filter((site: Branch) => site.campus === this.campus) ?? []
  }

  build() {
    Column() {
      if (this.branches.length) {
        if (this.branches.length === 1) {
          Metric({ valueText: this.branches[0].count?.toString() ?? '—', unit: phrase($r('app.string.campus_people')) })
          Caption({ text: this.branches[0].name })
        } else {
          ForEach(this.branches, (site: Branch) => {
            Row({ space: 3 }) {
              Text(site.name).fontSize(13).fontColor(Palette.ink).layoutWeight(1)
              Text(site.count?.toString() ?? '—').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
              Text(phrase($r('app.string.campus_people'))).fontSize(12).fontColor(Palette.secondary)
            }.width('100%').constraintSize({ minHeight: 28 })
          })
        }
        Caption({ text: campusLabel(this.campus) })
      } else {
        CardStatus({ loading: this.occupancy.loading, problem: this.occupancy.problem })
      }
    }.width('100%')
  }
}
