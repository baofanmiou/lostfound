import { util } from '@kit.ArkTS'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AgentIntent, AgentOutcome, ChatMessage, ContentPart, ToolCall, ToolDef } from './AgentTypes'
import { IntentAgent } from './IntentAgent'
import { FallbackMatcher } from './FallbackMatcher'
import { LlmClient } from './LlmClient'
import { ItemStore } from '../data/ItemStore'
import { SettingsService } from '../service/SettingsService'
import { PhotoService } from '../service/PhotoService'
import { LocationInfo } from '../service/LocationService'
import { Constants } from '../common/Constants'
import { LostItem, MatchResult } from '../model/LostItem'

const DOMAIN = 0x0000
const TAG = 'AgentService'

interface IntentJson {
  type?: string
  category?: string
  color?: string
  location?: string
  time?: string
  imageSummary?: string
}

interface SearchArgs {
  category?: string
  color?: string
  location?: string
  keyword?: string
}

interface FinishMatchArgs {
  id?: string
  reason?: string
}

interface FinishArgs {
  matches?: FinishMatchArgs[]
  summary?: string
}

interface ToolCandidate {
  id: string
  type: string
  category: string
  color: string
  location: string
  time: string
  description: string
  imageSummary: string
  contact: string
  score: number
  reason: string
}

export class AgentService {
  private static readonly INTENT_PROMPT: string =
    '你是校园失物招领应用的意图识别助手。请从用户的一句话和可选图片中提取结构化信息，只输出一个 JSON 对象，不要输出 Markdown 或解释。\n' +
    'JSON 字段：\n' +
    'type: "lost" 表示用户丢失物品，"found" 表示用户捡到/拾到物品；\n' +
    'category: 物品类别，例如 雨伞、证件、钥匙、耳机、电子产品、水杯、书包、钱包，不确定则为空字符串；\n' +
    'color: 颜色，未提及则为空字符串；\n' +
    'location: 地点，未提及则为空字符串；\n' +
    'time: 时间，未提及则为空字符串；\n' +
    'imageSummary: 如果用户提供了图片，用一句简短中文描述图片中识别到的物品（类别、颜色、可见文字等）；没有图片则为空字符串。\n' +
    '如果提供了图片，请结合图片判断类别和颜色；描述中出现“捡到、拾到、招领”时，type 必须是 found。'

  private static readonly MATCH_PROMPT: string =
    '你是校园失物招领匹配 Agent。用户发布了一条失物或招领信息，你需要从本地候选中找出最可能对应的物品。\n' +
    '工作步骤：\n' +
    '1. 必须先调用 search_items 工具，传入你认为相关的类别、颜色、地点或关键词，工具会返回候选列表和本地相似度；\n' +
    '2. 阅读候选列表后，选择真正可能匹配的物品 id，调用 finish 工具，返回 matches 数组和给用户的 summary；\n' +
    '3. 只能使用 search_items 返回过的 id，不要编造 id；\n' +
    '4. 如果没有合理匹配，matches 返回空数组，并在 summary 中说明未找到；\n' +
    '5. 每个 match 的 reason 用简短中文说明为什么匹配。\n' +
    '请直接调用工具，不要输出大段解释。'

  static async publish(text: string, contact: string, allowAsk: boolean,
    photoPath: string, location: LocationInfo | undefined): Promise<AgentOutcome> {
    const cleanText = text.trim()
    const cleanContact = contact.trim()
    const locationHint = location === undefined ? '' : location.address
    const intent = await AgentService.parseIntent(cleanText, photoPath, locationHint)

    if (allowAsk) {
      if (intent.category.trim().length === 0) {
        return {
          status: 'need_info',
          field: 'category',
          question: AgentService.categoryQuestion(intent.type)
        }
      }
      if (intent.location.trim().length === 0) {
        return {
          status: 'need_info',
          field: 'location',
          question: AgentService.locationQuestion(intent.type)
        }
      }
    }

    const item: LostItem = {
      id: util.generateRandomUUID(),
      type: intent.type,
      category: intent.category,
      color: intent.color,
      location: intent.location,
      latitude: location === undefined ? 0 : location.latitude,
      longitude: location === undefined ? 0 : location.longitude,
      locatedAddress: location === undefined ? '' : location.address,
      time: intent.time.length > 0 ? intent.time : '刚刚',
      description: cleanText,
      photoPath: photoPath,
      imageSummary: intent.imageSummary,
      contact: cleanContact,
      status: 'open',
      createdAt: Date.now(),
      mine: true
    }
    await ItemStore.add(item)

    const steps: string[] = []
    steps.push(intent.source === 'llm' ? '意图识别：LLM 成功' : '意图识别：本地规则')
    AgentService.appendVisionStep(steps, intent, photoPath)
    return await AgentService.runMatch(item, steps)
  }

  static async edit(itemId: string, text: string, contact: string, allowAsk: boolean,
    photoPath: string, location: LocationInfo | undefined): Promise<AgentOutcome> {
    const existing = ItemStore.getById(itemId)
    if (existing === undefined) {
      throw new Error('要修改的条目不存在')
    }
    const cleanText = text.trim()
    const cleanContact = contact.trim()
    const locationHint = location === undefined ? '' : location.address
    const intent = await AgentService.parseIntent(cleanText, photoPath, locationHint)

    if (allowAsk) {
      if (intent.category.trim().length === 0) {
        return {
          status: 'need_info',
          field: 'category',
          question: AgentService.categoryQuestion(intent.type)
        }
      }
      if (intent.location.trim().length === 0) {
        return {
          status: 'need_info',
          field: 'location',
          question: AgentService.locationQuestion(intent.type)
        }
      }
    }

    const item: LostItem = {
      id: existing.id,
      type: intent.type,
      category: intent.category,
      color: intent.color,
      location: intent.location,
      latitude: location === undefined ? 0 : location.latitude,
      longitude: location === undefined ? 0 : location.longitude,
      locatedAddress: location === undefined ? '' : location.address,
      time: intent.time.length > 0 ? intent.time : (existing.time.length > 0 ? existing.time : '刚刚'),
      description: cleanText,
      photoPath: photoPath,
      imageSummary: intent.imageSummary,
      contact: cleanContact,
      status: existing.status,
      createdAt: existing.createdAt,
      mine: existing.mine
    }
    await ItemStore.update(item)

    const steps: string[] = []
    steps.push(intent.source === 'llm' ? '意图识别：LLM 成功' : '意图识别：本地规则')
    AgentService.appendVisionStep(steps, intent, photoPath)
    return await AgentService.runMatch(item, steps)
  }

  private static appendVisionStep(steps: string[], intent: AgentIntent, photoPath: string): void {
    if (photoPath.length === 0) {
      return
    }
    if (intent.visionUsed) {
      steps.push('AI 识图：已结合图片完成识别')
    } else if (SettingsService.hasApiKey()) {
      steps.push('AI 识图：未成功，使用文字信息')
    } else {
      steps.push('AI 识图：未配置 API Key，使用文字信息')
    }
  }

  static async matchItem(item: LostItem): Promise<AgentOutcome> {
    const steps: string[] = []
    return await AgentService.runMatch(item, steps)
  }

  private static async parseIntent(text: string, photoPath: string,
    locationHint: string): Promise<AgentIntent> {
    const local = IntentAgent.parse(text)
    if (local.location.length === 0 && locationHint.trim().length > 0) {
      local.location = locationHint.trim()
    }
    if (!SettingsService.hasApiKey()) {
      return local
    }
    if (photoPath.length > 0) {
      try {
        const base64 = await PhotoService.readBase64(photoPath)
        if (base64.length > 0) {
          const userContent: ContentPart[] = [
            { type: 'text', text: text },
            {
              type: 'image_url',
              image_url: {
                url: `data:image/jpeg;base64,${base64}`,
                detail: 'low'
              }
            }
          ]
          const response = await LlmClient.chat([
            { role: 'system', content: AgentService.INTENT_PROMPT },
            { role: 'user', content: userContent }
          ])
          const parsed = AgentService.parseIntentJson(LlmClient.messageText(response))
          if (parsed !== undefined) {
            return AgentService.toIntent(parsed, local, text, true)
          }
        }
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'vision intent failed, retry text-only: %{public}s', String(err))
      }
    }
    try {
      const response = await LlmClient.chat([
        { role: 'system', content: AgentService.INTENT_PROMPT },
        { role: 'user', content: text }
      ])
      const parsed = AgentService.parseIntentJson(LlmClient.messageText(response))
      if (parsed === undefined) {
        return local
      }
      return AgentService.toIntent(parsed, local, text, false)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'intent llm failed, fallback to local: %{public}s', String(err))
      return local
    }
  }

  private static toIntent(parsed: IntentJson, local: AgentIntent, text: string,
    visionUsed: boolean): AgentIntent {
    const rawType = (parsed.type ?? '').trim().toLowerCase()
    let type = local.type
    if (rawType === 'found' || rawType.includes('found') || rawType.includes('捡') ||
      rawType.includes('拾') || rawType.includes('招领')) {
      type = 'found'
    } else if (rawType === 'lost' || rawType.includes('lost') || rawType.includes('丢') ||
      rawType.includes('失')) {
      type = 'lost'
    }
    return {
      type: type,
      category: AgentService.pick(IntentAgent.normalizeCategory(parsed.category ?? ''), local.category),
      color: AgentService.pick(IntentAgent.normalizeColor(parsed.color ?? ''), local.color),
      location: AgentService.pick((parsed.location ?? '').trim(), local.location),
      time: AgentService.pick((parsed.time ?? '').trim(), local.time),
      description: text,
      imageSummary: (parsed.imageSummary ?? '').trim(),
      visionUsed: visionUsed,
      source: 'llm'
    }
  }

  private static async runMatch(item: LostItem, steps: string[]): Promise<AgentOutcome> {
    const pool = ItemStore.getItems().filter(existing =>
      existing.status === 'open' && existing.id !== item.id && existing.type !== item.type)

    if (!SettingsService.hasApiKey()) {
      return AgentService.localOutcome(item, pool, steps, '未配置 API Key')
    }

    try {
      steps.push('匹配：启动 AI Agent（工具调用）')
      const result = await AgentService.runToolLoop(item, pool, steps)
      return {
        status: 'done',
        item: item,
        results: result.results,
        summary: result.summary,
        steps: steps,
        source: 'llm'
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'agent match failed, fallback to local: %{public}s', String(err))
      return AgentService.localOutcome(item, pool, steps, 'AI 匹配失败')
    }
  }

  private static localOutcome(item: LostItem, pool: LostItem[], steps: string[],
    reason: string): AgentOutcome {
    const results = FallbackMatcher.match(item, pool)
    const countText = results.length > 0 ? `找到 ${results.length} 条可能匹配。` : '未找到明显匹配。'
    steps.push(`匹配：本地规则（${reason}）`)
    return {
      status: 'done',
      item: item,
      results: results,
      summary: `${reason}，已使用本地规则匹配。${countText}`,
      steps: steps,
      source: 'local'
    }
  }

  private static async runToolLoop(item: LostItem, pool: LostItem[],
    steps: string[]): Promise<MatchToolResult> {
    const messages: ChatMessage[] = [
      { role: 'system', content: AgentService.MATCH_PROMPT },
      { role: 'user', content: AgentService.buildMatchPrompt(item) }
    ]
    const tools: ToolDef[] = [AgentService.searchTool(), AgentService.finishTool()]
    const candidateMap = new Map<string, LostItem>()
    const scoreMap = new Map<string, number>()
    const reasonMap = new Map<string, string>()
    let hasSearch = false
    let finished = false
    let finalResults: MatchResult[] = []
    let summary = ''

    for (let step = 0; step < Constants.MAX_AGENT_STEPS; step++) {
      const response = await LlmClient.chat(messages, tools)
      const calls: ToolCall[] = response.tool_calls ?? []

      if (calls.length === 0) {
        const assistantMessage: ChatMessage = {
          role: 'assistant',
          content: LlmClient.messageText(response)
        }
        if (response.reasoning_content !== undefined) {
          assistantMessage.reasoning_content = response.reasoning_content
        }
        messages.push(assistantMessage)
        if (!hasSearch) {
          messages.push({ role: 'user', content: '请先调用 search_items 工具检索候选，再决定匹配结果。' })
        } else {
          messages.push({ role: 'user', content: '请调用 finish 工具返回最终 matches 和 summary。' })
        }
        continue
      }

      const assistantMessage: ChatMessage = {
        role: 'assistant',
        tool_calls: calls
      }
      const assistantContent = LlmClient.messageText(response)
      if (assistantContent.length > 0) {
        assistantMessage.content = assistantContent
      }
      if (response.reasoning_content !== undefined) {
        assistantMessage.reasoning_content = response.reasoning_content
      }
      messages.push(assistantMessage)

      for (const call of calls) {
        const name = call.function.name
        if (name === 'search_items') {
          const args = AgentService.parseSearchArgs(call.function.arguments)
          const found = AgentService.executeSearch(args, item, pool)
          for (const match of found) {
            candidateMap.set(match.item.id, match.item)
            scoreMap.set(match.item.id, match.score)
            reasonMap.set(match.item.id, match.reason)
          }
          hasSearch = true
          const payload: ToolCandidate[] = []
          for (const match of found) {
            payload.push(AgentService.toToolCandidate(match))
          }
          messages.push({
            role: 'tool',
            tool_call_id: call.id,
            content: JSON.stringify({ candidates: payload })
          })
          steps.push(`调用工具 search_items（${AgentService.describeSearch(args)}），返回 ${found.length} 条候选`)
        } else if (name === 'finish') {
          if (!hasSearch) {
            messages.push({
              role: 'tool',
              tool_call_id: call.id,
              content: '{"error":"请先调用 search_items 检索候选"}'
            })
            steps.push('AI 提前尝试结束，已要求其先检索候选')
            continue
          }
          const finishArgs = AgentService.parseFinishArgs(call.function.arguments)
          if (finishArgs === undefined) {
            messages.push({
              role: 'tool',
              tool_call_id: call.id,
              content: '{"error":"finish 参数不是合法 JSON"}'
            })
            continue
          }
          finalResults = AgentService.resolveMatches(finishArgs.matches, candidateMap, scoreMap, reasonMap)
          summary = (finishArgs.summary ?? '').trim()
          finished = true
          messages.push({ role: 'tool', tool_call_id: call.id, content: '{"ok":true}' })
          steps.push(`调用工具 finish，选定 ${finalResults.length} 条匹配`)
        } else {
          messages.push({
            role: 'tool',
            tool_call_id: call.id,
            content: `{"error":"未知工具 ${name}"}`
          })
        }
      }

      if (finished) {
        break
      }
    }

    if (!finished) {
      throw new Error('Agent 在限定步数内未返回 finish')
    }
    if (summary.length === 0) {
      summary = finalResults.length > 0
        ? `AI 找到 ${finalResults.length} 条可能匹配。`
        : 'AI 暂未找到高置信匹配。'
    }
    return { results: finalResults, summary: summary }
  }

  private static executeSearch(args: SearchArgs, base: LostItem, pool: LostItem[]): MatchResult[] {
    const category = AgentService.pick(AgentService.trim(args.category), base.category)
    const color = AgentService.pick(AgentService.trim(args.color), base.color)
    const location = AgentService.pick(AgentService.trim(args.location), base.location)
    const keyword = AgentService.trim(args.keyword)
    const query: LostItem = {
      id: 'query',
      type: base.type,
      category: category,
      color: color,
      location: location,
      latitude: base.latitude,
      longitude: base.longitude,
      locatedAddress: base.locatedAddress,
      time: base.time,
      description: AgentService.buildSearchDescription(base, keyword),
      photoPath: base.photoPath,
      imageSummary: base.imageSummary,
      contact: '',
      status: 'open',
      createdAt: base.createdAt,
      mine: base.mine
    }

    const candidates = pool.filter(existing =>
      existing.status === 'open' && existing.type !== base.type && existing.id !== base.id)
    const results: MatchResult[] = FallbackMatcher.match(query, candidates)
    const seen = new Set<string>()
    for (const result of results) {
      seen.add(result.item.id)
    }
    for (const candidate of candidates) {
      if (results.length >= Constants.MAX_MATCH_RESULTS) {
        break
      }
      if (!seen.has(candidate.id)) {
        seen.add(candidate.id)
        results.push({
          item: candidate,
          score: 0,
          reason: '待 AI 评估的候选'
        })
      }
    }
    return results.slice(0, Constants.MAX_MATCH_RESULTS)
  }

  private static resolveMatches(matches: FinishMatchArgs[] | undefined,
    candidateMap: Map<string, LostItem>, scoreMap: Map<string, number>,
    reasonMap: Map<string, string>): MatchResult[] {
    const results: MatchResult[] = []
    if (matches === undefined) {
      return results
    }
    const seen = new Set<string>()
    for (const match of matches) {
      const id = match.id?.trim() ?? ''
      if (id.length === 0 || seen.has(id)) {
        continue
      }
      const candidate = candidateMap.get(id)
      if (candidate === undefined) {
        continue
      }
      const localScore = scoreMap.get(id) ?? 0
      const llmReason = (match.reason ?? '').trim()
      results.push({
        item: candidate,
        score: localScore > 0 ? localScore : 60,
        reason: llmReason.length > 0 ? llmReason : (reasonMap.get(id) ?? 'AI 语义匹配')
      })
      seen.add(id)
      if (results.length >= Constants.MAX_MATCH_RESULTS) {
        break
      }
    }
    return results
  }

  private static toToolCandidate(match: MatchResult): ToolCandidate {
    return {
      id: match.item.id,
      type: match.item.type,
      category: match.item.category,
      color: match.item.color,
      location: match.item.location,
      time: match.item.time,
      description: match.item.description,
      imageSummary: match.item.imageSummary,
      contact: match.item.contact,
      score: match.score,
      reason: match.reason
    }
  }

  private static buildSearchDescription(base: LostItem, keyword: string): string {
    const summary = base.imageSummary.trim()
    const baseText = summary.length > 0 ? `${base.description} ${summary}` : base.description
    return keyword.length > 0 ? `${baseText} ${keyword}` : baseText
  }

  private static buildMatchPrompt(item: LostItem): string {
    return `用户${item.type === 'lost' ? '丢失' : '捡到'}的物品：\n` +
      `类别：${item.category.length > 0 ? item.category : '未知'}\n` +
      `颜色：${item.color.length > 0 ? item.color : '未知'}\n` +
      `地点：${item.location.length > 0 ? item.location : '未知'}\n` +
      `大致位置：${item.locatedAddress.length > 0 ? item.locatedAddress : '未记录'}\n` +
      `时间：${item.time.length > 0 ? item.time : '未知'}\n` +
      `描述：${item.description}\n` +
      `识图摘要：${item.imageSummary.length > 0 ? item.imageSummary : '无'}\n` +
      '请先调用 search_items 检索候选，再调用 finish 返回最可能匹配的 id 列表和总结。'
  }

  private static parseIntentJson(content: string): IntentJson | undefined {
    const text = content.trim()
    if (text.length === 0) {
      return undefined
    }
    const start = text.indexOf('{')
    const end = text.lastIndexOf('}')
    if (start < 0 || end <= start) {
      return undefined
    }
    try {
      return JSON.parse(text.substring(start, end + 1)) as IntentJson
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'cannot parse intent json: %{public}s', String(err))
      return undefined
    }
  }

  private static parseSearchArgs(raw: string): SearchArgs {
    try {
      return JSON.parse(raw) as SearchArgs
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'cannot parse search args: %{public}s', String(err))
      return {}
    }
  }

  private static parseFinishArgs(raw: string): FinishArgs | undefined {
    try {
      return JSON.parse(raw) as FinishArgs
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'cannot parse finish args: %{public}s', String(err))
      return undefined
    }
  }

  private static describeSearch(args: SearchArgs): string {
    const parts: string[] = []
    const category = AgentService.trim(args.category)
    const color = AgentService.trim(args.color)
    const location = AgentService.trim(args.location)
    const keyword = AgentService.trim(args.keyword)
    if (category.length > 0) {
      parts.push(`类别=${category}`)
    }
    if (color.length > 0) {
      parts.push(`颜色=${color}`)
    }
    if (location.length > 0) {
      parts.push(`地点=${location}`)
    }
    if (keyword.length > 0) {
      parts.push(`关键词=${keyword}`)
    }
    return parts.length > 0 ? parts.join('，') : '不限条件'
  }

  private static categoryQuestion(type: string): string {
    return `你${type === 'lost' ? '丢' : '捡到'}的是什么物品？补充一下物品名称，匹配会更准。`
  }

  private static locationQuestion(type: string): string {
    return `是在哪里${type === 'lost' ? '丢' : '捡到'}的？告诉我地点，我帮你缩小范围。`
  }

  private static searchTool(): ToolDef {
    return {
      type: 'function',
      function: {
        name: 'search_items',
        description: '在本地失物招领库中按条件检索候选物品，返回候选列表和本地相似度得分。',
        parameters: {
          type: 'object',
          properties: {
            category: { type: 'string', description: '物品类别，例如 雨伞、证件、钥匙、电子产品' },
            color: { type: 'string', description: '颜色，例如 黑色、蓝色' },
            location: { type: 'string', description: '地点，例如 图书馆、食堂' },
            keyword: { type: 'string', description: '描述中的其他关键词' }
          }
        }
      }
    }
  }

  private static finishTool(): ToolDef {
    return {
      type: 'function',
      function: {
        name: 'finish',
        description: '返回最终匹配结果，matches 只能使用 search_items 返回过的候选 id。',
        parameters: {
          type: 'object',
          properties: {
            matches: {
              type: 'array',
              items: {
                type: 'object',
                properties: {
                  id: { type: 'string', description: '候选物品 id' },
                  reason: { type: 'string', description: '匹配理由，简短中文' }
                },
                required: ['id']
              }
            },
            summary: { type: 'string', description: '给用户的简短总结' }
          },
          required: ['matches', 'summary']
        }
      }
    }
  }

  private static pick(primary: string, fallback: string): string {
    return primary.trim().length > 0 ? primary : fallback
  }

  private static trim(value: string | undefined): string {
    return value === undefined ? '' : value.trim()
  }
}

interface MatchToolResult {
  results: MatchResult[]
  summary: string
}
