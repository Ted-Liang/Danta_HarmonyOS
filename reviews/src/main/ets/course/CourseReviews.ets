import { phrase, AuthorizedClient, FailureKind, Query, ServiceFailure } from 'core'
import {
  CourseGroup, CourseInfo, CourseSummary, Offering, Review,
  ReviewInfo, ReviewText, Spotlight, teacherNames
} from './CourseGroup'

interface CourseData {
  id: number
  code_id?: string
  year: number
  semester: number
  name: string
  coursegroup_id: number
  teachers: string
  review_list?: ReviewData[]
}

interface CourseGroupData {
  id: number
  name: string
  code: string
  credits?: number[]
  department: string
  review_count?: number
  course_list?: CourseData[]
}

interface SearchData {
  items: CourseGroupData[]
}

interface ScoreData {
  overall: number
  content: number
  workload: number
  assessment: number
}

interface ReviewBody {
  title: string
  content: string
  rank: ScoreData
}

interface ReviewData extends ReviewBody {
  id: number
  reviewer_id: number
  deleted: boolean
  is_me: boolean
  vote: number
  remark: number
  timeUpdated: string
  timeCreated: string
  course: CourseData
  group_id: number
}

interface Vote {
  upvote: boolean
}

export class CourseReviews {
  readonly random = new Query<Spotlight>(() => this.spotlight())
  private readonly client: AuthorizedClient

  constructor(client: AuthorizedClient) {
    this.client = client
  }

  async search(query: string, page: number, size: number): Promise<CourseSummary[]> {
    const path = '/v3/course_groups/search?query=' + encodeURIComponent(query) + '&page=' + page + '&page_size=' + size
    const results = await this.client.query<SearchData>(phrase($r('app.string.reviews_request')), path)
    if (!Array.isArray(results?.items)) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.reviews_invalid')))
    }
    return results.items.map(courseSummary)
  }

  private async spotlight(): Promise<Spotlight> {
    const raw = await this.client.query<ReviewData>(phrase($r('app.string.reviews_random')), '/reviews/random')
    return {
      groupId: raw.group_id ?? raw.course.coursegroup_id,
      name: raw.course.name,
      review: readReview(raw, readClass(raw.course))
    }
  }

  async load(id: number): Promise<CourseGroup> {
    const raw = await this.client.query<CourseGroupData>(phrase($r('app.string.reviews_review')), '/v3/course_groups/' + id)
    const classes: Offering[] = []
    const reviews: Review[] = []
    for (const course of raw.course_list ?? []) {
      const offering = readClass(course)
      classes.push(offering)
      for (const review of course.review_list ?? []) {
        if (!review.deleted) {
          reviews.push(readReview(review, offering))
        }
      }
    }
    reviews.sort((a: Review, b: Review) => b.updated.localeCompare(a.updated))
    const group = new CourseGroup(courseInfo(raw), classes, reviews)
    const spotlight = this.random.value
    if (spotlight?.groupId === group.info.id) {
      const match = reviews.find((item: Review) => item.id === spotlight.review.id)
      if (match) {
        this.random.value = { groupId: group.info.id, name: group.info.name, review: match }
      }
    }
    return group
  }

  async vote(review: Review, upvote: boolean): Promise<void> {
    const body: Vote = { upvote }
    review.voting = true
    try {
      const result = await this.client.submit<ReviewData>(phrase($r('app.string.reviews_vote')), 'PATCH',
        '/reviews/' + review.id, body)
      review.vote = result.vote
      review.helpful = result.remark
    } finally {
      review.voting = false
    }
  }

  async save(course: Offering, text: ReviewText, original?: Review): Promise<Review> {
    const body: ReviewBody = { title: text.title, content: text.content, rank: scoreData(text.scores) }
    if (original) {
      await this.client.commit(phrase($r('app.string.reviews_change')), 'PATCH', '/reviews/' + original.id + '/_webvpn', body)
      original.text = text
      return original
    }
    const result = await this.client.submit<ReviewData>(phrase($r('app.string.reviews_send')), 'POST',
      '/courses/' + course.id + '/reviews', body)
    if (!result?.id) {
      throw new ServiceFailure(FailureKind.Response, phrase($r('app.string.reviews_check')))
    }
    return new Review(reviewInfo(result, true), course, text)
  }

  async remove(id: number): Promise<void> {
    await this.client.commit(phrase($r('app.string.reviews_remove')), 'DELETE', '/reviews/' + id)
    if (this.random.value?.review.id === id) {
      this.random.value = undefined
      this.random.refresh()
    }
  }
}

function courseSummary(raw: CourseGroupData): CourseSummary {
  const teachers = new Set<string>()
  for (const course of raw.course_list ?? []) {
    teacherNames(course.teachers ?? '').forEach((name: string) => teachers.add(name))
  }
  return new CourseSummary(courseInfo(raw), Array.from(teachers), raw.review_count ?? 0)
}

function courseInfo(raw: CourseGroupData): CourseInfo {
  return {
    id: raw.id,
    code: raw.code ?? '',
    department: raw.department ?? '',
    credits: raw.credits ?? [],
    name: raw.name
  }
}

function readClass(course: CourseData): Offering {
  const season = [
    $r('app.string.reviews_fall'), $r('app.string.reviews_winter'), $r('app.string.reviews_spring'), $r('app.string.reviews_summer')
  ][course.semester - 1]
  // 年份字段是学年起始年，寒假、春季和暑假都属于下一个自然年。
  const year = course.year + (course.semester === 1 ? 0 : 1)
  return {
    id: course.id,
    classCode: course.code_id || phrase($r('app.string.reviews_section'), course.id),
    term: course.year && season ? year + ' ' + phrase(season) : '',
    teachers: teacherNames(course.teachers ?? '')
  }
}

function readReview(raw: ReviewData, offering: Offering): Review {
  const text: ReviewText = {
    title: raw.title,
    content: raw.content,
    scores: raw.rank ? scoreValues(raw.rank) : []
  }
  return new Review(reviewInfo(raw, raw.is_me), offering, text)
}

function reviewInfo(data: ReviewData, mine: boolean): ReviewInfo {
  return {
    id: data.id, author: mine ?
      phrase($r('app.string.reviews_me')) : phrase($r('app.string.reviews_user'), data.reviewer_id), mine,
    vote: data.vote ?? 0, helpful: data.remark ?? 0,
    updated: data.timeUpdated ?? data.timeCreated ?? ''
  }
}

// 服务端的难度和工作量按强度递增，界面按轻松程度递增。
function scoreValues(rank: ScoreData): number[] {
  return [rank.overall, 6 - rank.content, 6 - rank.workload, rank.assessment]
}

function scoreData(scores: number[]): ScoreData {
  return { overall: scores[0], content: 6 - scores[1], workload: 6 - scores[2], assessment: scores[3] }
}
