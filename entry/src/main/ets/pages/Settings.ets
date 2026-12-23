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

  build() {
    Column() {
      Row() {
        Button('返回')
          .fontSize(14)
          .fontColor('#333333')
          .backgroundColor(Color.White)
          .height(36)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            this.getUIContext().getRouter().back()
          })
        Blank()
        Text('设置')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
        Blank()
        Blank()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      if (this.loading) {
        Column({ space: 8 }) {
          LoadingProgress()
            .width(32)
            .height(32)
          Text('正在读取设置…')
            .fontSize(13)
            .fontColor(Color.Gray)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Text('AI 匹配配置')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .width('100%')

            Text('API Key')
              .fontSize(14)
              .width('100%')
            TextInput({
              placeholder: 'sk-...',
              text: this.apiKey
            })
              .type(InputType.Password)
              .width('100%')
              .onChange((value: string) => {
                this.apiKey = value
              })

            Text('接口地址')
              .fontSize(14)
              .width('100%')
            TextInput({
              placeholder: Constants.LLM_ENDPOINT,
              text: this.endpoint
            })
              .width('100%')
              .onChange((value: string) => {
                this.endpoint = value
              })

            Text('模型名称')
              .fontSize(14)
              .width('100%')
            TextInput({
              placeholder: Constants.LLM_MODEL,
              text: this.model
            })
              .width('100%')
              .onChange((value: string) => {
                this.model = value
              })

            Row({ space: 10 }) {
              Button('保存')
                .layoutWeight(1)
                .enabled(!this.testing)
                .onClick(() => {
                  this.save()
                })
              Button('测试连接')
                .layoutWeight(1)
                .enabled(!this.testing)
                .onClick(() => {
                  this.test()
                })
            }
            .width('100%')

            if (this.testing) {
              Row({ space: 8 }) {
                LoadingProgress()
                  .width(22)
                  .height(22)
                Text('正在测试连接…')
                  .fontSize(13)
                  .fontColor(Color.Gray)
              }
              .width('100%')
            }

            if (this.status.length > 0) {
              Text(this.status)
                .fontSize(13)
                .fontColor('#007DFF')
                .width('100%')
            }

            if (this.errorMsg.length > 0) {
              Text(this.errorMsg)
                .fontSize(13)
                .fontColor(Color.Red)
                .width('100%')
            }

            Column({ space: 8 }) {
              Text('说明')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .width('100%')
              Text('1. API Key 仅保存在本机偏好设置中，不会写入源码或提交到代码仓库。')
                .fontSize(12)
                .fontColor(Color.Gray)
                .width('100%')
              Text('2. 留空 API Key 时，应用会使用本地规则进行意图识别和匹配。')
                .fontSize(12)
                .fontColor(Color.Gray)
                .width('100%')
              Text('3. 接口需兼容 OpenAI Chat Completions，并支持 tools/function calling；识图需要支持图片输入的模型，默认使用 deepseek-flash。')
                .fontSize(12)
                .fontColor(Color.Gray)
                .width('100%')
              Text('4. 测试连接会真实调用一次模型接口，可能产生少量费用。')
                .fontSize(12)
                .fontColor(Color.Gray)
                .width('100%')
              Text('5. 如果模型不支持识图，应用会自动改用文字匹配；旧的 deepseek-chat 已停用，请使用 deepseek-flash。')
                .fontSize(12)
                .fontColor(Color.Gray)
                .width('100%')
            }
            .width('100%')
            .padding(12)
            .backgroundColor(Color.White)
            .borderRadius(10)
          }
          .width('100%')
          .padding({ left: 20, right: 20, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
