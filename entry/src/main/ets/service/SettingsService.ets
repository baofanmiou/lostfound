import { preferences } from '@kit.ArkData'
import { common } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Constants } from '../common/Constants'

const DOMAIN = 0x0000
const TAG = 'SettingsService'
const PREF_NAME = 'lostfound_settings'
const KEY_API = 'llmApiKey'
const KEY_ENDPOINT = 'llmEndpoint'
const KEY_MODEL = 'llmModel'

export class SettingsService {
  private static prefs: preferences.Preferences | undefined = undefined
  private static initPromise: Promise<void> | undefined = undefined

  static init(context: common.Context): Promise<void> {
    if (SettingsService.initPromise !== undefined) {
      return SettingsService.initPromise
    }
    SettingsService.initPromise = SettingsService.load(context)
    return SettingsService.initPromise
  }

  private static async load(context: common.Context): Promise<void> {
    let apiKey = ''
    let endpoint = Constants.LLM_ENDPOINT
    let model = Constants.LLM_MODEL
    try {
      SettingsService.prefs = await preferences.getPreferences(context, PREF_NAME)
      apiKey = await SettingsService.prefs.get(KEY_API, '') as string
      endpoint = await SettingsService.prefs.get(KEY_ENDPOINT, Constants.LLM_ENDPOINT) as string
      model = await SettingsService.prefs.get(KEY_MODEL, Constants.LLM_MODEL) as string
      if (endpoint.trim().length === 0) {
        endpoint = Constants.LLM_ENDPOINT
      }
      if (model.trim().length === 0) {
        model = Constants.LLM_MODEL
      }
      if (model === 'deepseek-chat' || model === 'deepseek-reasoner') {
        model = Constants.LLM_MODEL
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'load settings failed: %{public}s', JSON.stringify(err))
    }
    AppStorage.setOrCreate<string>('llmApiKey', apiKey)
    AppStorage.setOrCreate<string>('llmEndpoint', endpoint)
    AppStorage.setOrCreate<string>('llmModel', model)
  }

  static getApiKey(): string {
    return AppStorage.get<string>('llmApiKey') ?? ''
  }

  static getEndpoint(): string {
    const endpoint = AppStorage.get<string>('llmEndpoint') ?? ''
    return endpoint.trim().length > 0 ? endpoint : Constants.LLM_ENDPOINT
  }

  static getModel(): string {
    const model = AppStorage.get<string>('llmModel') ?? ''
    return model.trim().length > 0 ? model : Constants.LLM_MODEL
  }

  static hasApiKey(): boolean {
    return SettingsService.getApiKey().trim().length > 0
  }

  static async save(apiKey: string, endpoint: string, model: string): Promise<void> {
    const key = apiKey.trim()
    const ep = endpoint.trim().length > 0 ? endpoint.trim() : Constants.LLM_ENDPOINT
    const md = model.trim().length > 0 ? model.trim() : Constants.LLM_MODEL
    AppStorage.setOrCreate<string>('llmApiKey', key)
    AppStorage.setOrCreate<string>('llmEndpoint', ep)
    AppStorage.setOrCreate<string>('llmModel', md)
    if (SettingsService.prefs !== undefined) {
      try {
        await SettingsService.prefs.put(KEY_API, key)
        await SettingsService.prefs.put(KEY_ENDPOINT, ep)
        await SettingsService.prefs.put(KEY_MODEL, md)
        await SettingsService.prefs.flush()
      } catch (err) {
        hilog.error(DOMAIN, TAG, 'save settings failed: %{public}s', String(err))
        throw new Error(`保存设置失败: ${String(err)}`)
      }
    }
  }
}
