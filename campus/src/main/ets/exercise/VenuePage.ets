import { HdsNavDestination } from '@kit.UIDesignKit'
import { webview } from '@kit.ArkWeb'
import { Student } from 'core'
import { LoadNotice, pageTitle, Palette, sheet } from 'design'
import { CardTransition } from '../board/CardTransition'
import { myBookings, venueDirectory, Venues } from './Venues'
import { VenueSheet } from './VenueSheet'

@ComponentV2
export struct VenuePage {
  @Require @Param motion: CardTransition
  @Require @Param account: Student
  @Local private available: boolean = false
  @Local private searching: boolean = false
  @Local private failed: boolean = false
  private readonly page = new webview.WebviewController()
  private readonly venues = new Venues(this.page)

  build() {
    HdsNavDestination() {
      Column() {
        Row({ space: 10 }) {
          Button($r('app.string.campus_venue_date')).layoutWeight(1).height(40).fontSize(15)
            .backgroundColor(Palette.accent).enabled(this.available).onClick(() => this.searching = true)
          Button($r('app.string.campus_my_bookings')).layoutWeight(1).height(40).fontSize(15)
            .fontColor(Palette.accent).backgroundColor(Palette.surface)
            .enabled(this.available).onClick(() => this.page.loadUrl(myBookings))
        }.padding({ left: 16, right: 16, top: 8, bottom: 12 }).width('100%')
        if (this.failed) {
          LoadNotice({ text: $r('app.string.campus_unavailable'), action: $r('app.string.campus_retry'),
            onPress: () => this.failed = false })
        } else {
          Web({ src: 'about:blank', controller: this.page, incognitoMode: true })
            .width('100%').layoutWeight(1).fileAccess(false).domStorageAccess(true).javaScriptAccess(true)
            .onControllerAttached(() => this.open())
            .onPageBegin(() => this.available = false)
            .onPageEnd((event) => this.available = !!event?.url.startsWith('https://booking.fudan.edu.cn/reservation/fe/'))
            .onErrorReceive((event) => {
              if (event.request.isMainFrame()) {
                this.failed = true
              }
            })
        }
      }.height('100%').width('100%')
    }
    .titleBar(pageTitle({ title: { mainTitle: $r('app.string.campus_venues') } }))
    .backgroundColor(Palette.background).attributeModifier(this.motion.frame)
    .bindSheet(this.searching!!, this.slots, sheet($r('app.string.campus_venue_date')))
    .onBackPressed(() => {
      if (!this.failed && this.page.accessBackward()) {
        this.page.backward()
        return true
      }
      return false
    })
  }

  private async open(): Promise<void> {
    try {
      await this.account.prepareWeb(venueDirectory)
      this.page.loadUrl(venueDirectory)
    } catch {
      this.failed = true
    }
  }

  @Builder
  private slots() {
    VenueSheet({ source: this.venues, open: (address: string) => {
      this.searching = false
      this.page.loadUrl(address)
    } })
  }
}
