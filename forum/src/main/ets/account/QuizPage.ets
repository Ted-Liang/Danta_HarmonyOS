import { phrase, failureText } from 'core'
import { ActionButton, LoadNotice, Palette } from 'design'
import { ForumAccount } from './ForumAccount'

interface Question {
  id: number
  question: string
  type: string
  options: string[]
}

interface Questions {
  version: number
  questions: Question[]
}

interface Answer {
  id: number
  answer: string[]
}

interface Submission {
  answers: Answer[]
  version: number
}

@ComponentV2
export struct QuizPage {
  @Param @Require account: ForumAccount
  @Event done: () => void
  @Local private paper?: Questions
  @Local private round: Question[] = []
  @Local private index: number = 0
  @Local private answers: Map<number, string[]> = new Map<number, string[]>()
  @Local private problem: string = ''
  @Local private submitting: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  private get current(): Question {
    return this.round[this.index]
  }

  private get selected(): string[] {
    return this.answers.get(this.current.id) ?? []
  }

  build() {
    Column({ space: 12 }) {
      if (this.paper && this.round.length) {
        this.test(this.paper)
      } else {
        LoadNotice({ text: this.problem, loading: !this.problem,
          action: $r('app.string.forum_retry'), onPress: () => this.load() })
      }
    }.height('100%').padding({ left: 18, right: 18, bottom: 24, top: 8 })
  }

  @Builder
  private test(paper: Questions) {
    Text(phrase($r('app.string.forum_progress'), this.index + 1, this.round.length) +
      (this.current.type === 'multi-selection' ? phrase($r('app.string.forum_multi')) : ''))
      .fontSize(14).fontColor(Palette.secondary).width('100%')
    Scroll() {
      Column({ space: 12 }) {
        Text(this.current.question).fontSize(18).fontWeight(FontWeight.Medium)
          .fontColor(Palette.ink).lineHeight(27).width('100%')
        ForEach(this.current.options, (choice: string) => {
          Text(choice).fontSize(16).lineHeight(24).width('100%').padding(15).borderRadius(16)
            .fontColor(this.selected.includes(choice) ? Palette.accent : Palette.ink)
            .backgroundColor(this.selected.includes(choice) ? Palette.tint : Palette.surface)
            .onClick(() => this.select(choice))
        }, (choice: string) => this.current.id + '/' + choice)
      }.width('100%')
    }.layoutWeight(1).align(Alignment.TopStart).enabled(!this.submitting)
    if (this.problem) {
      Text(this.problem).fontColor(Palette.negative).fontSize(14)
    }
    Row({ space: 12 }) {
      if (this.index > 0) {
        ActionButton({ label: $r('app.string.forum_previous'), primary: false,
          active: !this.submitting, onPress: () => this.move(-1) })
          .layoutWeight(1)
      }
      ActionButton({ label: this.index + 1 === this.round.length ? $r('app.string.forum_submit') : $r('app.string.forum_next'),
        pending: this.submitting, active: this.selected.length > 0, onPress: () => this.next(paper) })
        .layoutWeight(1)
    }.width('100%')
  }

  private move(step: number): void {
    this.problem = ''
    this.index += step
  }

  private async load(): Promise<void> {
    this.problem = ''
    try {
      const paper = await this.account.service.getQuestions<Questions>()
      this.round = paper.questions
      this.paper = paper
      if (!paper.questions.length) {
        this.problem = phrase($r('app.string.forum_quiz_error'))
      }
    } catch (error) {
      this.problem = failureText(error as Error)
    }
  }

  private select(choice: string): void {
    const question = this.current
    let values = [choice]
    if (question.type === 'multi-selection') {
      values = this.selected.includes(choice) ? this.selected.filter((item: string) => item !== choice) :
        this.selected.concat(choice)
    }
    this.answers.set(question.id, values)
    this.problem = ''
  }

  private async next(paper: Questions): Promise<void> {
    if (this.index + 1 < this.round.length) {
      this.move(1)
      return
    }
    this.submitting = true
    this.problem = ''
    try {
      // 服务端每次接收整份答卷，重答时只修改错题。
      const answers = paper.questions.map((question: Question): Answer => {
        return { id: question.id, answer: this.answers.get(question.id)! }
      })
      const body: Submission = { answers, version: paper.version }
      const wrong = await this.account.service.submitAnswers(body)
      if (!wrong.length) {
        await this.account.identify()
        this.done()
      } else {
        this.index = 0
        this.round = paper.questions.filter((item: Question) => wrong.includes(item.id))
        this.round.forEach((item: Question) => this.answers.delete(item.id))
        this.problem = phrase($r('app.string.forum_wrong'), this.round.length)
      }
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.submitting = false
    }
  }
}
