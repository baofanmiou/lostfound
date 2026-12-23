import { LostItem, MatchResult } from '../model/LostItem'
import { FallbackMatcher } from './FallbackMatcher'
import { Constants } from '../common/Constants'
import { http } from '@kit.NetworkKit'

interface ChatMessage {
  role: string
  content: string
}

interface ChatRequest {
  model: string
  messages: ChatMessage[]
  temperature: number
}

interface ChatChoice {
  message?: ChatMessage
}

interface ChatResponse {
  choices?: ChatChoice[]
}

export class Matcher {
  static async matchWithFallback(input: LostItem, pool: LostItem[]): Promise<MatchResult[]> {
    if (Constants.LLM_API_KEY.length === 0) {
      return FallbackMatcher.match(input, pool)
    }

    try {
      const llmResults: MatchResult[] = await Matcher.matchWithLLM(input, pool)
      if (llmResults.length > 0) {
        return llmResults
      }
      return FallbackMatcher.match(input, pool)
    } catch (err) {
      console.warn(`LLM match failed, fallback to local: ${JSON.stringify(err)}`)
      return FallbackMatcher.match(input, pool)
    }
  }

  private static async matchWithLLM(input: LostItem, pool: LostItem[]): Promise<MatchResult[]> {
    const poolText: string = pool
      .filter(item => item.type !== input.type)
      .map(item => `id=${item.id}; 类别=${item.category}; 颜色=${item.color}; 地点=${item.location}; 时间=${item.time}; 描述=${item.description}`)
      .join('\n')

    const prompt: string = `用户描述：${input.description}\n候选列表：\n${poolText}\n请返回与用户描述最匹配的候选 id，JSON 数组格式，如 ["mock-1"]，没有匹配返回 []。`

    const req: ChatRequest = {
      model: Constants.LLM_MODEL,
      messages: [
        { role: 'system', content: '你是失物招领匹配助手，只输出 JSON 数组。' },
        { role: 'user', content: prompt }
      ],
      temperature: 0.2
    }

    let httpRequest: http.HttpRequest | undefined = undefined
    try {
      httpRequest = http.createHttp()
      const response: http.HttpResponse = await httpRequest.request(Constants.LLM_ENDPOINT, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${Constants.LLM_API_KEY}`
        },
        extraData: JSON.stringify(req),
        connectTimeout: Constants.LLM_TIMEOUT_MS,
        readTimeout: Constants.LLM_TIMEOUT_MS
      })

      if (response.responseCode !== 200) {
        throw new Error(`HTTP ${response.responseCode}`)
      }

      const bodyStr: string = typeof response.result === 'string' ? response.result : JSON.stringify(response.result)
      const data: ChatResponse = JSON.parse(bodyStr) as ChatResponse
      const content: string = data.choices?.[0]?.message?.content ?? ''
      const ids: string[] = Matcher.parseIds(content)

      const results: MatchResult[] = []
      for (const id of ids) {
        const found: LostItem | undefined = pool.find(item => item.id === id)
        if (found) {
          results.push({
            item: found,
            score: 90,
            reason: 'LLM 语义匹配'
          })
        }
      }
      return results.slice(0, Constants.MAX_MATCH_RESULTS)
    } finally {
      if (httpRequest !== undefined) {
        httpRequest.destroy()
      }
    }
  }

  private static parseIds(content: string): string[] {
    try {
      const start: number = content.indexOf('[')
      const end: number = content.lastIndexOf(']')
      if (start === -1 || end === -1 || end <= start) {
        return []
      }
      const jsonStr: string = content.substring(start, end + 1)
      const parsed: string[] = JSON.parse(jsonStr) as string[]
      if (Array.isArray(parsed)) {
        return parsed.filter((item: string) => typeof item === 'string')
      }
      return []
    } catch (err) {
      console.warn(`parse LLM ids failed: ${JSON.stringify(err)}`)
      return []
    }
  }
}