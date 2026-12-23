import { LostItem, MatchResult } from '../model/LostItem'
import { Constants } from '../common/Constants'

export class FallbackMatcher {
  static match(input: LostItem, pool: LostItem[]): MatchResult[] {
    const results: MatchResult[] = []
    const keywords = FallbackMatcher.extractKeywords(input)

    for (const item of pool) {
      if (item.id === input.id) {
        continue
      }
      if (item.status !== 'open') {
        continue
      }
      if (item.type === input.type) {
        continue
      }

      let score = 0
      const reasons: string[] = []

      if (input.category && item.category && input.category === item.category) {
        score += 40
        reasons.push('类别一致')
      }
      if (input.color && item.color && input.color === item.color) {
        score += 20
        reasons.push('颜色一致')
      }
      if (input.location && item.location &&
        (item.location.includes(input.location) || input.location.includes(item.location))) {
        score += 20
        reasons.push('地点相关')
      }
      if (input.time && item.time &&
        (item.time === input.time || item.time.includes(input.time) || input.time.includes(item.time))) {
        score += 10
        reasons.push('时间接近')
      }

      const text = `${item.category}${item.color}${item.location}${item.description}${item.imageSummary}`
      let kwHit = 0
      for (const kw of keywords) {
        if (kw.length > 0 && text.includes(kw)) {
          kwHit++
        }
      }
      if (kwHit > 0) {
        score += Math.min(kwHit * 4, 20)
        reasons.push('关键词命中')
      }

      if (score > 0) {
        results.push({
          item: item,
          score: score,
          reason: reasons.join('、')
        })
      }
    }

    results.sort((a, b) => b.score - a.score)
    return results.slice(0, Constants.MAX_MATCH_RESULTS)
  }

  private static extractKeywords(input: LostItem): string[] {
    const raw = `${input.category}${input.color}${input.location}${input.description}${input.imageSummary}`
    const cleaned = raw.replace(/[\s,，。；;、.!?！？:：()（）]/g, '')
    const unique = new Set<string>()
    const keywords: string[] = []
    for (let i = 0; i + 1 < cleaned.length; i++) {
      const keyword = cleaned.substring(i, i + 2)
      if (!unique.has(keyword)) {
        unique.add(keyword)
        keywords.push(keyword)
      }
    }
    return keywords
  }
}
