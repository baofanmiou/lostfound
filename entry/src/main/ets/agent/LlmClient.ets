import { http } from '@kit.NetworkKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { ChatMessage, ToolDef } from './AgentTypes'
import { SettingsService } from '../service/SettingsService'
import { Constants } from '../common/Constants'

const DOMAIN = 0x0000
const TAG = 'LlmClient'

interface ChatRequest {
  model: string
  messages: ChatMessage[]
  temperature: number
  tools?: ToolDef[]
}

interface ChatChoice {
  message?: ChatMessage
}

interface ResponseError {
  message?: string
}

interface ChatResponse {
  choices?: ChatChoice[]
  error?: ResponseError
}

export class LlmClient {
  static async chat(messages: ChatMessage[], tools?: ToolDef[]): Promise<ChatMessage> {
    const apiKey = SettingsService.getApiKey().trim()
    if (apiKey.length === 0) {
      throw new Error('未配置 API Key')
    }
    const request: ChatRequest = {
      model: SettingsService.getModel(),
      messages: messages,
      temperature: 0.2
    }
    if (tools !== undefined) {
      request.tools = tools
    }

    let httpRequest: http.HttpRequest | undefined = undefined
    try {
      httpRequest = http.createHttp()
      const response: http.HttpResponse = await httpRequest.request(SettingsService.getEndpoint(), {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': `Bearer ${apiKey}`
        },
        extraData: JSON.stringify(request),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: Constants.LLM_TIMEOUT_MS,
        readTimeout: Constants.LLM_TIMEOUT_MS
      })

      const body: string = typeof response.result === 'string' ? response.result : JSON.stringify(response.result)
      if (response.responseCode !== 200) {
        throw new Error(`HTTP ${response.responseCode}: ${LlmClient.preview(body)}`)
      }
      const data = JSON.parse(body) as ChatResponse
      if (data.error !== undefined && data.error.message !== undefined) {
        throw new Error(data.error.message)
      }
      const message = data.choices?.[0]?.message
      if (message === undefined) {
        throw new Error('LLM 响应中没有 message')
      }
      return message
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'chat failed: %{public}s', String(err))
      throw new Error(String(err))
    } finally {
      if (httpRequest !== undefined) {
        httpRequest.destroy()
      }
    }
  }

  static async testConnection(): Promise<string> {
    const message = await LlmClient.chat([
      { role: 'user', content: '请只回复“连接正常”四个字。' }
    ])
    const content = LlmClient.messageText(message).trim()
    return content.length > 0 ? content : '连接成功'
  }

  static messageText(message: ChatMessage): string {
    const content = message.content
    if (content === undefined) {
      return ''
    }
    if (typeof content === 'string') {
      return content
    }
    let text = ''
    for (const part of content) {
      if (part.type === 'text' && part.text !== undefined) {
        text += part.text
      }
    }
    return text
  }

  private static preview(text: string): string {
    return text.length > 200 ? `${text.substring(0, 200)}...` : text
  }
}
