import { SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { webview } from '@kit.ArkWeb'
import { failureText, Student } from 'core'
import { LoadNotice, pageTitle, Palette, SettingsGroup, SettingsRow } from 'design'
import { Catalog } from './Catalog'
import { HoldForm } from './HoldForm'
import { authorizationCode, barcode, canRenew, HoldTarget, Loan, LoanHistory, Reader, readerLogin, Reservation } from './Reader'

@ComponentV2
export struct ReaderPage {
  @Require @Param reader: Reader
  @Require @Param account: Student
  @Param target: HoldTarget | undefined = undefined
  @Local private reserved: boolean = false
  @Local private problem: ResourceStr = ''
  @Local private signingIn: boolean = false
  private readonly controller = new webview.WebviewController()

  build() {
    HdsNavDestination() {
      if (this.reader.authorized) {
        if (this.target && !this.reserved) {
          HoldForm({ reader: this.reader, target: this.target, done: () => this.reserved = true })
        } else {
          Loans({ reader: this.reader, reserved: this.reserved })
        }
      } else if (this.problem || this.signingIn) {
        LoadNotice({ loading: this.signingIn, text: this.problem, action: $r('app.string.campus_retry'),
          onPress: () => this.problem = '' })
      } else {
        Web({ src: 'about:blank', controller: this.controller, incognitoMode: true })
          .fileAccess(false).domStorageAccess(true).javaScriptAccess(true)
          .onControllerAttached(() => this.open())
          .onOverrideUrlLoading((request: WebResourceRequest) => {
            const code = request.isMainFrame() && authorizationCode(request.getRequestUrl())
            if (code) {
              this.authorize(code)
              return true
            }
            return false
          })
          .onErrorReceive((event) => {
            if (event.request.isMainFrame()) {
              this.problem = $r('app.string.campus_unavailable')
            }
          })
      }
    }
    .titleBar(pageTitle({ title: { mainTitle: this.target && !this.reserved ?
      $r('app.string.campus_hold') : $r('app.string.campus_library_account') } }))
    .backgroundColor(Palette.background)
  }

  private async open(): Promise<void> {
    try {
      await this.account.prepareWeb('https://rwsjcas.fudan.edu.cn/')
      this.controller.loadUrl(readerLogin)
    } catch (error) {
      this.problem = failureText(error as Error)
    }
  }

  private async authorize(code: string): Promise<void> {
    this.signingIn = true
    try {
      await this.reader.authorize(code)
    } catch (error) {
      this.problem = failureText(error as Error)
    } finally {
      this.signingIn = false
    }
  }
}

enum Shelf {
  Loans,
  Holds,
  History,
  PastHolds
}

@ComponentV2
struct Loans {
  @Require @Param reader: Reader
  @Local private current: Catalog<Loan> = this.reader.current()
  @Local private history: Catalog<LoanHistory> = this.reader.history()
  @Param reserved: boolean = false
  @Local private holds: Catalog<Reservation> = this.reader.reservations(false)
  @Local private past: Catalog<Reservation> = this.reader.reservations(true)
  @Local private shelf: Shelf = this.reserved ? Shelf.Holds : Shelf.Loans
  @Local private saving: boolean = false
  private readonly scroll = new Scroller()
  private readonly sections = new SegmentButtonV2Items([
    { text: $r('app.string.campus_loan_now') }, { text: $r('app.string.campus_holds') },
    { text: $r('app.string.campus_loan_history') }, { text: $r('app.string.campus_past_holds') }
  ])

  aboutToAppear(): void {
    this.list.page.refresh()
  }

  build() {
    Column({ space: 12 }) {
      TabSegmentButtonV2({ items: this.sections, selectedIndex: this.shelf,
        $selectedIndex: (index: number) => {
          this.shelf = index
          this.scroll.scrollEdge(Edge.Top)
          if (!this.list.page.value) {
            this.list.page.refresh()
          }
        } }).width('100%')
      Scroll(this.scroll) {
        Column({ space: 10 }) {
          if (this.shelf === Shelf.History) {
            ForEach(this.history.page.value ?? [], (entry: LoanHistory) => {
              SettingsGroup() {
                SettingsRow({ label: entry.catalogueInstance?.title || entry.itemBarcode,
                  description: [entry.loanDate, entry.returnDate].filter(Boolean).join(' – '), arrow: false })
              }
            }, (entry: LoanHistory) => entry.itemBarcode + '/' + entry.loanDate)
          } else if (this.shelf === Shelf.Loans) {
            ForEach(this.current.page.value ?? [], (loan: Loan) => {
              this.volume(loan)
            }, (loan: Loan) => barcode(loan) + '/' + loan.loanLog.dueDate)
          } else {
            ForEach((this.shelf === Shelf.Holds ? this.holds : this.past).page.value ?? [], (item: Reservation) => {
              this.reservation(item)
            }, (item: Reservation) => item.id.toString())
          }
          this.footer()
        }.width('100%').padding({ bottom: 24 })
      }.layoutWeight(1).width('100%').align(Alignment.Top)
    }.padding({ left: 16, right: 16, top: 12 }).height('100%')
  }

  @Builder
  private volume(loan: Loan) {
    SettingsGroup() {
      SettingsRow({ label: loan.itemInfo?.instance?.title || barcode(loan),
        description: $r('app.string.campus_loan_due', loan.loanLog.dueDate), arrow: false })
      if (canRenew(loan)) {
        SettingsRow({ label: $r('app.string.campus_renew'), valueText: loan.itemInfo?.item?.temporaryLocationName ?? '',
          onPress: () => this.confirm(loan.itemInfo?.instance?.title || barcode(loan),
            $r('app.string.campus_renew_confirm'), $r('app.string.campus_renew'), () => this.renew(loan)) })
          .enabled(!this.saving)
      }
    }
  }

  @Builder
  private reservation(item: Reservation) {
    SettingsGroup() {
      SettingsRow({ label: item.instance?.title || item.itemBarcode, valueText: item.status, arrow: false,
        description: [item.pickUpLocationName || item.pickupLocation, item.expectDate].filter(Boolean).join(' · ') })
      if (this.shelf === Shelf.Holds) {
        SettingsRow({ label: $r('app.string.campus_end_hold'), negative: true,
          onPress: () => this.confirm(item.instance?.title || item.itemBarcode, $r('app.string.campus_end_hold_confirm'),
            $r('app.string.campus_end_hold'), () => this.cancel(item)) }).enabled(!this.saving)
      }
    }
  }

  @Builder
  private footer() {
    if (this.list.page.problem || this.list.page.loading || !this.list.page.value?.length) {
      LoadNotice({ loading: this.list.page.loading,
        text: this.list.page.problem ||
          (this.shelf === Shelf.Holds || this.shelf === Shelf.PastHolds ?
            $r('app.string.campus_no_holds') : $r('app.string.campus_no_loans')),
        action: this.list.page.needsLogin ? $r('app.string.campus_verify') :
          this.list.page.problem ? $r('app.string.campus_retry') : '',
        onPress: () => this.list.page.needsLogin ? this.reader.signInAgain() : this.list.page.refresh() })
    } else if (this.list.more) {
      Button($r('app.string.campus_catalog_more'), { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor(Palette.accent).onClick(() => this.list.page.refresh())
    }
  }

  get list(): Catalog<Loan> | Catalog<LoanHistory> | Catalog<Reservation> {
    switch (this.shelf) {
      case Shelf.Loans: return this.current
      case Shelf.Holds: return this.holds
      case Shelf.History: return this.history
      case Shelf.PastHolds: return this.past
    }
  }

  private confirm(book: string, title: Resource, label: Resource, action: () => Promise<void>): void {
    this.getUIContext().showAlertDialog({
      title, message: book,
      primaryButton: { value: $r('app.string.campus_cancel'), action: () => {} },
      secondaryButton: { value: label, action: () => this.save(action) }
    })
  }

  private async save(action: () => Promise<void>): Promise<void> {
    this.saving = true
    try {
      await action()
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: failureText(error as Error) })
    } finally {
      this.saving = false
    }
  }

  private async renew(loan: Loan): Promise<void> {
    await this.reader.renew(loan)
    this.getUIContext().getPromptAction().showToast({ message: $r('app.string.campus_renew_done') })
    this.current = this.reader.current()
    this.current.page.refresh()
  }

  private async cancel(item: Reservation): Promise<void> {
    await this.reader.cancel(item)
    this.holds = this.reader.reservations(false)
    this.past = this.reader.reservations(true)
    this.list.page.refresh()
  }
}
