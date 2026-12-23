import { common } from '@kit.AbilityKit'
import { ToastUtil } from '../common/ToastUtil'
import { ItemStore } from '../data/ItemStore'
import { SettingsService } from '../service/SettingsService'
import { PhotoService } from '../service/PhotoService'
import { AgentService } from '../agent/AgentService'

@Entry
@Component
struct Publish {
  @State inputText: string = ''
  @State contact: string = ''
  @State loading: boolean = false
  @State errorMsg: string = ''
  @State question: string = ''
  @State followUp: string = ''
  @State asking: boolean = false
  @State aiEnabled: boolean = false
  @State photoPath: string = ''
  @State pickingPhoto: boolean = false
  private originalText: string = ''
  private originalContact: string = ''
  private askField: string = ''
  private published: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  aboutToDisappear(): void {
    if (!this.published && !this.loading && this.photoPath.length > 0) {
      PhotoService.delete(this.photoPath)
    }
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    await ItemStore.init(context)
    await SettingsService.init(context)
    this.aiEnabled = SettingsService.hasApiKey()
  }

  private async onSubmit(): Promise<void> {
    if (this.loading) {
      return
    }
    if (this.inputText.trim().length === 0) {
      ToastUtil.show(this.getUIContext(), '请先描述一下物品')
      return
    }
    this.originalText = this.inputText.trim()
    this.originalContact = this.contact.trim()
    this.asking = false
    this.question = ''
    this.followUp = ''
    await this.runAgent(this.originalText, this.originalContact, true, this.photoPath)
  }

  private async onContinue(): Promise<void> {
    if (this.loading) {
      return
    }
    const answer = this.followUp.trim()
    this.asking = false
    if (answer.length === 0) {
      await this.runAgent(this.originalText, this.originalContact, false, this.photoPath)
      return
    }
    this.originalText = `${this.originalText}，${answer}`
    await this.runAgent(this.originalText, this.originalContact, false, this.photoPath)
  }

  private async onSkip(): Promise<void> {
    if (this.loading) {
      return
    }
    this.asking = false
    await this.runAgent(this.originalText, this.originalContact, false, this.photoPath)
  }

  private async runAgent(text: string, contact: string, allowAsk: boolean,
    photoPath: string): Promise<void> {
    this.loading = true
    this.errorMsg = ''
    try {
      const outcome = await AgentService.publish(text, contact, allowAsk, photoPath)
      if (outcome.status === 'need_info') {
        this.question = outcome.question ?? ''
        this.askField = outcome.field ?? ''
        this.followUp = ''
        this.asking = true
        return
      }
      if (outcome.item === undefined) {
        this.errorMsg = '发布失败，请稍后重试'
        return
      }
      this.published = true
      await this.getUIContext().getRouter().replaceUrl({
        url: 'pages/Detail',
        params: {
          itemId: outcome.item.id,
          results: outcome.results ?? [],
          summary: outcome.summary ?? '',
          steps: outcome.steps ?? [],
          source: outcome.source ?? 'local'
        }
      })
    } catch (err) {
      this.errorMsg = `发布失败：${String(err)}`
    } finally {
      this.loading = false
    }
  }

  private async pickPhoto(): Promise<void> {
    if (this.pickingPhoto || this.loading) {
      return
    }
    this.pickingPhoto = true
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      const path = await PhotoService.pickAndSave(context)
      if (path.length > 0) {
        const oldPath = this.photoPath
        this.photoPath = path
        if (oldPath.length > 0 && oldPath !== path) {
          PhotoService.delete(oldPath)
        }
      }
    } catch (err) {
      ToastUtil.show(this.getUIContext(), '选择照片失败，请重试')
    } finally {
      this.pickingPhoto = false
    }
  }

  private removePhoto(): void {
    if (this.photoPath.length > 0) {
      PhotoService.delete(this.photoPath)
      this.photoPath = ''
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
        Text('发布寻物 / 招领')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
        Blank()
        Blank()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      Scroll() {
        Column({ space: 14 }) {
          Text('一句话描述')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .width('100%')

          TextArea({
            placeholder: '如：昨天在图书馆丢了一把黑色雨伞',
            text: this.inputText
          })
            .height(130)
            .width('100%')
            .onChange((value: string) => {
              this.inputText = value
            })

          Text('照片（选填）')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .width('100%')

          if (this.photoPath.length > 0) {
            Image(PhotoService.toImageUri(this.photoPath))
              .width('100%')
              .height(180)
              .objectFit(ImageFit.Cover)
              .borderRadius(10)
            Row({ space: 10 }) {
              Button('更换照片')
                .layoutWeight(1)
                .enabled(!this.pickingPhoto && !this.loading)
                .onClick(() => {
                  this.pickPhoto()
                })
              Button('移除照片')
                .layoutWeight(1)
                .enabled(!this.pickingPhoto && !this.loading)
                .onClick(() => {
                  this.removePhoto()
                })
            }
            .width('100%')
          } else {
            Button(this.pickingPhoto ? '正在选择…' : '选择照片')
              .width('100%')
              .enabled(!this.pickingPhoto && !this.loading)
              .onClick(() => {
                this.pickPhoto()
              })
          }

          if (!this.aiEnabled) {
            Text('当前未配置 API Key，将使用本地规则匹配；照片会正常保存但不进行识图。可在“设置”中配置后使用 AI 匹配。')
              .fontSize(12)
              .fontColor('#C77700')
              .width('100%')
          } else if (this.photoPath.length > 0) {
            Text('AI 会结合照片和文字识别物品，再进行匹配。')
              .fontSize(12)
              .fontColor('#007DFF')
              .width('100%')
          }

          Text('联系方式（选填）')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .width('100%')

          TextInput({
            placeholder: '如：138****1234 / 图书馆服务台',
            text: this.contact
          })
            .width('100%')
            .onChange((value: string) => {
              this.contact = value
            })

          if (this.asking) {
            Column({ space: 10 }) {
              Text(this.question)
                .fontSize(15)
                .width('100%')
              TextInput({
                placeholder: this.askField === 'location' ? '如：图书馆' : '如：雨伞',
                text: this.followUp
              })
                .width('100%')
                .onChange((value: string) => {
                  this.followUp = value
                })
              Row({ space: 10 }) {
                Button('跳过')
                  .layoutWeight(1)
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.onSkip()
                  })
                Button('继续')
                  .layoutWeight(1)
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.onContinue()
                  })
              }
              .width('100%')
            }
            .width('100%')
            .padding(14)
            .backgroundColor(Color.White)
            .borderRadius(12)
          } else {
            Button(this.loading ? 'AI 正在分析…' : '发布并匹配')
              .width('100%')
              .enabled(!this.loading)
              .onClick(() => {
                this.onSubmit()
              })
          }

          if (this.loading) {
            Row({ space: 8 }) {
              LoadingProgress()
                .width(22)
                .height(22)
              Text('AI 正在识别图片/意图并检索候选…')
                .fontSize(13)
                .fontColor(Color.Gray)
            }
            .width('100%')
          }

          if (this.errorMsg.length > 0) {
            Text(this.errorMsg)
              .fontSize(13)
              .fontColor(Color.Red)
              .width('100%')
          }

          Text('发布后会自动进入匹配详情；发布前可能追问缺失的类别或地点。照片和文字会一起用于 AI 匹配。')
            .fontSize(12)
            .fontColor(Color.Gray)
            .width('100%')
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
