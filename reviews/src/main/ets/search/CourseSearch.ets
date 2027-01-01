import { Query } from 'core'
import { CourseSummary } from '../course/CourseGroup'
import { CourseReviews } from '../course/CourseReviews'

const pageSize = 10

// 每次提交关键词都创建独立查询。旧页返回时只会写回原查询。
@ObservedV2
export class CourseSearch {
  readonly keyword: string
  readonly page = new Query<CourseSummary[]>(() => this.fetch())
  @Trace end: boolean = false
  private pageNumber: number = 1
  private readonly courses: CourseReviews

  constructor(keyword: string, courses: CourseReviews) {
    this.courses = courses
    this.keyword = keyword
  }

  get items(): CourseSummary[] {
    return this.page.value ?? []
  }

  next(): void {
    if (!this.end && !this.page.failure) {
      this.page.refresh()
    }
  }

  private async fetch(): Promise<CourseSummary[]> {
    const batch = await this.courses.search(this.keyword, this.pageNumber, pageSize)
    const seen = new Set(this.items.map((course: CourseSummary) => course.info.id))
    const fresh = batch.filter((course: CourseSummary) => !seen.has(course.info.id))
    this.end = batch.length < pageSize || !fresh.length
    this.pageNumber++
    return this.items.concat(fresh)
  }
}
