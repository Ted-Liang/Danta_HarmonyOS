import { phrase, failureText } from 'core'
import { LoadNotice, Palette } from 'design'
import { ForumAccount } from '../account/ForumAccount'
import { relativeTime } from './Post'
import { Floor } from './Post'

interface SummaryResponse {
  message: string
  data?: Summary
}

interface Summary {
  summary: string
  branches: Branch[]
  generated_at: string
}

interface Branch {
  id: number
  label: string
  content: string
  representative_floors: number[]
}

interface Rating {
  hole_id: number
  feedback_type: string
  reason?: string
}

@ComponentV2
export struct PostSummary {
  @Require @Param account: ForumAccount
  @Require @Param holeId: number
  @Require @Param replies: Floor[]
  @Event locate: (id: number) => void
  @Local private summary?: Summary
  @Local private problem: string = ''
  @Local private loading: boolean = false
  @Local private rating: string = ''
  @Local private correcting: boolean = false
  @Local private reason: string = ''
  @Local private sending: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        if (this.summary) {
          Row() {
            Text($r('app.string.forum_ai')).fontColor(Palette.secondary).fontSize(14)
            Blank()
            Text(relativeTime(this.summary.generated_at)).fontColor(Palette.secondary).fontSize(14)
          }.width('100%')
          Column({ space: 14 }) {
            Text(this.summary.summary).fontColor(Palette.ink).fontSize(16).lineHeight(25)
            ForEach(this.summary.branches, (branch: Branch) => {
              Divider().color(Palette.separator)
              Text(branch.label).fontWeight(FontWeight.Bold).fontColor(Palette.ink).fontSize(17)
              Text(branch.content).fontColor(Palette.ink).fontSize(16).lineHeight(25)
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(branch.representative_floors, (id: number) => {
                  Button(this.floorName(id), { buttonStyle: ButtonStyleMode.TEXTUAL })
                    .fontColor(Palette.accent).onClick(() => this.locate(id))
                })
              }
            }, (branch: Branch) => String(branch.id))
          }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(20).backgroundColor(Palette.surface)
          Row({ space: 18 }) {
            this.rate(true)
            this.rate(false)
          }.enabled(!this.rating && !this.sending)
          if (this.correcting) {
            TextArea({ text: this.reason, placeholder: $r('app.string.forum_why') }).backgroundColor(Palette.surface)
              .fontColor(Palette.ink).height(110).onChange((text: string) => this.reason = text)
            Button($r('app.string.forum_send_feedback')).backgroundColor(Palette.accent)
              .fontColor(Palette.onAccent).enabled(!this.sending)
              .onClick(() => this.submit('downvote'))
          }
        } else {
          LoadNotice({ text: this.problem, loading: this.loading,
            action: $r('app.string.forum_retry'), onPress: () => this.load() })
        }
      }.width('100%').padding({ left: 16, right: 16, bottom: 24 })
    }.width('100%').height('100%').align(Alignment.Top)
  }

  @Builder
  private rate(up: boolean) {
    Row({ space: 6 }) {
      SymbolGlyph(up ? $r('sys.symbol.hand_thumbsup') : $r('sys.symbol.hand_thumbsdown'))
        .fontSize(19).fontColor([this.rating === (up ? 'upvote' : 'downvote') ? Palette.accent : Palette.secondary])
      Text(up ? $r('app.string.forum_good') : $r('app.string.forum_bad')).fontColor(Palette.ink).fontSize(15)
    }.height(44).onClick(() => {
      if (up) {
        this.submit('upvote')
      } else {
        this.correcting = !this.correcting
      }
    })
  }

  private floorName(id: number): string {
    const reply = this.replies.find((row: Floor) => row.floorId === id)
    return reply ? phrase($r('app.string.forum_floor'), reply.number) : '##' + id
  }

  private async load(): Promise<void> {
    this.loading = true
    this.problem = ''
    try {
      const response = await this.account.client.query<SummaryResponse>(phrase($r('app.string.forum_summary')),
        '/holes/' + this.holeId + '/summary')
      this.summary = response.data
      this.problem = response.message || phrase($r('app.string.forum_no_summary'))
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.loading = false
    }
  }

  private async submit(type: string): Promise<void> {
    this.sending = true
    const rating: Rating = { hole_id: this.holeId, feedback_type: type, reason: type === 'downvote' ? this.reason.trim() : undefined }
    try {
      await this.account.client.commit(phrase($r('app.string.forum_feedback')), 'POST',
        '/holes/' + this.holeId + '/summary/feedback', rating)
      this.rating = type
      this.correcting = false
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.forum_thanks') })
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    } finally {
      this.sending = false
    }
  }
}
