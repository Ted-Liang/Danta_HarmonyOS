import { phrase, Query } from 'core'
import { LoadNotice, SettingsGroup, SettingsRow } from 'design'
import { Caption, CardStatus, Metric } from '../board/CardContent'
import { Activity, Exercise, exerciseGuide, Result } from './Exercise'

@ComponentV2
export struct ExerciseCard {
  @Require @Param records: Query<Exercise>

  build() {
    Column() {
      if (this.records.value?.counts.length) {
        Metric({ valueText: String(this.records.value.counts.reduce((total: number, item: Activity) => total + item.count, 0)),
          unit: phrase($r('app.string.campus_times')) })
        Caption({ text: $r('app.string.campus_term') })
      } else {
        CardStatus({ problem: this.records.problem, loading: this.records.loading, empty: $r('app.string.campus_view_results') })
      }
    }
  }
}

@ComponentV2
export struct ExerciseSheet {
  @Require @Param records: Query<Exercise>
  @Event book: () => void
  @Event browse: (page: string) => void

  build() {
    Scroll() {
      Column({ space: 14 }) {
        SettingsGroup() {
          SettingsRow({ label: $r('app.string.campus_venues'), onPress: this.book })
        }
        if (this.records.value?.counts.length) {
          SettingsGroup({ label: $r('app.string.campus_term') }) {
            ForEach(this.records.value.counts, (item: Activity) => {
              SettingsRow({ label: item.name, valueText: $r('app.string.campus_count', item.count), arrow: false })
            })
          }
        }
        if (this.records.value?.results.length) {
          SettingsGroup({ label: $r('app.string.campus_fitness') }) {
            ForEach(this.records.value.results, (item: Result) => {
              SettingsRow({ label: item.name, valueText: item.result, arrow: false,
                description: [item.score, item.comment].join('  ').trim() })
            })
          }
        }
        if (this.records.problem || this.records.loading) {
          LoadNotice({ loading: this.records.loading, text: this.records.problem,
            action: this.records.needsVerification ? $r('app.string.campus_verify') : $r('app.string.campus_retry'),
            onPress: () => this.records.retry() })
        }
        SettingsGroup() {
          SettingsRow({ label: $r('app.string.campus_sports_help'), description: $r('app.string.campus_sports_provider'),
            onPress: () => this.browse(exerciseGuide) })
        }
      }.padding({ left: 16, right: 16, bottom: 32 })
    }.width('100%').align(Alignment.Top)
  }
}
