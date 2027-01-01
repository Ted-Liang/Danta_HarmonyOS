import { AccountStore, afterFailure, Delivery, DraftFile } from 'core'
import { CourseGroup, Offering, Review, ReviewText } from '../course/CourseGroup'
import { CourseReviews } from '../course/CourseReviews'

export interface ReviewTarget {
  group: CourseGroup
  choices: Offering[]
  selection: string
  review?: Review
  saved: (review: Review) => void
}

interface SavedReview extends ReviewText {
  courseId?: number
  unconfirmed: boolean
}

@ObservedV2
export class ReviewDraft {
  @Trace course?: Offering
  @Trace title: string = ''
  @Trace content: string = ''
  @Trace scores: number[] = [0, 0, 0, 0]
  @Trace state: Delivery = Delivery.Editing
  readonly file: DraftFile<SavedReview>
  private readonly target: ReviewTarget

  constructor(store: AccountStore, target: ReviewTarget) {
    this.target = target
    const original = target.review
    this.file = new DraftFile<SavedReview>(store.records, 'review/' + target.group.info.id + '/' + (original?.id ?? 'new'))
    const draft = this.file.read()
    const text = draft ?? original?.text
    if (text) {
      this.title = text.title
      this.content = text.content
      this.scores = text.scores.length ? text.scores : this.scores
    }
    const saved = target.group.classes.find((item: Offering) => item.id === draft?.courseId)
    this.course = original?.offering ?? saved ?? (target.choices.length === 1 ? target.choices[0] : undefined)
    if (draft?.unconfirmed) {
      this.state = Delivery.Unconfirmed
    }
  }

  @Computed
  get ready(): boolean {
    return this.state === Delivery.Editing && this.course !== undefined &&
      !!this.title.trim() && !!this.content.trim() && this.scores.every((value: number) => value > 0)
  }

  @Monitor('title', 'content', 'scores', 'course')
  changed(): void {
    const filled = this.title || this.content || this.scores.some((n: number) => n > 0)
    this.file.schedule(filled ? this.snapshot() : undefined)
  }

  async submit(courses: CourseReviews, course: Offering): Promise<void> {
    this.state = Delivery.Sending
    const text: ReviewText = { title: this.title.trim(), content: this.content.trim(), scores: this.scores }
    await this.file.write(this.snapshot())
    let accepted: Review
    try {
      accepted = await courses.save(course, text, this.target.review)
    } catch (error) {
      this.state = afterFailure(error as Error)
      await this.file.write(this.snapshot())
      throw error as Error
    }
    await this.accept(accepted)
  }

  // 连接中断后只重读课程。本人、教学班和稿件全部吻合才认领这条评价。
  async findPublished(courses: CourseReviews): Promise<boolean> {
    const current = await courses.load(this.target.group.info.id)
    const original = this.target.review
    const found = current.reviews.find((review: Review) =>
      review.mine && (!original || original.id === review.id) && review.offering.id === this.course?.id &&
      review.text.title === this.title.trim() && review.text.content === this.content.trim() &&
      review.text.scores.join() === this.scores.join())
    if (found) {
      await this.accept(found)
    }
    return !!found
  }

  async resume(): Promise<void> {
    this.state = Delivery.Editing
    await this.file.write(this.snapshot())
  }

  private snapshot(): SavedReview {
    return {
      courseId: this.course?.id, title: this.title, content: this.content, scores: this.scores,
      unconfirmed: this.state === Delivery.Unconfirmed || this.state === Delivery.Sending
    }
  }

  private async accept(review: Review): Promise<void> {
    this.state = Delivery.Sent
    this.target.saved(review)
    await this.file.write(undefined)
  }
}
