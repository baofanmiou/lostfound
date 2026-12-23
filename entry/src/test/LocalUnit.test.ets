import { describe, expect, it } from '@ohos/hypium'
import { IntentAgent } from '../main/ets/agent/IntentAgent'
import { FallbackMatcher } from '../main/ets/agent/FallbackMatcher'
import { createSeedItems, LostItem } from '../main/ets/model/LostItem'

function umbrellaQuery(): LostItem {
  return {
    id: 'query',
    type: 'lost',
    category: '雨伞',
    color: '黑色',
    location: '图书馆',
    latitude: 0,
    longitude: 0,
    locatedAddress: '',
    time: '昨天',
    description: '昨天在图书馆丢了一把黑色雨伞',
    photoPath: '',
    imageSummary: '',
    contact: '',
    status: 'open',
    createdAt: Date.now(),
    mine: true
  }
}

export default function localUnitTest() {
  describe('IntentAgent', () => {
    it('parseLostUmbrella', 0, () => {
      const intent = IntentAgent.parse('昨天在图书馆丢了一把黑色雨伞')
      expect(intent.type).assertEqual('lost')
      expect(intent.category).assertEqual('雨伞')
      expect(intent.color).assertEqual('黑色')
      expect(intent.location).assertEqual('图书馆')
      expect(intent.time).assertEqual('昨天')
    })

    it('parseFoundCampusCard', 0, () => {
      const intent = IntentAgent.parse('食堂捡到一张蓝色校园卡')
      expect(intent.type).assertEqual('found')
      expect(intent.category).assertEqual('证件')
      expect(intent.color).assertEqual('蓝色')
      expect(intent.location).assertEqual('食堂')
    })

    it('normalizeLlmSynonyms', 0, () => {
      expect(IntentAgent.normalizeCategory('充电宝')).assertEqual('电子产品')
      expect(IntentAgent.normalizeCategory('校园卡')).assertEqual('证件')
      expect(IntentAgent.normalizeColor('黑')).assertEqual('黑色')
    })

    it('emptyCategoryWhenUnknown', 0, () => {
      const intent = IntentAgent.parse('丢了一个奇怪的东西')
      expect(intent.type).assertEqual('lost')
      expect(intent.category).assertEqual('')
    })
  })

  describe('FallbackMatcher', () => {
    it('matchesBlackUmbrella', 0, () => {
      const results = FallbackMatcher.match(umbrellaQuery(), createSeedItems())
      expect(results.length > 0).assertTrue()
      expect(results[0].item.id).assertEqual('seed-1')
    })

    it('usesImageSummaryForOfflineMatch', 0, () => {
      const query = umbrellaQuery()
      query.category = ''
      query.color = ''
      query.location = ''
      query.time = ''
      query.description = ''
      query.imageSummary = '黑色雨伞'
      const results = FallbackMatcher.match(query, createSeedItems())
      expect(results.length > 0).assertTrue()
      expect(results[0].item.id).assertEqual('seed-1')
    })

    it('skipsSameTypeAndClosed', 0, () => {
      const pool = createSeedItems()
      pool[0].status = 'closed'
      const sameTypeItem: LostItem = {
        id: 'same-type',
        type: 'lost',
        category: '雨伞',
        color: '黑色',
        location: '图书馆',
        latitude: 0,
        longitude: 0,
        locatedAddress: '',
        time: '昨天',
        description: '自己丢的黑色雨伞',
        photoPath: '',
        imageSummary: '',
        contact: '',
        status: 'open',
        createdAt: Date.now(),
        mine: true
      }
      const results = FallbackMatcher.match(umbrellaQuery(), [pool[0], sameTypeItem])
      expect(results.length).assertEqual(0)
    })
  })
}
