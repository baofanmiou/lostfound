import { common } from '@kit.AbilityKit'
import { ToastUtil } from '../common/ToastUtil'
import { SettingsService } from '../service/SettingsService'
import { LlmClient } from '../agent/LlmClient'
import { Constants } from '../common/Constants'

@Entry
@Component
struct Settings {
  @State apiKey: string = ''
  @State endpoint: string = ''
  @State model: string = ''
  @State status: string = ''
  @State errorMsg: string = ''
  @State loading: boolean = true
  @State testing: boolean = false
  @State showAdvanced: boolean = false
  @State showNotes: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    await SettingsService.init(context)
    this.apiKey = SettingsService.getApiKey()
    this.endpoint = SettingsService.getEndpoint()
    this.model = SettingsService.getModel()
    this.status = SettingsService.hasApiKey() ? '当前模式：AI 匹配' : '当前模式：本地规则匹配'
    this.loading = false
  }

  private async save(): Promise<void> {
    if (this.loading || this.testing) {
      return
    }
    this.errorMsg = ''
    try {
      await SettingsService.save(this.apiKey, this.endpoint, this.model)
      this.endpoint = SettingsService.getEndpoint()
      this.model = SettingsService.getModel()
      this.status = SettingsService.hasApiKey() ? '当前模式：AI 匹配' : '当前模式：本地规则匹配'
      ToastUtil.show(this.getUIContext(), '已保存')
    } catch (err) {
      this.errorMsg = `保存失败：${String(err)}`
    }
  }

  private async test(): Promise<void> {
    if (this.testing || this.loading) {
      return
    }
    if (this.apiKey.trim().length === 0) {
      ToastUtil.show(this.getUIContext(), '请先填写 API Key')
      return
    }
    this.testing = true
    this.errorMsg = ''
    try {
      await SettingsService.save(this.apiKey, this.endpoint, this.model)
      const reply = await LlmClient.testConnection()
      this.status = `连接成功：${reply}`
      ToastUtil.show(this.getUIContext(), '连接成功')
    } catch (err) {
      this.status = '连接失败，请检查 API Key、接口地址和网络。'
      this.errorMsg = `连接失败：${String(err)}`
      ToastUtil.show(this.getUIContext(), '连接失败')
    } finally {
      this.testing = false
    }
  }

  private hasKey(): boolean {
    return this.apiKey.trim().length > 0
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Row({ space: 2 }) {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize($r('app.float.icon_md'))
            .fontColor([$r('app.color.brand')])
          Text('返回')
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.brand'))
        }
        .width('100%')
        .height('100%')
        .onClick(() => {
          this.getUIContext().getRouter().back()
        })

        Text('设置')
          .fontSize($r('app.float.font_page_title'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })

      if (this.loading) {
        Column({ space: 8 }) {
          LoadingProgress()
            .width(32)
            .height(32)
            .color($r('app.color.brand'))
          Text('正在读取设置…')
            .fontSize($r('app.float.font_caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Row({ space: 8 }) {
              Text('AI')
                .fontSize($r('app.float.font_micro'))
                .fontWeight(FontWeight.Medium)
                .fontColor(this.hasKey() ? $r('app.color.ai') : $r('app.color.warning'))
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .backgroundColor(this.hasKey() ? $r('app.color.ai_soft') : $r('app.color.warning_soft'))
                .borderRadius($r('app.float.radius_pill'))
              Text(this.hasKey() ? 'AI 模式' : '本地规则模式')
                .fontSize($r('app.float.font_caption'))
                .fontColor(this.hasKey() ? $r('app.color.ai') : $r('app.color.warning'))
                .layoutWeight(1)
            }
            .width('100%')
            .padding({ left: 10, right: 10, top: 8, bottom: 8 })
            .backgroundColor(this.hasKey() ? $r('app.color.ai_soft') : $r('app.color.warning_soft'))
            .borderRadius($r('app.float.radius_button'))

            Column({ space: 12 }) {
              Row({ space: 6 }) {
                SymbolGlyph($r('sys.symbol.lock'))
                  .fontSize($r('app.float.font_body'))
                  .fontColor([$r('app.color.text_secondary')])
                Text('API Key')
                  .fontSize($r('app.float.font_body'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
              }
              .width('100%')

              TextInput({
                placeholder: 'sk-...',
                text: this.apiKey
              })
                .type(InputType.Password)
                .width('100%')
                .height(44)
                .padding({ left: 12, right: 12 })
                .backgroundColor($r('app.color.surface_alt'))
                .borderRadius($r('app.float.radius_button'))
                .onChange((value: string) => {
                  this.apiKey = value
                })

              Text('仅保存在本机，不会写入源码或提交到代码仓库。')
                .fontSize($r('app.float.font_micro'))
                .fontColor($r('app.color.text_tertiary'))
                .width('100%')

              Row({ space: 10 }) {
                Button('保存')
                  .layoutWeight(1)
                  .height(44)
                  .fontSize($r('app.float.font_body'))
                  .fontColor($r('app.color.text_primary'))
                  .backgroundColor($r('app.color.surface'))
                  .borderRadius($r('app.float.radius_button'))
                  .border({ width: 1, color: $r('app.color.border') })
                  .enabled(!this.testing)
                  .onClick(() => {
                    this.save()
                  })
                Button(this.testing ? '测试中…' : '测试连接')
                  .layoutWeight(1)
                  .height(44)
                  .fontSize($r('app.float.font_body'))
                  .fontColor($r('app.color.white'))
                  .backgroundColor($r('app.color.brand'))
                  .borderRadius($r('app.float.radius_button'))
                  .enabled(!this.testing)
                  .onClick(() => {
                    this.test()
                  })
              }
              .width('100%')

              if (this.testing) {
                Row({ space: 8 }) {
                  LoadingProgress()
                    .width(20)
                    .height(20)
                    .color($r('app.color.brand'))
                  Text('正在测试连接…')
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.text_secondary'))
                }
                .width('100%')
              }

              if (this.status.startsWith('连接')) {
                Text(this.status)
                  .fontSize($r('app.float.font_caption'))
                  .fontColor(this.status.startsWith('连接成功') ? $r('app.color.found') : $r('app.color.danger'))
                  .padding(10)
                  .backgroundColor(this.status.startsWith('连接成功') ? $r('app.color.found_soft') : $r('app.color.danger_soft'))
                  .borderRadius($r('app.float.radius_button'))
                  .width('100%')
              }

              if (this.errorMsg.length > 0) {
                Text(this.errorMsg)
                  .fontSize($r('app.float.font_caption'))
                  .fontColor($r('app.color.danger'))
                  .padding(10)
                  .backgroundColor($r('app.color.danger_soft'))
                  .borderRadius($r('app.float.radius_button'))
                  .width('100%')
              }
            }
            .width('100%')
            .padding($r('app.float.card_padding'))
            .backgroundColor($r('app.color.surface'))
            .borderRadius($r('app.float.radius_card'))
            .border({ width: 1, color: $r('app.color.border') })

            Column({ space: 10 }) {
              Row() {
                Text('高级设置')
                  .fontSize($r('app.float.font_body'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                Text('接口地址、模型名称')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_tertiary'))
                  .margin({ left: 8 })
                Blank()
                SymbolGlyph(this.showAdvanced ? $r('sys.symbol.chevron_down') : $r('sys.symbol.chevron_right'))
                  .fontSize($r('app.float.font_body'))
                  .fontColor([$r('app.color.text_tertiary')])
              }
              .width('100%')
              .onClick(() => {
                this.showAdvanced = !this.showAdvanced
              })

              if (this.showAdvanced) {
                Text('接口地址')
                  .fontSize($r('app.float.font_caption'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                TextInput({
                  placeholder: Constants.LLM_ENDPOINT,
                  text: this.endpoint
                })
                  .width('100%')
                  .height(44)
                  .padding({ left: 12, right: 12 })
                  .backgroundColor($r('app.color.surface_alt'))
                  .borderRadius($r('app.float.radius_button'))
                  .onChange((value: string) => {
                    this.endpoint = value
                  })

                Text('模型名称')
                  .fontSize($r('app.float.font_caption'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                TextInput({
                  placeholder: Constants.LLM_MODEL,
                  text: this.model
                })
                  .width('100%')
                  .height(44)
                  .padding({ left: 12, right: 12 })
                  .backgroundColor($r('app.color.surface_alt'))
                  .borderRadius($r('app.float.radius_button'))
                  .onChange((value: string) => {
                    this.model = value
                  })
              }
            }
            .width('100%')
            .padding($r('app.float.card_padding'))
            .backgroundColor($r('app.color.surface'))
            .borderRadius($r('app.float.radius_card'))
            .border({ width: 1, color: $r('app.color.border') })

            Column({ space: 10 }) {
              Row() {
                Text('说明')
                  .fontSize($r('app.float.font_body'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                Blank()
                SymbolGlyph(this.showNotes ? $r('sys.symbol.chevron_down') : $r('sys.symbol.chevron_right'))
                  .fontSize($r('app.float.font_body'))
                  .fontColor([$r('app.color.text_tertiary')])
              }
              .width('100%')
              .onClick(() => {
                this.showNotes = !this.showNotes
              })

              if (this.showNotes) {
                Text('1. API Key 仅保存在本机偏好设置中，不会写入源码或提交到代码仓库。')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                Text('2. 留空 API Key 时，应用会使用本地规则进行意图识别和匹配。')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                Text('3. 接口需兼容 OpenAI Chat Completions，并支持 tools/function calling；识图需要支持图片输入的模型，默认使用 deepseek-flash。')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                Text('4. 测试连接会真实调用一次模型接口，可能产生少量费用。')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                Text('5. 如果模型不支持识图，应用会自动改用文字匹配；旧的 deepseek-chat 已停用，请使用 deepseek-flash。')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
              }
            }
            .width('100%')
            .padding($r('app.float.card_padding'))
            .backgroundColor($r('app.color.surface'))
            .borderRadius($r('app.float.radius_card'))
            .border({ width: 1, color: $r('app.color.border') })

            Text('设置仅影响本机的 AI 匹配，不会改变已发布的信息。')
              .fontSize($r('app.float.font_micro'))
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 4, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }
}
