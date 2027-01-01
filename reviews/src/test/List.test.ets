import { describe, expect, it } from '@ohos/hypium'
import { CourseGroup, Offering, Review, teacherNames } from '../main/ets/course/CourseGroup'

function offered(id: number, team: string, term: string): Offering {
  return { id, classCode: String(id), teachers: teacherNames(team), term }
}

function review(id: number, course: Offering, rating: number): Review {
  return new Review({ id, mine: false, author: '匿名', updated: '', vote: 0, helpful: 0 },
    course, { title: '', content: '', scores: [rating, 3, 3, 3] })
}

export default function courseGroupTest() {
  describe('CourseGroup', () => {
    const classes: Offering[] = [
      offered(1, '王明，李华、王明', '秋'), offered(2, '王明远', '秋'),
      offered(3, '王明', '春'), offered(4, '王明,李华', '秋')
    ]
    const course = new CourseGroup({ id: 1, name: '高等数学', code: 'MATH', department: '', credits: [4] }, classes,
      [review(1, classes[0], 5), review(2, classes[1], 5), review(3, classes[2], 4)])

    it('indexesEachTeacherWithoutMatchingPrefixes', 0, () => {
      expect(course.teachers.length).assertEqual(3)
      const joint = course.offerings('王明', '秋', false)
      expect(joint.map((item: Offering) => item.id).join()).assertEqual('1,4')
      expect(course.matching(joint).length).assertEqual(1)
      expect(course.offerings('王明', '', true)[0].id).assertEqual(3)
      expect(course.offerings('王明', '秋', true).length).assertEqual(0)
    })

    it('keepsClassChoicesAfterTheLastReviewIsRemoved', 0, () => {
      const group = new CourseGroup(course.info, classes, course.reviews)
      expect(group.average).assertEqual(4)
      group.replace(review(3, classes[2], 5))
      expect(group.average).assertEqual(5)
      group.remove(1)
      group.remove(2)
      group.remove(3)
      expect(group.reviews.length).assertEqual(0)
      expect(group.average).assertUndefined()
      expect(group.offerings('王明', '', false).length).assertEqual(3)
    })
  })
}
