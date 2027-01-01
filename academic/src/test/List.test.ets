import { describe, expect, it } from '@ohos/hypium'
import { atTime, dayOf } from 'core'
import { readCalendar, semesterOptions, currentSemester, defaultSemester } from '../main/ets/semester/AcademicCalendar'
import { ExamGroups, examTerm, readExams, transcriptTerms } from '../main/ets/exams/Exams'
import { leaderboard } from '../main/ets/grades/Gpa'
import { combineTerms, pickerMonth, Season, Semester, semesterStarting, weekNumber } from '../main/ets/semester/Semester'
import { courseEvents } from '../main/ets/calendar/CourseEvents'
import { calendarText } from '../main/ets/calendar/ICalendar'
import { conflicts } from '../main/ets/timetable/Conflicts'
import { Course } from '../main/ets/timetable/Course'
import { lessonsOn } from '../main/ets/timetable/Lesson'
import { Timetable } from '../main/ets/timetable/Timetable'
import { placeLessons } from '../main/ets/timetable/WeekLayout'

const monday = dayOf(2026, 12, 28)

function course(id: string, slots: number[]): Course {
  return { id, code: 'MATH', name: '高等数学', teachers: ['王老师'], room: '一教', weekday: 1,
    weeks: [1, 2], slots, manual: false }
}

export default function timetableTest() {
  describe('Timetable', () => {
    it('keepsJanuaryInAutumnEvenWhenSpringIsPreselected', 0, () => {
      const calendar = readCalendar('<select id="allSemesters"><option value="12"></option>' +
        '<option selected value="13"></option></select>var semesters = JSON.parse(\'[' +
        '{"id":12,"name":"2026-2027学年第一学期","startDate":"2026-09-06","endDate":"2027-01-09"},' +
        '{"id":14,"name":"2026-2027学年4学期","startDate":"2026-12-27","endDate":"2027-02-20"},' +
        '{"id":13,"name":"2026-2027学年2学期","startDate":"2027-02-22","endDate":"2027-07-04"}]\');')
      const jan = dayOf(2027, 1, 1)
      expect(calendar.defaultId).assertEqual('13')
      expect(calendar.terms.map(term => term.id)).assertDeepEquals(['13', '14', '12'])
      expect(calendar.terms[1].period?.season).assertEqual(Season.Winter)
      expect(defaultSemester(calendar, jan)?.id).assertEqual('12')
      const autumn = calendar.terms[2]
      expect(autumn.monday).assertEqual(dayOf(2026, 9, 7))
      expect(weekNumber(autumn, jan)).assertEqual(17)
      expect(currentSemester(calendar.terms, jan + 8)?.id).assertEqual('12')
      expect(currentSemester(calendar.terms, jan + 9)).assertUndefined()
      expect(defaultSemester(calendar, jan + 9)?.id).assertEqual('12')
      expect(currentSemester(calendar.terms, dayOf(2027, 2, 22))?.id).assertEqual('13')
    })

    it('usesOnlyCourseOptionsForBrowsingAndNeverDatesThemWithToday', 0, () => {
      const html = '<select id="semester"><option value="99">2027-2028学年秋季学期</option>' +
        '<option name="semesterAssoc" value="12">2026-2027学年1学期</option>' +
        '<option name="semesterAssoc" value="9">2025-2026学年秋季学期</option>' +
        '<option name="semesterAssoc" value="11">2025-2026学年春季学期</option>' +
        '<option name="semesterAssoc" value="15">2025-2026学年暑假</option>' +
        '<option name="semesterAssoc" value="10">2025-2026学年冬季学期</option></select>'
      const options = semesterOptions(html, 'lessons')
      expect(options.map(term => term.id)).assertDeepEquals(['12', '15', '11', '10', '9'])
      expect(options[1].period?.season).assertEqual(Season.Summer)
      expect(options[3].period?.season).assertEqual(Season.Winter)
      expect(options[2].period?.year).assertEqual(2025)
      const spring = semesterStarting(dayOf(2026, 3, 2), options[2])
      expect(spring.id).assertEqual('11')
      expect(spring.monday).assertEqual(dayOf(2026, 3, 2))
      const menu = combineTerms([spring], options)
      expect(menu.map(term => term.id)).assertDeepEquals(['12', '15', '11', '10', '9'])
    })

    it('keepsBothBreaksInTheSameAcademicYearWithoutChangingJanuaryExams', 0, () => {
      const winter: Semester = { id: '4', period: { year: 2026, season: Season.Winter }, monday, end: monday + 42 }
      const autumn: Semester = { id: '1', period: { year: 2026, season: Season.Autumn }, monday: monday - 112, end: monday + 12 }
      const terms = [winter, autumn]
      expect(pickerMonth({ year: 2026, season: Season.Winter })).assertEqual(dayOf(2027, 1, 1))
      expect(pickerMonth({ year: 2026, season: Season.Summer })).assertEqual(dayOf(2027, 7, 1))
      const rows = ['2027-01-01', '2027-01-25'].map(time => '<tr><td>课程</td><td><div class="time">' +
        time + '</div></td><td></td><td></td></tr>')
      const exams = readExams('<table class="exam-table">' + rows.join('') + '</table>')
      expect(examTerm(exams[0], terms)).assertEqual('1')
      expect(examTerm(exams[1], terms)).assertEqual('4')
      expect(transcriptTerms(terms, [], [exams[0]]).map(term => term.id)).assertDeepEquals(['1'])
      expect(transcriptTerms(terms, [], exams).map(term => term.id)).assertDeepEquals(['4', '1'])
    })

    it('foldsAnExamOnlyAfterItEndsAndKeepsUnscheduledExamsVisible', 0, () => {
      const times = ['2026-12-28 09:00~11:00', '时间待公布', '2026-12-27', '2026-12-28 14:00-16:00']
      const rows = times.map(time => '<tr><td><span>课程</span></td><td><div class="time">' +
        time + '</div></td><td>一教</td><td></td></tr>')
      const exams = readExams('<table class="exam-table">' + rows.join('') + '</table>')
      const before = new ExamGroups(exams, atTime(monday, 659))
      const after = new ExamGroups(exams, atTime(monday, 660))
      expect(before.finished.length).assertEqual(1)
      expect(before.upcoming.length).assertEqual(3)
      expect(after.finished.length).assertEqual(2)
      expect(after.finished[0].end).assertEqual(atTime(monday, 660))
      expect(after.upcoming[0].start).assertEqual(atTime(monday, 840))
      expect(after.upcoming[1].date).assertUndefined()
      expect(examTerm(after.upcoming[1], [], '1')).assertEqual('1')
    })

    it('keepsShortTermsWithGradesOrExamsSeparateFromHolidays', 0, () => {
      const semesters: Semester[] = [
        { id: '4', period: { year: 2026, season: Season.Winter }, monday, end: monday + 42 },
        { id: '1', period: { year: 2026, season: Season.Autumn }, monday: monday - 112, end: monday + 21 },
        { id: '3', period: { year: 2025, season: Season.Summer }, monday: monday - 168, end: monday - 120 }
      ]
      const reported = semesterOptions('<select id="semester"><option value="3">2025-2026学年3学期</option>' +
        '<option value="4">2026-2027学年寒假</option></select>', 'grades')
      expect(transcriptTerms(semesters, [], []).map(term => term.id)).assertDeepEquals(['1'])
      expect(transcriptTerms([semesters[1]], reported, []).map(term => term.id)).assertDeepEquals(['4', '1', '3'])
      expect(currentSemester(semesters, monday)?.id).assertEqual('1')
      expect(currentSemester(semesters, monday - 138)).assertUndefined()
      const exams = readExams('<table class="exam-table"><tr data-finished="true"><td>课程</td>' +
        '<td><div class="time">2025-2026学年夏季学期</div></td><td></td><td></td></tr></table>')
      expect(examTerm(exams[0], [semesters[1]], '1', reported)).assertEqual('3')
      expect(transcriptTerms(semesters, [], exams).length).assertEqual(2)
      expect(new ExamGroups(exams, atTime(monday, 600)).finished.length).assertEqual(1)
    })

    it('readsExamTimesAcrossBothTimetableFormats', 0, () => {
      const times = ['2026/12/28 09:00–11:00', '2026.12.28 14:00～16:00', '2026年12月28日 17:00至19:00']
      const rows = times.map(time => '<tr><td><div class="time">' + time +
        '</div><span>一教</span></td><td>课程</td><td></td><td></td></tr>')
      const exams = readExams('<table class="exam-table">' + rows.join('') + '</table>')
      const groups = new ExamGroups(exams, atTime(monday, 960))
      expect(groups.finished.length).assertEqual(2)
      expect(groups.upcoming[0].start).assertEqual(atTime(monday, 1020))
      expect(groups.upcoming[0].location).assertEqual('一教')
    })

    it('ordersAnonymousRanksAndKeepsTiesWithinAMajor', 0, () => {
      const ranking = leaderboard([
        { code: 'p', major: '物理', ranking: 2, credit: 11.5, gpa: 3.8 },
        { code: 'q', major: '数学', ranking: 1 },
        { code: 'r', major: '物理', ranking: 4 },
        { code: 's', major: '物理', ranking: 2 },
        { code: 't', major: '物理' }
      ], 'p')
      expect(ranking.overall.mine?.place).assertEqual(2)
      expect(ranking.overall.mine?.credits).assertEqual(11.5)
      expect(ranking.overall.rows[0].major).assertEqual('数学')
      expect(ranking.overall.rows[2].percentile).assertEqual('50.00%')
      expect(ranking.withinMajor?.count).assertEqual(3)
      expect(ranking.withinMajor?.mine?.place).assertEqual(1)
      expect(ranking.withinMajor?.rows[1].place).assertEqual(1)
      expect(ranking.withinMajor?.rows[2].place).assertEqual(3)
      expect(ranking.withinMajor?.rows[3].percentile).assertEqual('—')
      const others = leaderboard([{ code: 'u', ranking: 1 }], 'v')
      expect(others.overall.rows.length).assertEqual(1)
      expect(others.overall.mine === undefined).assertTrue()
    })

    it('mergesOnlyAdjacentPeriodsOfTheSameClass', 0, () => {
      const lessons = lessonsOn(monday, [course('A', [2, 4]), course('A', [1, 2]), course('B', [2])])
      expect(lessons.length).assertEqual(3)
      expect(lessons[0].first).assertEqual(1)
      expect(lessons[0].last).assertEqual(2)
      expect(lessons[1].course.id).assertEqual('B')
      expect(lessons[2].first).assertEqual(4)
    })

    it('reusesColumnsWithinOverlappingGroups', 0, () => {
      const rows = lessonsOn(monday, [
        course('A', [1, 2]), course('B', [2, 3]), course('C', [3, 4]), course('D', [5])
      ])
      const groups = placeLessons(rows)
      expect(groups.length).assertEqual(2)
      expect(groups[0].columns).assertEqual(2)
      expect(groups[0].places[2].column).assertEqual(0)
      expect(groups[1].columns).assertEqual(1)
    })

    it('showsOnlySharedWeeksAndPeriodsWhenEditing', 0, () => {
      const manual = course('reading', [2, 3])
      manual.manual = true
      const table = new Timetable({ id: 'fall', monday, end: monday + 20 },
        { courses: [course('A', [1, 2])], updated: 0 }, [manual])
      const rows = conflicts(table, [2, 3], [
        { weekday: 1, first: 2, last: 3 }, { weekday: 1, first: 2, last: 2 }
      ], manual.id)
      expect(rows.length).assertEqual(1)
      expect(rows[0].weeks.join()).assertEqual('2')
      expect(rows[0].first).assertEqual(2)
      expect(rows[0].last).assertEqual(2)
    })

    it('keepsCalendarIdentityWhenTheRoomAndPeriodChange', 0, () => {
      const term: Semester = { id: 'fall', monday, end: monday + 6 }
      const original = course('A', [1, 2])
      const later = course('A', [5, 6])
      const before = courseEvents(new Timetable(term, undefined, [original, later]))
      original.room = 'B202'
      original.slots = [2]
      const after = courseEvents(new Timetable(term, undefined, [original, later]))
      expect(before[0].uid).assertEqual(after[0].uid)
      expect(after[0].uid === after[1].uid).assertFalse()
      expect(after[0].location).assertEqual('B202')
    })

    it('exportsPersonalAndOfficialClassesAcrossYears', 0, () => {
      const manual = course('reading', [6])
      manual.manual = true
      manual.name = '读书会, 讨论;\n下半场'
      manual.weeks = [2]
      const table = new Timetable({ id: 'fall', monday, end: monday + 13 },
        { courses: [course('A', [1, 2]), course('A', [2])], updated: 0 }, [manual])
      const events = courseEvents(table)
      expect(events.length).assertEqual(3)
      expect(events[1].start).assertEqual(atTime(monday + 7, 480))
      const ics = calendarText(events, 0)
      expect(ics.includes('DTSTART:20270104T000000Z\r\n')).assertTrue()
      expect(ics.includes('SUMMARY:读书会\\, 讨论\\;\\n下半场')).assertTrue()
    })
  })
}
