export class Constants {
  // 留空时直接走本地降级匹配
  static readonly LLM_API_KEY: string = ''
  static readonly LLM_ENDPOINT: string = 'https://api.deepseek.com/chat/completions'
  static readonly LLM_MODEL: string = 'deepseek-chat'
  static readonly LLM_TIMEOUT_MS: number = 8000

  static readonly APP_NAME: string = '寻物'
  static readonly MAX_MATCH_RESULTS: number = 10
}