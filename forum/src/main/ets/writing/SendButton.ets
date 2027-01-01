import { Palette, sheet } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { QuizPage } from '../account/QuizPage'

@ComponentV2
export struct SendButton {
  @Param @Require label: ResourceStr
  @Param @Require ready: boolean
  // 只有新主帖和新回复需要发言资格。编辑和举报直接提交。
  @Param @Require author: ForumAccount | undefined
  @Event send: () => void
  @Local private quiz: boolean = false
  @Local private checking: boolean = false

  build() {
    Button(this.label).fontColor(Palette.onAccent).backgroundColor(Palette.accent)
      .fontSize(15).height(36).padding({ left: 16, right: 16 })
      .enabled(this.ready && !this.checking).onClick(() => this.submit())
      .bindSheet(this.quiz!!, this.questions, sheet($r('app.string.forum_quiz')))
  }

  @Builder
  private questions() {
    if (this.author) {
      QuizPage({ account: this.author, done: () => this.quiz = false })
    }
  }

  private async submit(): Promise<void> {
    const author = this.author
    if (author) {
      this.checking = !author.profile
      const profile = author.profile ?? await author.identify()
      this.checking = false
      if (!profile) {
        this.getUIContext().getPromptAction().showToast({ message: author.profileProblem })
        return
      }
      if (!profile.canPost) {
        this.quiz = true
        return
      }
    }
    this.send()
  }
}
