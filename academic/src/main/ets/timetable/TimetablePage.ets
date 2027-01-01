import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { campusDay, clockAt, Day, dateKey, dayLabel, pickedDay, pickerDate, weekday, weekdayName } from 'core'
import { touch, IconButton, LoadNotice, PageHeader, Palette, sheet, TabPage, tabContentEnd, refreshStyle } from 'design'
import { CalendarAction, CalendarPlan } from '../calendar/ICalendar'
import { CalendarExport } from '../calendar/CalendarSheet'
import { courseCalendar } from '../calendar/CourseEvents'
import { pickerMonth, Term, weekCount } from '../semester/Semester'
import { SemesterPicker } from '../semester/SemesterPicker'
import { Course, ranges, roomLabel, sequence, slotName } from './Course'
import { EditCourse } from './CourseEditor'
import { DayAgenda } from './DayAgenda'
import { Lesson } from './Lesson'
import { LessonSheet } from './LessonSheet'
import { ScheduleView } from './ScheduleView'
import { WeekDates, WeekGrid } from './WeekGrid'

const controlsHeight = 137

@ComponentV2
export struct TimetablePage {
  @Require @Param view: ScheduleView
  @Event edit: (target: EditCourse) => void
  @Event exportCalendar: (plan: CalendarPlan, action: CalendarAction) => void
  private readonly scroll = new Scroller()
  private readonly modes = new SegmentButtonV2Items([
    { text: $r('app.string.academic_week_view') },
    { text: $r('app.string.academic_agenda') }
  ])
  @Local private picking: boolean = false
  @Local private lessons: Lesson[] = []

  aboutToAppear(): void {
    if (this.view.term && this.view.term.id !== this.view.repository.initial?.id) {
      this.view.courses?.refresh()
    }
  }

  @Computed
  get panelTitle(): ResourceStr {
    return this.lessons.length === 1 ? this.lessons[0].course.name : $r('app.string.academic_same_time')
  }

  build() {
    TabPage({
      scrollers: [this.scroll], header: () => { this.header() },
      accessoryHeight: this.view.schedule ? controlsHeight : this.view.term ? 46 : 0,
      accessory: () => { this.controls() },
      content: () => { this.body() }
    })
    .bindSheet(this.lessons.length > 0, this.details, sheet(this.panelTitle, () => this.lessons = [], SheetSize.FIT_CONTENT))
  }

  @Builder
  private header() {
    PageHeader({ titleText: $r('app.string.academic_schedule') }) {
      if (this.view.schedule) {
        IconButton({ icon: $r('sys.symbol.plus'), label: $r('app.string.academic_add'), onPress: () => this.add() })
        CalendarExport({
          label: $r('app.string.academic_export'), title: $r('app.string.academic_table'),
          prepare: () => this.view.table ? courseCalendar(this.view.table) : undefined,
          exportCalendar: this.exportCalendar
        })
      }
    }
  }

  @Builder
  private controls() {
    Column() {
      if (this.view.term) {
        Row({ space: 8 }) {
          if (this.view.repository.student.graduate) {
            Text($r('app.string.academic_first_day')).fontSize(16).fontColor(Palette.ink)
              .layoutWeight(1).onClick(() => this.pickStart())
          } else {
            SemesterPicker({ terms: this.view.choices, selected: this.view.term, catalog: this.view.repository.offered,
              choose: (term: Term) => this.select(this.view.choose(term)) }).layoutWeight(1)
          }
          if (this.view.schedule) {
            TabSegmentButtonV2({ items: this.modes, selectedIndex: this.view.agenda ? 1 : 0,
              $selectedIndex: (index: number) => this.view.agenda = index === 1 }).width(151)
          } else if (this.view.repository.current) {
            this.today()
          }
        }.padding({ left: 18, right: 16 }).width('100%').height(46)
      }
      if (this.view.schedule) {
        Row({ space: 4 }) {
          Row({ space: 4 }) {
            Text($r('app.string.academic_week', this.view.week))
              .fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
            SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(12).fontColor([Palette.secondary])
          }.height(40).onClick(() => this.picking = true)
          .bindSheet(this.picking!!, this.weekPicker,
            sheet($r('app.string.academic_teaching_week'), undefined, SheetSize.FIT_CONTENT))
          Text(this.view.label).fontSize(13).fontColor(Palette.secondary).layoutWeight(1).maxLines(1)
            .minFontSize(11).maxFontSize(13).margin({ left: 4 })
          if (!this.view.atPresent && this.view.repository.current) {
            this.today()
          }
          IconButton({ icon: $r('sys.symbol.chevron_left'), label: $r('app.string.academic_prev'), plain: true,
            onPress: () => this.view.goToWeek(this.view.week - 1) }).enabled(this.view.week > 1)
          IconButton({ icon: $r('sys.symbol.chevron_right'), label: $r('app.string.academic_next'), plain: true,
            onPress: () => this.view.goToWeek(this.view.week + 1) })
            .enabled(this.view.week < weekCount(this.view.schedule.term))
        }.width('100%').height(43).padding({ left: 18, right: 7 })
        WeekDates({ today: this.view.repository.today, monday: this.view.monday,
          selected: this.view.agenda ? this.view.day : undefined, choose: (day: Day) => this.view.show(day) })
      }
    }.width('100%')
  }

  @Builder
  private today() {
    Text($r('app.string.academic_today')).fontSize(15).fontColor(Palette.accent)
      .height(40).onClick(() => this.select(this.view.today()))
  }

  @Builder
  private body() {
    Refresh({ refreshing: this.view.repository.directory.loading || this.view.courses?.loading === true }) {
      Scroll(this.scroll) {
        Column() {
          if (this.view.repository.directory.problem) {
            LoadNotice({ text: this.view.repository.directory.problem,
              action: this.view.repository.directory.needsVerification ? $r('app.string.academic_verify') : $r('app.string.academic_reload'),
              onPress: () => this.reloadDirectory() })
          } else if (this.view.courses?.problem) {
            LoadNotice({ text: this.view.courses.problem,
              action: this.view.courses.needsVerification ? $r('app.string.academic_verify') : $r('app.string.academic_retry'),
              onPress: () => this.view.courses?.retry() })
          }
          if (this.view.term) {
            this.schedule()
          } else if (this.view.repository.student.graduate) {
            LoadNotice({ text: $r('app.string.academic_first_monday'),
              action: $r('app.string.academic_set_start'), onPress: () => this.pickStart() })
          }
        }.width('100%')
      }.clipContent(ContentClipMode.SAFE_AREA).contentEndOffset(tabContentEnd)
      .height('100%').width('100%').align(Alignment.Top).scrollBar(BarState.Off)
      .parallelGesture(PanGesture({ direction: PanDirection.Horizontal, distance: 30 })
        .onActionEnd((event: GestureEvent) => {
          if (Math.abs(event.offsetX) > 55) {
            this.view.swipe(event.offsetX < 0 ? 1 : -1)
          }
        }))
    }.attributeModifier(refreshStyle).onRefreshing(() => this.view.refresh())
  }

  @Builder
  private schedule() {
    if (this.view.empty) {
      LoadNotice({ text: $r('app.string.academic_empty') })
    } else if (this.view.table) {
      if (this.view.agenda) {
        DayAgenda({ lessons: this.view.table.day(this.view.day), add: () => this.add(),
          open: (lessons: Lesson[]) => this.lessons = lessons })
      } else {
        WeekGrid({ week: this.view.table.week(this.view.week), monday: this.view.monday, today: this.view.repository.today,
          open: (lessons: Lesson[]) => this.lessons = lessons })
      }
    } else if (this.view.courses?.value) {
      ForEach(this.view.courses.value.courses, (course: Course) => {
        Column({ space: 5 }) {
          Text(course.name).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Palette.ink)
          Text(weekdayName(course.weekday) + '  ' + slotName({ first: course.slots[0], last: course.slots[course.slots.length - 1] }) +
            '  ' + roomLabel(course)).fontSize(14).fontColor(Palette.secondary)
          Text($r('app.string.academic_range', ranges(course.weeks))).fontSize(14).fontColor(Palette.secondary)
        }.alignItems(HorizontalAlign.Start).width('100%').padding(16).backgroundColor(Palette.surface)
        .borderRadius(20).margin({ bottom: 10 })
      })
    }
    if (this.view.schedule || this.view.courses?.value) {
      this.dates()
    }
  }

  @Builder
  private dates() {
    Column() {
      if (this.view.courses?.value) {
        Text($r('app.string.academic_updated_at', dayLabel(campusDay(this.view.courses.value.updated)) +
          ' ' + clockAt(this.view.courses.value.updated))).fontSize(13).fontColor(Palette.secondary)
      }
      Button(this.view.schedule ? $r('app.string.academic_course_date', dateKey(this.view.schedule.term.monday)) :
        $r('app.string.academic_set_start'), { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontSize(14).fontColor(Palette.accent).onClick(() => this.pickStart())
      if (this.view.official && this.view.official.monday !== this.view.schedule?.term.monday) {
        Button($r('app.string.academic_default_start'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontSize(14).fontColor(Palette.accent).onClick(() => {
            if (this.view.official) {
              this.select(this.view.setStart(this.view.official.monday))
            }
          })
      }
    }.width('100%').padding({ top: 16 })
  }

  @Builder
  private details() {
    if (this.view.schedule) {
      LessonSheet({ selection: this.lessons, schedule: this.view.schedule, close: () => this.lessons = [],
        show: (lessons: Lesson[]) => this.lessons = lessons, edit: (target: EditCourse) => {
          this.lessons = []
          this.edit(target)
        } })
    }
  }

  @Builder
  private weekPicker() {
    if (this.view.schedule) {
      GridRow({ columns: 4, gutter: 8 }) {
        ForEach(sequence(1, weekCount(this.view.schedule.term)), (week: number) => {
          GridCol() {
            Button($r('app.string.academic_week', week)).fontSize(15).padding(0).height(42).width('100%')
              .backgroundColor(week === this.view.week ? Palette.accent : Palette.surface)
              .fontColor(week === this.view.week ? Palette.onAccent : Palette.ink).onClick(() => {
                this.view.goToWeek(week)
                this.picking = false
              })
          }
        })
      }.padding({ left: 16, right: 16, bottom: 24 })
    }
  }

  private async reloadDirectory(): Promise<void> {
    await this.view.repository.directory.retry()
    if (!this.view.repository.directory.problem) {
      await this.view.courses?.refresh()
    }
  }

  private add(): void {
    if (this.view.schedule) {
      this.edit({ schedule: this.view.schedule, weekday: weekday(this.view.day) })
    }
  }

  private select(change: Promise<void>): void {
    this.scroll.scrollEdge(Edge.Top)
    change.catch(() => this.getUIContext().getPromptAction().showToast({ message: $r('app.string.academic_selection_error') }))
  }

  private pickStart(): void {
    const period = this.view.term?.period
    const day = this.view.schedule?.term.monday ?? (period ? pickerMonth(period) : this.view.repository.today)
    this.getUIContext().showDatePickerDialog({
      enableHapticFeedback: touch.enabled,
      selected: pickerDate(day),
      end: this.view.official ? pickerDate(this.view.official.end) : undefined,
      onDateAccept: (date: Date) => this.select(this.view.setStart(pickedDay(date)))
    })
  }
}
