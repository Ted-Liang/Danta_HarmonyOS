import { phrase } from 'core'
export interface Offering {
  id: number
  classCode: string
  teachers: string[]
  term: string
}

export interface ReviewText {
  title: string
  content: string
  scores: number[]
}

export interface ReviewInfo {
  id: number
  author: string
  mine: boolean
  updated: string
  vote: number
  helpful: number
}

@ObservedV2
export class Review {
  readonly id: number
  readonly author: string
  readonly mine: boolean
  readonly offering: Offering
  readonly updated: string
  @Trace text: ReviewText
  @Trace vote: number
  @Trace helpful: number
  @Trace voting: boolean = false

  constructor(info: ReviewInfo, offering: Offering, text: ReviewText) {
    this.id = info.id
    this.author = info.author
    this.mine = info.mine
    this.offering = offering
    this.updated = info.updated
    this.text = text
    this.vote = info.vote
    this.helpful = info.helpful
  }
}

export interface CourseInfo {
  id: number
  name: string
  code: string
  department: string
  credits: number[]
}

@ObservedV2
export class CourseSummary {
  readonly info: CourseInfo
  readonly teachers: string[]
  @Trace reviewCount: number

  constructor(info: CourseInfo, teachers: string[], count: number) {
    this.info = info
    this.teachers = teachers
    this.reviewCount = count
  }
}

export interface Spotlight {
  groupId: number
  name: string
  review: Review
}

export const ratings: Resource[][] = [
  [$r('app.string.reviews_overall'), $r('app.string.reviews_awful'), $r('app.string.reviews_poor'),
    $r('app.string.reviews_neutral'), $r('app.string.reviews_good'), $r('app.string.reviews_great')],
  [$r('app.string.reviews_style'), $r('app.string.reviews_hardest'), $r('app.string.reviews_hard'),
    $r('app.string.reviews_neutral'), $r('app.string.reviews_easy'), $r('app.string.reviews_easiest')],
  [$r('app.string.reviews_load'), $r('app.string.reviews_heaviest'), $r('app.string.reviews_heavy'),
    $r('app.string.reviews_neutral'), $r('app.string.reviews_light'), $r('app.string.reviews_lightest')],
  [$r('app.string.reviews_grading'), $r('app.string.reviews_strictest'), $r('app.string.reviews_strict'),
    $r('app.string.reviews_neutral'), $r('app.string.reviews_lenient'), $r('app.string.reviews_easiest_grade')]
]

export function teacherNames(text: string): string[] {
  return Array.from(new Set(text.split(/[,，、;；\n]/).map((part: string) => part.trim())
    .filter((name: string) => name.length > 0)))
}

export function offeringLabel(course: Offering): string {
  return [course.term, course.classCode].filter((s: string) => s.length > 0).join('  ')
}

export function courseDescription(info: CourseInfo): string {
  const credits = info.credits.map((n: number) => n.toFixed(1)).join(' / ')
  return [info.department, info.code, credits ?
    phrase($r('app.string.reviews_credits'), String(credits)) : ''].filter((s: string) => s.length > 0).join('   ')
}

@ObservedV2
export class CourseGroup {
  readonly info: CourseInfo
  readonly classes: Offering[]
  readonly terms: string[]
  readonly teachers: string[]
  @Trace reviews: Review[]
  private readonly taught = new Map<string, Offering[]>()

  constructor(info: CourseInfo, classes: Offering[], reviews: Review[]) {
    this.info = info
    this.classes = classes
    this.reviews = reviews
    const terms = new Set<string>()
    for (const course of classes) {
      if (course.term) {
        terms.add(course.term)
      }
      for (const name of course.teachers) {
        const offerings = this.taught.get(name) ?? []
        offerings.push(course)
        this.taught.set(name, offerings)
      }
    }
    this.teachers = Array.from(this.taught.keys())
    this.terms = Array.from(terms)
  }

  @Computed
  get average(): number | undefined {
    return averageRating(this.reviews)
  }

  hasJointClasses(teacher: string): boolean {
    return this.taught.get(teacher)?.some((course: Offering) => course.teachers.length > 1) ?? false
  }

  // 读评价与写评价共用同一组教学班。合授班的每位老师都指向这个班。
  offerings(teacher: string, term: string, solo: boolean): Offering[] {
    const classes = teacher ? this.taught.get(teacher) ?? [] : this.classes
    return classes.filter((course: Offering) =>
      (!term || course.term === term) && (!solo || course.teachers.length === 1))
  }

  matching(choices: Offering[]): Review[] {
    const selected = new Set(choices.map((item: Offering) => item.id))
    return this.reviews.filter((review: Review) => selected.has(review.offering.id))
  }

  replace(review: Review): void {
    this.reviews = [review, ...this.reviews.filter((item: Review) => item.id !== review.id)]
  }

  remove(id: number): void {
    this.reviews = this.reviews.filter((item: Review) => item.id !== id)
  }
}

function averageRating(reviews: Review[]): number | undefined {
  const values = reviews.map((review: Review) => review.text.scores[0]).filter((n: number) => n >= 1 && n <= 5)
  if (values.length === 0) {
    return undefined
  }
  // 沿用评教的整档计分。5、5、4 对应 4 档「好评」。
  const mean = values.reduce((total: number, n: number) => total + n, 0) / values.length
  return Math.floor(mean)
}
