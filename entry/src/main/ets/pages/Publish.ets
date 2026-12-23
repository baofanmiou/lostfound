import { common } from '@kit.AbilityKit'
import { ToastUtil } from '../common/ToastUtil'
import { ItemStore } from '../data/ItemStore'
import { SettingsService } from '../service/SettingsService'
import { PhotoService } from '../service/PhotoService'
import { AgentService } from '../agent/AgentService'

interface PublishParams {
  itemId?: string
}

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
  private editingId: string = ''
  private originalPhotoPath: string = ''
  private saved: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  aboutToDisappear(): void {
    if (this.saved || this.loading) {
      return
    }
    if (this.editingId.length > 0) {
      if (this.photoPath.length > 0 && this.photoPath !== this.originalPhotoPath) {
        PhotoService.delete(this.photoPath)
      }
      return
    }
    if (this.photoPath.length > 0) {
      PhotoService.delete(this.photoPath)
    }
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    await ItemStore.init(context)
    await SettingsService.init(context)
    this.aiEnabled = SettingsService.hasApiKey()
    const params = this.getUIContext().getRouter().getParams() as PublishParams
    if (params !== undefined && params.itemId !== undefined) {
      const item = ItemStore.getById(params.itemId)
      if (item === undefined) {
        this.errorMsg = '要编辑的条目不存在'
        return
      }
      this.editingId = item.id
      this.originalPhotoPath = item.photoPath
      this.photoPath = item.photoPath
      this.inputText = item.description
      this.contact = item.contact
    }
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
      const outcome = this.editingId.length > 0
        ? await AgentService.edit(this.editingId, text, contact, allowAsk, photoPath)
        : await AgentService.publish(text, contact, allowAsk, photoPath)
      if (outcome.status === 'need_info') {
        this.question = outcome.question ?? ''
        this.askField = outcome.field ?? ''
        this.followUp = ''
        this.asking = true
        return
      }
      if (outcome.item === undefined) {
        this.errorMsg = '操作失败，请稍后重试'
        return
      }
      if (this.editingId.length > 0 && this.originalPhotoPath.length > 0 &&
        this.originalPhotoPath !== photoPath) {
        PhotoService.delete(this.originalPhotoPath)
      }
      this.saved = true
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
      this.errorMsg = `操作失败：${String(err)}`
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
          if (this.editingId.length === 0 || oldPath !== this.originalPhotoPath) {
            PhotoService.delete(oldPath)
          }
        }
      }
    } catch (err) {
      ToastUtil.show(this.getUIContext(), '选择照片失败，请重试')
    } finally {
      this.pickingPhoto = false
    }
  }

  private removePhoto(): void {
    if (this.photoPath.length === 0 || this.loading || this.pickingPhoto) {
      return
    }
    if (this.editingId.length > 0 && this.photoPath === this.originalPhotoPath) {
      this.photoPath = ''
      return
    }
    PhotoService.delete(this.photoPath)
    this.photoPath = ''
  }

  @Builder
  CardTitle(label: string, hint: string) {
    Column({ space: 2 }) {
      Text(label)
        .fontSize($r('app.float.font_body'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
      if (hint.length > 0) {
        Text(hint)
          .fontSize($r('app.float.font_micro'))
          .fontColor($r('app.color.text_tertiary'))
          .width('100%')
      }
    }
    .width('100%')
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Row({ space: 2 }) {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize($r('app.float.icon_md'))
            .fontColor([$r('app.color.brand')])
          Text(this.editingId.length > 0 ? '取消' : '返回')
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.brand'))
        }
        .width('100%')
        .height('100%')
        .onClick(() => {
          this.getUIContext().getRouter().back()
        })

        Text(this.editingId.length > 0 ? '编辑发布' : '发布')
          .fontSize($r('app.float.font_page_title'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })

      Scroll() {
        Column({ space: 14 }) {
          Row({ space: 8 }) {
            Text('AI')
              .fontSize($r('app.float.font_micro'))
              .fontWeight(FontWeight.Medium)
              .fontColor(this.aiEnabled ? $r('app.color.ai') : $r('app.color.warning'))
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(this.aiEnabled ? $r('app.color.ai_soft') : $r('app.color.warning_soft'))
              .borderRadius($r('app.float.radius_pill'))
            Text(this.aiEnabled ? '识图已开启，图片和文字会一起参与匹配' : '本地匹配模式，照片不会参与识图')
              .fontSize($r('app.float.font_caption'))
              .fontColor(this.aiEnabled ? $r('app.color.ai') : $r('app.color.warning'))
              .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: 10, right: 10, top: 8, bottom: 8 })
          .backgroundColor(this.aiEnabled ? $r('app.color.ai_soft') : $r('app.color.warning_soft'))
          .borderRadius($r('app.float.radius_button'))

          Column({ space: 10 }) {
            this.CardTitle('一句话描述', '写清物品、地点和时间，匹配会更准')
            TextArea({
              placeholder: '如：昨天在图书馆丢了一把黑色雨伞',
              text: this.inputText
            })
              .height(130)
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.surface_alt'))
              .borderRadius($r('app.float.radius_button'))
              .onChange((value: string) => {
                this.inputText = value
              })
          }
          .width('100%')
          .padding($r('app.float.card_padding'))
          .backgroundColor($r('app.color.surface'))
          .borderRadius($r('app.float.radius_card'))
          .border({ width: 1, color: $r('app.color.border') })

          Column({ space: 10 }) {
            this.CardTitle('照片（选填）', 'AI 会结合照片识别物品类别和颜色')
            if (this.photoPath.length > 0) {
              Image(PhotoService.toImageUri(this.photoPath))
                .width('100%')
                .height(180)
                .objectFit(ImageFit.Cover)
                .borderRadius($r('app.float.radius_image'))
              Row({ space: 18 }) {
                Row({ space: 4 }) {
                  SymbolGlyph($r('sys.symbol.camera'))
                    .fontSize($r('app.float.font_body'))
                    .fontColor([$r('app.color.brand')])
                  Text('更换照片')
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.brand'))
                }
                .onClick(() => {
                  this.pickPhoto()
                })

                Row({ space: 4 }) {
                  SymbolGlyph($r('sys.symbol.trash'))
                    .fontSize($r('app.float.font_body'))
                    .fontColor([$r('app.color.danger')])
                  Text('移除')
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.danger'))
                }
                .onClick(() => {
                  this.removePhoto()
                })
                Blank()
              }
              .width('100%')
            } else {
              Column({ space: 6 }) {
                SymbolGlyph($r('sys.symbol.camera'))
                  .fontSize(28)
                  .fontColor([$r('app.color.brand')])
                Text(this.pickingPhoto ? '正在选择…' : '添加照片')
                  .fontSize($r('app.float.font_body'))
                  .fontColor($r('app.color.brand'))
                Text('从系统相册选择一张图片')
                  .fontSize($r('app.float.font_micro'))
                  .fontColor($r('app.color.text_tertiary'))
              }
              .width('100%')
              .height(120)
              .justifyContent(FlexAlign.Center)
              .backgroundColor($r('app.color.surface_alt'))
              .border({ width: 1, color: $r('app.color.border'), style: BorderStyle.Dashed })
              .borderRadius($r('app.float.radius_image'))
              .onClick(() => {
                this.pickPhoto()
              })
            }
          }
          .width('100%')
          .padding($r('app.float.card_padding'))
          .backgroundColor($r('app.color.surface'))
          .borderRadius($r('app.float.radius_card'))
          .border({ width: 1, color: $r('app.color.border') })

          Column({ space: 10 }) {
            this.CardTitle('联系方式（选填）', '方便对方联系你，也可以在详情里看到')
            TextInput({
              placeholder: '如：138****1234 / 图书馆服务台',
              text: this.contact
            })
              .width('100%')
              .height(44)
              .padding({ left: 12, right: 12 })
              .backgroundColor($r('app.color.surface_alt'))
              .borderRadius($r('app.float.radius_button'))
              .onChange((value: string) => {
                this.contact = value
              })
          }
          .width('100%')
          .padding($r('app.float.card_padding'))
          .backgroundColor($r('app.color.surface'))
          .borderRadius($r('app.float.radius_card'))
          .border({ width: 1, color: $r('app.color.border') })

          if (this.asking) {
            Column({ space: 10 }) {
              Row({ space: 8 }) {
                Text('AI')
                  .fontSize($r('app.float.font_micro'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.ai'))
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor($r('app.color.ai_soft'))
                  .borderRadius($r('app.float.radius_pill'))
                Text(this.question)
                  .fontSize($r('app.float.font_body'))
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1)
              }
              .width('100%')

              TextInput({
                placeholder: this.askField === 'location' ? '如：图书馆' : '如：雨伞',
                text: this.followUp
              })
                .width('100%')
                .height(44)
                .padding({ left: 12, right: 12 })
                .backgroundColor($r('app.color.surface'))
                .borderRadius($r('app.float.radius_button'))
                .onChange((value: string) => {
                  this.followUp = value
                })

              Row({ space: 10 }) {
                Button('跳过')
                  .layoutWeight(1)
                  .height(42)
                  .fontSize($r('app.float.font_body'))
                  .fontColor($r('app.color.text_secondary'))
                  .backgroundColor($r('app.color.surface'))
                  .borderRadius($r('app.float.radius_button'))
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.onSkip()
                  })
                Button('继续')
                  .layoutWeight(1)
                  .height(42)
                  .fontSize($r('app.float.font_body'))
                  .fontColor($r('app.color.white'))
                  .backgroundColor($r('app.color.brand'))
                  .borderRadius($r('app.float.radius_button'))
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.onContinue()
                  })
              }
              .width('100%')
            }
            .width('100%')
            .padding($r('app.float.card_padding'))
            .backgroundColor($r('app.color.ai_soft'))
            .borderRadius($r('app.float.radius_card'))
            .border({ width: 1, color: $r('app.color.ai_soft') })
          }

          if (this.loading) {
            Row({ space: 8 }) {
              LoadingProgress()
                .width(20)
                .height(20)
                .color($r('app.color.brand'))
              Text('AI 正在识别图片/意图并检索候选…')
                .fontSize($r('app.float.font_caption'))
                .fontColor($r('app.color.text_secondary'))
            }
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

          Text(this.editingId.length > 0 ? '保存后会重新运行 AI 匹配，并进入匹配详情。' : '发布后会自动进入匹配详情；发布前可能追问缺失的类别或地点。')
            .fontSize($r('app.float.font_micro'))
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 4, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')

      if (!this.asking) {
        Column() {
          Button(this.loading ? 'AI 正在分析…' : (this.editingId.length > 0 ? '保存修改并匹配' : '发布并匹配'))
            .width('100%')
            .height($r('app.float.button_height'))
            .fontSize($r('app.float.font_button'))
            .fontColor($r('app.color.white'))
            .backgroundColor($r('app.color.brand'))
            .borderRadius($r('app.float.radius_button'))
            .enabled(!this.loading)
            .onClick(() => {
              this.onSubmit()
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 10, bottom: 16 })
        .backgroundColor($r('app.color.surface'))
        .border({ width: { top: 1 }, color: $r('app.color.border') })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }
}
