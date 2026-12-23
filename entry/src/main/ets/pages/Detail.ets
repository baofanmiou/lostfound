import { common } from '@kit.AbilityKit'
import { ToastUtil } from '../common/ToastUtil'
import { LostItem, MatchResult } from '../model/LostItem'
import { AgentSource } from '../agent/AgentTypes'
import { ItemStore } from '../data/ItemStore'
import { SettingsService } from '../service/SettingsService'
import { AgentService } from '../agent/AgentService'
import { PhotoService } from '../service/PhotoService'

interface DetailParams {
  itemId?: string
  results?: MatchResult[]
  summary?: string
  steps?: string[]
  source?: AgentSource
}

@Entry
@Component
struct Detail {
  @State item: LostItem | undefined = undefined
  @State results: MatchResult[] = []
  @State summary: string = ''
  @State steps: string[] = []
  @State source: AgentSource = 'local'
  @State loading: boolean = true
  @State notFound: boolean = false
  @State errorMsg: string = ''

  aboutToAppear(): void {
    this.load()
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    await ItemStore.init(context)
    await SettingsService.init(context)
    const params = this.getUIContext().getRouter().getParams() as DetailParams
    if (params === undefined || params.itemId === undefined) {
      this.loading = false
      this.notFound = true
      return
    }
    const item = ItemStore.getById(params.itemId)
    if (item === undefined) {
      this.loading = false
      this.notFound = true
      return
    }
    this.item = item
    if (params.results !== undefined) {
      this.results = params.results
      this.summary = params.summary ?? ''
      this.steps = params.steps ?? []
      this.source = params.source === 'llm' ? 'llm' : 'local'
      this.loading = false
      return
    }
    if (item.status === 'closed') {
      this.loading = false
      return
    }
    await this.rematch()
  }

  private async rematch(): Promise<void> {
    if (this.item === undefined) {
      return
    }
    this.loading = true
    this.errorMsg = ''
    try {
      const outcome = await AgentService.matchItem(this.item)
      this.results = outcome.results ?? []
      this.summary = outcome.summary ?? ''
      this.steps = outcome.steps ?? []
      this.source = outcome.source === 'llm' ? 'llm' : 'local'
    } catch (err) {
      this.errorMsg = `匹配失败：${String(err)}`
    } finally {
      this.loading = false
    }
  }

  private async markClosed(): Promise<void> {
    if (this.item === undefined) {
      return
    }
    const doneText = this.item.type === 'lost' ? '已找回' : '已归还'
    const updated = await ItemStore.setStatus(this.item.id, 'closed')
    if (updated === undefined) {
      ToastUtil.show(this.getUIContext(), '标记失败，请重试')
      return
    }
    this.item = updated
    ToastUtil.show(this.getUIContext(), `已标记为${doneText}`)
  }

  private async editItem(): Promise<void> {
    if (this.item === undefined) {
      return
    }
    await this.getUIContext().getRouter().replaceUrl({
      url: 'pages/Publish',
      params: { itemId: this.item.id }
    })
  }

  private async deleteItem(): Promise<void> {
    if (this.item === undefined || !this.item.mine) {
      return
    }
    try {
      const result = await this.getUIContext().getPromptAction().showDialog({
        title: '删除发布',
        message: '删除后无法恢复，确定要删除这条信息吗？',
        buttons: [
          { text: '取消', color: '#666666' },
          { text: '删除', color: '#FF0000' }
        ]
      })
      if (result.index !== 1) {
        return
      }
      const removed = await ItemStore.remove(this.item.id)
      if (removed !== undefined) {
        PhotoService.delete(removed.photoPath)
      }
      ToastUtil.show(this.getUIContext(), '已删除')
      this.getUIContext().getRouter().back()
    } catch (err) {
      ToastUtil.show(this.getUIContext(), '删除失败，请重试')
    }
  }

  private itemTitle(item: LostItem): string {
    const title = `${item.color}${item.category}`.trim()
    return title.length > 0 ? title : '未分类物品'
  }

  private itemTime(item: LostItem): string {
    return item.time.length > 0 ? item.time : '刚刚'
  }

  private closeLabel(item: LostItem): string {
    return item.type === 'lost' ? '标记为已找回' : '标记为已归还'
  }

  @Builder
  ItemSummary(item: LostItem) {
    Column({ space: 8 }) {
      Row() {
        Text(item.type === 'lost' ? '寻物' : '招领')
          .fontSize(14)
          .fontColor(item.type === 'lost' ? Color.Red : Color.Green)
        if (item.status === 'closed') {
          Text('已完成')
            .fontSize(12)
            .fontColor(Color.Gray)
            .margin({ left: 8 })
        }
        if (item.mine) {
          Text('我发布的')
            .fontSize(12)
            .fontColor('#007DFF')
            .margin({ left: 8 })
        }
        if (item.status === 'matched') {
          Text('已匹配')
            .fontSize(12)
            .fontColor('#007DFF')
            .margin({ left: 8 })
        }
        Blank()
        Text(this.itemTime(item))
          .fontSize(12)
          .fontColor(Color.Gray)
      }
      .width('100%')

      Text(this.itemTitle(item))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')

      if (item.photoPath.length > 0) {
        Image(PhotoService.toImageUri(item.photoPath))
          .width('100%')
          .height(200)
          .objectFit(ImageFit.Cover)
          .borderRadius(10)
      }

      Text(`地点：${item.location.length > 0 ? item.location : '未知'}`)
        .fontSize(14)
        .fontColor(Color.Gray)
        .width('100%')
      Text(`描述：${item.description}`)
        .fontSize(14)
        .fontColor(Color.Gray)
        .width('100%')
      if (item.imageSummary.length > 0) {
        Text(`AI 识图：${item.imageSummary}`)
          .fontSize(13)
          .fontColor('#007DFF')
          .width('100%')
      }
      if (item.contact.length > 0) {
        Text(`联系方式：${item.contact}`)
          .fontSize(14)
          .fontColor(Color.Gray)
          .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  @Builder
  ResultCard(result: MatchResult) {
    Column({ space: 4 }) {
      Row() {
        Text(result.item.type === 'lost' ? '寻物' : '招领')
          .fontSize(12)
          .fontColor(result.item.type === 'lost' ? Color.Red : Color.Green)
        Text(this.itemTitle(result.item))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .margin({ left: 8 })
        Blank()
        Text(`匹配度 ${result.score}`)
          .fontSize(12)
          .fontColor('#007DFF')
      }
      .width('100%')

      if (result.item.photoPath.length > 0) {
        Image(PhotoService.toImageUri(result.item.photoPath))
          .width('100%')
          .height(140)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)
      }

      Text(`${this.itemTime(result.item)} · ${result.item.location.length > 0 ? result.item.location : '未知'}`)
        .fontSize(13)
        .fontColor(Color.Gray)
        .width('100%')
      Text(result.item.description)
        .fontSize(13)
        .fontColor(Color.Gray)
        .width('100%')
      if (result.item.imageSummary.length > 0) {
        Text(`AI 识图：${result.item.imageSummary}`)
          .fontSize(12)
          .fontColor('#007DFF')
          .width('100%')
      }
      Text(`匹配理由：${result.reason}`)
        .fontSize(12)
        .fontColor('#007DFF')
        .width('100%')
      if (result.item.contact.length > 0) {
        Text(`联系方式：${result.item.contact}`)
          .fontSize(12)
          .fontColor(Color.Gray)
          .width('100%')
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(10)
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
        Text('匹配详情')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
        Blank()
        Blank()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      if (this.notFound) {
        Column({ space: 12 }) {
          Text('物品不存在或已删除')
            .fontSize(16)
            .fontColor(Color.Gray)
          Button('返回列表')
            .onClick(() => {
              this.getUIContext().getRouter().back()
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.item === undefined) {
        Column({ space: 8 }) {
          LoadingProgress()
            .width(32)
            .height(32)
          Text('正在加载…')
            .fontSize(13)
            .fontColor(Color.Gray)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 14 }) {
            this.ItemSummary(this.item)

            Column({ space: 8 }) {
              Row() {
                Text(`匹配结果（${this.results.length}）`)
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                Blank()
                if (!this.loading) {
                  Text(this.source === 'llm' ? 'AI Agent 匹配' : '本地规则匹配')
                    .fontSize(12)
                    .fontColor(this.source === 'llm' ? '#007DFF' : '#C77700')
                }
              }
              .width('100%')

              if (this.loading) {
                Row({ space: 8 }) {
                  LoadingProgress()
                    .width(22)
                    .height(22)
                  Text('AI 正在检索候选…')
                    .fontSize(13)
                    .fontColor(Color.Gray)
                }
                .width('100%')
              } else {
                if (this.summary.length > 0) {
                  Text(this.summary)
                    .fontSize(13)
                    .fontColor(Color.Gray)
                    .width('100%')
                }

                if (this.steps.length > 0) {
                  Column({ space: 4 }) {
                    Text('Agent 执行过程')
                      .fontSize(12)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Color.Gray)
                      .width('100%')
                    Text(this.steps.join('\n'))
                      .fontSize(12)
                      .fontColor(Color.Gray)
                      .width('100%')
                  }
                  .width('100%')
                  .padding(12)
                  .backgroundColor('#EEF3FA')
                  .borderRadius(10)
                }

                if (this.results.length > 0) {
                  ForEach(this.results, (result: MatchResult) => {
                    this.ResultCard(result)
                  }, (result: MatchResult) => result.item.id)
                } else {
                  Text('暂无匹配结果')
                    .fontSize(14)
                    .fontColor(Color.Gray)
                    .width('100%')
                    .padding({ top: 8, bottom: 8 })
                }
              }
            }
            .width('100%')
            .padding(14)
            .backgroundColor(Color.White)
            .borderRadius(12)

            if (this.errorMsg.length > 0) {
              Text(this.errorMsg)
                .fontSize(13)
                .fontColor(Color.Red)
                .width('100%')
            }

            if (this.item.status !== 'closed') {
              Button('重新匹配')
                .width('100%')
                .enabled(!this.loading)
                .onClick(() => {
                  this.rematch()
                })
              if (this.item.mine) {
                Button(this.closeLabel(this.item))
                  .width('100%')
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.markClosed()
                  })
              }
            } else {
              Text('该物品已标记为完成，不再参与匹配。')
                .fontSize(13)
                .fontColor(Color.Gray)
                .width('100%')
            }

            if (this.item.mine) {
              Row({ space: 10 }) {
                Button('编辑')
                  .layoutWeight(1)
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.editItem()
                  })
                Button('删除')
                  .layoutWeight(1)
                  .enabled(!this.loading)
                  .onClick(() => {
                    this.deleteItem()
                  })
              }
              .width('100%')
            }

            if (this.source === 'llm' && !this.loading) {
              Text('匹配结果由 AI 生成，仅供参考。')
                .fontSize(12)
                .fontColor(Color.Gray)
                .width('100%')
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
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
