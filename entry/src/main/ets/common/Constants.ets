export class Constants {
  // API Key 不写入源码，由设置页在运行时写入本地偏好设置。
  static readonly LLM_ENDPOINT: string = 'https://api.deepseek.com/chat/completions'
  static readonly LLM_MODEL: string = 'deepseek-chat'
  static readonly LLM_TIMEOUT_MS: number = 15000

  static readonly APP_NAME: string = '寻物'
  static readonly BUNDLE_NAME: string = 'com.baofanmiou.lostfound'
  static readonly ENTRY_ABILITY: string = 'EntryAbility'
  static readonly MAX_MATCH_RESULTS: number = 10
  static readonly MAX_AGENT_STEPS: number = 4
}
