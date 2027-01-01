import { AuthorizedClient, VerificationRequired } from 'core'
import { HoleData, Posts } from '../main/ets/api/PostData'
import { Favorites } from '../main/ets/collection/HoleCollection'
import { describe, expect, it } from '@ohos/hypium'
import { dayOf } from 'core'
import { brief, Floor, namedTags, Tag } from '../main/ets/reading/Post'
import { Kind, paragraphs, Part, Picture } from '../main/ets/reading/PostText'
import { Order, TagFilter } from '../main/ets/feed/HoleFeed'
import { searchPath } from '../main/ets/search/Matches'
import { destination, matchingTags, references } from '../main/ets/search/SearchSuggestions'
import { excerpts } from '../main/ets/search/SearchHit'

function samplePost(stars: number): HoleData {
  return { hole_id: 16, division_id: 1, time_created: '', time_updated: '', reply: 0, favorite_count: stars,
    floors: { first_floor: { floor_id: 17, hole_id: 16, ranking: 0, content: '', anonyname: '', time_created: '' } } }
}

interface MembershipResponse {
  data: number[]
}

// 本机单元测试只运行数据层，操作名称由用例给出。
class TestFavorites extends Favorites {
  get label(): string {
    return '收藏'
  }
}

class ForumStub implements AuthorizedClient {
  failure?: VerificationRequired

  async query<T>(action: string, path: string): Promise<T> {
    if (this.failure) {
      throw this.failure
    }
    const response: MembershipResponse = { data: [16] }
    return response as T
  }

  async submit<T>(action: string, method: string, path: string, body?: object): Promise<T> {
    const response: MembershipResponse = { data: [] }
    return response as T
  }

  async commit(action: string, method: string, path: string, body?: object): Promise<void> {}
}

export default function forumTest() {
  describe('Favorites', () => {
    it('keepsTheNewCountWhenAnOldFeedArrives', 0, async () => {
      const posts = new Posts(new ForumStub())
      const favorites = new TestFavorites(posts)
      const hole = posts.hole(samplePost(1))
      await favorites.star(hole)
      const preview = posts.hole(samplePost(1))
      expect(favorites.has(16)).assertFalse()
      expect(preview.favoriteCount).assertEqual(0)
    })

    it('preservesTheOriginalVerificationAction', 0, async () => {
      const client = new ForumStub()
      const challenge = new VerificationRequired('验证', async () => true)
      client.failure = challenge
      const posts = new Posts(client)
      let failure: VerificationRequired | undefined
      try {
        await new TestFavorites(posts).star(posts.hole(samplePost(1)))
      } catch (error) {
        failure = error as VerificationRequired
      }
      expect(failure === challenge).assertTrue()
    })
  })

  describe('PostText', () => {
    it('placesEachMentionAtItsMarker', 0, () => {
      const root = new Floor(105, 23, 0, '')
      const reply = new Floor(109, 23, 4, '')
      const rows = paragraphs('##109\n#23\n正文里的 ##110', [root, reply])
      expect(rows.length).assertEqual(3)
      expect((rows[0] as Floor).number).assertEqual(5)
      expect((rows[1] as Floor).number).assertEqual(1)
      const text = rows[2] as Part[]
      expect(text[0].text).assertEqual('正文里的 ')
      expect(text[1].kind).assertEqual(Kind.Floor)
      expect(text[1].link).assertEqual('110')
    })

    it('separatesDisplayFormulasFromInlineText', 0, () => {
      const rows = paragraphs('对于 $x^2$，有\n$$\\frac{x^2}{2}$$\n参考 ##11', [])
      expect(rows.length).assertEqual(3)
      expect((rows[0] as Part[])[1].kind).assertEqual(Kind.Formula)
      expect((rows[1] as Part[])[0].kind).assertEqual(Kind.DisplayFormula)
      expect((rows[1] as Part[])[0].text).assertEqual('\\frac{x^2}{2}')
      expect((rows[2] as Part[])[1].link).assertEqual('11')
    })

    it('keepsStickersInlineAndPhotographsInTheGallery', 0, () => {
      const rows = paragraphs('![](danxi_roped)早![](dx_hug)\n![日出](https://example.org/sky.webp)\n', [])
      const run = rows[0] as Part[]
      expect(run[0].link).assertEqual('dx_roped')
      expect(run[1].text).assertEqual('早')
      expect(run[2].kind).assertEqual(Kind.Sticker)
      expect((rows[1] as Picture).label).assertEqual('日出')
      expect(rows.length).assertEqual(2)
    })

    it('keepsTheMarkdownLabelAndDistinguishesAReplyFromAPost', 0, () => {
      const parts = paragraphs('[看原帖](fduhole://navigation/forum-hole?hole-id=23)，danxi://forum/floor/456', [])[0] as Part[]
      expect(parts[0].kind).assertEqual(Kind.Hole)
      expect(parts[0].text).assertEqual('看原帖')
      expect(parts[0].link).assertEqual('23')
      expect(parts[2].kind).assertEqual(Kind.Floor)
      expect(parts[2].text).assertEqual('##456')
      expect(parts[2].link).assertEqual('456')
    })
  })

  describe('ForumSearch', () => {
    it('keepsPopularTagsVisibleWhenHistoricalEntriesHaveNoName', 0, () => {
      const input: Tag[] = [{ name: '自习' }, { name: '默认' }, { name: '　 ' }, { name: '图书馆' }]
      for (let i = 0; i < 26; i++) {
        input.push({ name: '' })
      }
      const tags = namedTags(input)
      expect(matchingTags(tags, '').join('/')).assertEqual('自习/图书馆')
      expect(matchingTags(tags, '', ['自习']).join('/')).assertEqual('图书馆')
    })

    it('offersTagsFromTheFullCatalogAndKeepsTheirOriginalNames', 0, () => {
      const tags: Tag[] = [{ name: '选修微积分' }, { name: '微积分A' }, { name: '微积分' }, { name: 'C++' }]
      expect(matchingTags(tags, '微积分').join('/')).assertEqual('微积分/微积分A/选修微积分')
      expect(matchingTags(tags, ' c++ ')[0]).assertEqual('C++')
      expect(matchingTags(tags, '微积分', ['微积分']).length).assertEqual(2)
    })

    it('distinguishesPostAndReplyNumbersInASharedPassage', 0, () => {
      const refs = references('见 #10248 中的 ##102483，引用 ##102483')
      expect(refs.join(',')).assertEqual('#10248,##102483')
      expect(destination(refs[0]).id).assertEqual(10248)
      expect(destination(refs[1]).floor).assertEqual(102483)
    })

    it('restrictsTagsByPostDateAndKeepsThePageCursor', 0, () => {
      const day = dayOf(2027, 1, 1)
      const filter = new TagFilter(['微积分', 'C++'], { start: day, end: day })
      const first = decodeURIComponent(filter.query())
      expect(filter.order).assertEqual(Order.Post)
      expect(first.includes('&tags=微积分&tags=C++')).assertTrue()
      expect(first.includes('created_start=2026-12-31T16:00:00.000Z')).assertTrue()
      expect(first.includes('offset=2027-01-01T16:00:00.000Z')).assertTrue()
      expect(filter.query('2027-01-01T02:00:00Z').includes('offset=')).assertFalse()
    })

    it('keepsTheWholeLastDayInShanghai', 0, () => {
      const day = dayOf(2027, 1, 1)
      const path = searchPath('C++ & C#', true, { start: day, end: day }, 15)
      expect(path.includes('search=C%2B%2B%20%26%20C%23')).assertTrue()
      expect(path.includes('start_time=' + Date.UTC(2026, 11, 31, 16) / 1000)).assertTrue()
      expect(path.includes('end_time=' + Date.UTC(2027, 0, 1, 15, 59, 59) / 1000)).assertTrue()
    })

    it('treatsPunctuationAsPartOfTheQuery', 0, () => {
      expect(excerpts('C++ 课程', 'C++', true)[1]).assertEqual('C++')
      expect(excerpts('C++ 课程', 'C++ 课', true)[1]).assertEqual('C++ 课')
      expect(excerpts('C++ 课程', 'C++ 课', false)[3]).assertEqual('课')
    })

    it('doesNotQuoteTheHiddenBodyInThePreview', 0, () => {
      const reply = new Floor(12, 2, 4, '')
      reply.content = '##11\n正文里的 ##10'
      expect(brief(reply)).assertEqual('正文里的 ##10')
      reply.fold = ['剧透', '含图片']
      expect(brief(reply)).assertEqual('剧透 含图片')
    })
  })
}
