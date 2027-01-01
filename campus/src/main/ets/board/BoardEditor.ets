import { moveItem, Preference } from 'core'
import { Card, cardFor, defaults, Layout, Service, services } from './CardOrder'

@ObservedV2
export class BoardEditor {
  @Trace private draft?: Layout
  @Trace previous?: Layout
  private readonly saved: Preference<Layout>

  constructor(saved: Preference<Layout>) {
    this.saved = saved
  }

  get editing(): boolean {
    return this.draft !== undefined
  }

  get layout(): Layout {
    return this.draft ?? this.saved.value
  }

  get cards(): Card[] {
    return this.layout.cards
  }

  @Computed
  get more(): Card[] {
    const chosen = new Set(this.cards.map((card: Card) => card.key))
    return services().map(cardFor).concat(this.layout.shortcuts).filter((card: Card) => !chosen.has(card.key))
  }

  begin(): void {
    this.draft = this.layout
  }

  private arrange(cards: Card[], shortcuts: Card[] = this.layout.shortcuts): void {
    this.previous = this.layout
    this.draft = { cards, shortcuts }
  }

  move(from: number, to: number): void {
    this.arrange(moveItem(this.cards, from, to))
  }

  remove(card: Card): void {
    this.arrange(this.cards.filter((item: Card) => item.key !== card.key))
  }

  reset(): void {
    this.arrange(defaults())
  }

  undo(): void {
    this.draft = this.previous
    this.previous = undefined
  }

  add(card: Card): void {
    this.arrange(this.cards.concat(card))
  }

  update(link: Card): void {
    const shortcuts = this.layout.shortcuts.filter((item: Card) => item.key !== link.key)
    const chosen = this.cards.some((item: Card) => item.key === link.key)
    const cards = chosen ? this.cards.map((item: Card) => item.key === link.key ? link : item) : this.cards.concat(link)
    this.arrange(cards, shortcuts.concat(link))
  }

  async finish(): Promise<Service[]> {
    const original = this.saved.value.cards
    const added = this.cards.filter((card: Card) => !original.some((old: Card) => old.key === card.key))
    await this.saved.set(this.layout)
    this.draft = undefined
    this.previous = undefined
    return added.map((card: Card) => card.service)
  }
}
