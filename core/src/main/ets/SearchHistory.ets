import { AccountStore } from './AccountStore'

@ObservedV2
export class SearchHistory {
  @Trace terms: string[]
  private readonly store: AccountStore
  private readonly key: string

  constructor(store: AccountStore, key: string) {
    this.store = store
    this.key = key
    this.terms = store.read<string[]>(key) ?? []
  }

  remember(...terms: string[]): Promise<void> {
    this.terms = Array.from(new Set(terms.concat(this.terms))).slice(0, 20)
    return this.store.write(this.key, this.terms)
  }

  forget(term: string): Promise<void> {
    this.terms = this.terms.filter((item: string) => item !== term)
    return this.store.write(this.key, this.terms)
  }

  clear(): Promise<void> {
    this.terms = []
    return this.store.remove(this.key)
  }
}
