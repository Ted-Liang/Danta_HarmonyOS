import { HdsNavDestination } from '@kit.UIDesignKit'
import { CampusClock, phrase, dayLabel, dayName, Query } from 'core'
import { LoadNotice, pageTitle, Palette, SettingsGroup, SettingsRow, TitleActions, refreshStyle } from 'design'
import { CalendarAction, CalendarPlan } from '../calendar/ICalendar'
import { CalendarExport } from '../calendar/CalendarSheet'
import { Grade, graduateGrades } from '../grades/Grades'
import { Gpa } from '../grades/Gpa'
import { Term } from '../semester/Semester'
import { SemesterPicker } from '../semester/SemesterPicker'
import { TimetableRepository } from '../timetable/TimetableRepository'
import { Exam, ExamGroups } from './Exams'
import { Transcript } from './Transcript'

function examTime(exam: Exam): string {
  const day = exam.date === undefined ? '' : dayLabel(exam.date) + ' ' + dayName(exam.date) + '  '
  return day + (exam.time || phrase($r('app.string.academic_exam_time')))
}

@ComponentV2
export struct ExamsPage {
  @Require @Param calendar: TimetableRepository
  @Require @Param clock: CampusClock
  @Event openGpa: (gpa: Gpa) => void
  @Event exportCalendar: (plan: CalendarPlan, action: CalendarAction) => void
  private readonly scroll = new Scroller()
  private readonly graduate = new Query<Grade[]>(() => graduateGrades(this.calendar.student))
  private readonly record = new Query<Transcript>(async () => {
    const profile = await this.calendar.academicProfile()
    return new Transcript(this.calendar, profile)
  })
  @Local private refreshing: boolean = false
  @Local private showFinished: boolean = false

  @Computed
  get groups(): ExamGroups {
    return new ExamGroups(this.record.value?.arrangements ?? [], this.clock.now)
  }

  private toggleFinished(): void {
    this.showFinished = !this.showFinished
  }

  aboutToAppear(): void {
    this.load()
  }

  private async load(): Promise<void> {
    if (this.calendar.student.graduate) {
      await this.graduate.refresh()
    } else {
      if (!this.record.value) {
        await this.record.refresh()
      }
      await this.record.value?.refresh()
    }
    this.refreshing = false
  }

  build() {
    HdsNavDestination() {
      Refresh({ refreshing: this.refreshing }) {
        Scroll(this.scroll) {
          Column({ space: 12 }) {
            if (this.calendar.student.graduate) {
              GradeList({ grades: this.graduate })
            } else if (this.record.value) {
              this.undergraduate(this.record.value)
            } else {
              LoadNotice({ loading: this.record.loading, text: this.record.problem,
                action: this.record.needsVerification ? $r('app.string.academic_verify') : $r('app.string.academic_reload'),
                onPress: () => this.record.retry().then(() => this.record.value?.refresh()) })
            }
          }.padding({ left: 16, right: 16, top: 6 }).width('100%')
        }
        .clipContent(ContentClipMode.SAFE_AREA).height('100%').width('100%').align(Alignment.Top).contentEndOffset(24)
      }.attributeModifier(refreshStyle).onRefreshing(() => { this.refreshing = true; this.load() })
    }.titleBar(pageTitle({ title: { mainTitle: $r('app.string.academic_exams') }, stackBuilder: () => { this.actions() } }))
    .bindToScrollable([this.scroll]).backgroundColor(Palette.background)
  }

  @Builder
  private actions() {
    if (this.record.value?.plan.events.length) {
      TitleActions() {
        CalendarExport({ label: $r('app.string.academic_export_exams'), title: $r('app.string.academic_exam_list'),
          prepare: () => this.record.value?.plan, exportCalendar: this.exportCalendar })
      }
    }
  }

  private summary(gpa: Gpa): string {
    const me = gpa.overall.mine
    const labels: string[] = []
    if (me?.place) {
      labels.push(phrase($r('app.string.academic_department_rank'), me.place + '/' + gpa.overall.count))
    }
    if (me?.credits != null) {
      labels.push(phrase($r('app.string.academic_credits'), String(me.credits)))
    }
    return labels.join('  ·  ')
  }

  @Builder
  private undergraduate(record: Transcript) {
    if (record.gpa.value) {
      SettingsGroup() {
        SettingsRow({ label: $r('app.string.academic_gpa_rank'), description: this.summary(record.gpa.value),
          valueText: record.gpa.value.overall.mine?.points?.toFixed(2) ?? '', onPress: () => {
            if (record.gpa.value) {
              this.openGpa(record.gpa.value)
            }
          } })
      }
    } else if (record.gpa.problem) {
      this.retry(record.gpa.problem, record.gpa.needsVerification, () => record.gpa.retry())
    } else {
      LoadNotice({ loading: true })
    }
    Row() {
      SemesterPicker({ terms: record.choices, selected: record.term, choose: (term: Term) => {
        this.showFinished = false
        record.choose(term)
        this.scroll.scrollEdge(Edge.Top)
      } })
    }.width('100%').padding({ left: 8 })
    if (record.terms.problem) {
      this.retry(record.terms.problem, record.terms.needsVerification, () => record.terms.retry())
    }
    if (record.exams.value) {
      if (this.groups.upcoming.length || !this.groups.finished.length) {
        SettingsGroup({ label: $r('app.string.academic_exam_list') }) {
          if (!this.groups.upcoming.length) {
            SettingsRow({ label: $r('app.string.academic_empty_exams'), arrow: false })
          }
          this.examRows(this.groups.upcoming, false)
        }
      }
    } else if (record.exams.loading) {
      LoadNotice({ loading: true })
    }
    if (record.exams.problem) {
      this.retry(record.exams.problem, record.exams.needsVerification, () => record.exams.retry())
    }
    GradeList({ grades: record.grades })
    if (this.groups.finished.length) {
      SettingsGroup() {
        SettingsRow({ label: $r('app.string.academic_finished_exams', this.groups.finished.length),
          suffixIcon: this.showFinished ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'),
          onPress: () => this.toggleFinished() })
        if (this.showFinished) {
          this.examRows(this.groups.finished, true)
        }
      }
    }
  }

  @Builder
  private examRows(exams: Exam[], finished: boolean) {
    ForEach(exams, (exam: Exam) => {
      ListItem() {
        Column({ space: 5 }) {
          Row({ space: 8 }) {
            Text(exam.name).fontColor(Palette.ink).fontSize(17).fontWeight(FontWeight.Medium).layoutWeight(1)
            Text(exam.type).fontColor(Palette.secondary).fontSize(13)
          }.width('100%')
          Text([examTime(exam), exam.location].join('  ').trim()).fontSize(15)
            .fontColor(finished || exam.start === undefined ? Palette.secondary : Palette.accent)
          if (exam.note) {
            Text(exam.note).fontColor(Palette.secondary).fontSize(13)
          }
        }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 }).alignItems(HorizontalAlign.Start)
      }
    })
  }

  @Builder
  private retry(problem: string, verify: boolean, load: () => void) {
    SettingsGroup() {
      SettingsRow({ label: problem, valueText: verify ? $r('app.string.academic_verify') : $r('app.string.academic_retry'),
        arrow: false, onPress: load })
    }
  }
}

@ComponentV2
struct GradeList {
  @Require @Param grades: Query<Grade[]>

  private description(grade: Grade): string {
    const details = grade.category ? [grade.category] : []
    if (grade.credits != null) {
      details.push(phrase($r('app.string.academic_course_credits'), String(grade.credits)))
    }
    return details.join('  ·  ')
  }

  build() {
    Column() {
      if (this.grades.value) {
        SettingsGroup({ label: $r('app.string.academic_grades') }) {
          if (!this.grades.value.length) {
            SettingsRow({ label: $r('app.string.academic_empty_grades'), arrow: false })
          }
          ForEach(this.grades.value, (grade: Grade) => {
            ListItem() {
              Row({ space: 12 }) {
                Column({ space: 4 }) {
                  Text(grade.name).fontSize(16).fontColor(Palette.ink).fontWeight(FontWeight.Medium)
                  if (grade.category || grade.credits != null) {
                    Text(this.description(grade)).fontSize(13).fontColor(Palette.secondary)
                  }
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                Column({ space: 4 }) {
                  Text(grade.mark).fontSize(18).fontWeight(FontWeight.Bold).fontColor(Palette.ink)
                  if (grade.points != null) {
                    Text($r('app.string.academic_course_points', String(grade.points))).fontSize(14).fontColor(Palette.accent)
                  }
                }.alignItems(HorizontalAlign.End)
              }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
            }
          })
        }
      } else if (this.grades.loading) {
        LoadNotice({ loading: true })
      }
      if (this.grades.problem) {
        LoadNotice({ text: this.grades.problem,
          action: this.grades.needsVerification ? $r('app.string.academic_verify') : $r('app.string.academic_retry'),
          onPress: () => this.grades.retry() })
      }
    }.width('100%')
  }
}
