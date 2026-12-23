import { common } from '@kit.AbilityKit'
import { ToastUtil } from '../common/ToastUtil'
import { LostItem, MatchResult } from '../model/LostItem'
import { AgentSource } from '../agent/AgentTypes'
import { ItemStore } from '../data/ItemStore'
import { SettingsService } from '../service/SettingsService'
import { AgentService } from '../agent/AgentService'
import { PhotoService } from '../service/PhotoService'
import { LocationService } from '../service/LocationService'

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
  @State showTrace: boolean = false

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

  private async editItem(): Promise<void> {
    if (this.item === undefined || this.loading) {
      return
    }
    await this.getUIContext().getRouter().replaceUrl({
      url: 'pages/Publish',
      params: { itemId: this.item.id }
    })
  }

  private async deleteItem(): Promise<void> {
    if (this.item === undefined || !this.item.mine || this.loading) {
      return
    }
    try {
      const result = await this.getUIContext().getPromptAction().showDialog({
        title: '删除发布',
        message: '删除后无法恢复，确定要删除这条信息吗？',
        buttons: [
          { text: '取消', color: $r('app.color.text_secondary') },
          { text: '删除', color: $r('app.color.danger') }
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

  private async markClosed(): Promise<void> {
    if (this.item === undefined || this.loading) {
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

  private placeholderText(item: LostItem): string {
    return item.category.length > 0 ? item.category.substring(0, 1) : '寻'
  }

  private locatedText(item: LostItem): string {
    if (item.locatedAddress.length > 0) {
      return item.locatedAddress
    }
    if (item.latitude !== 0 || item.longitude !== 0) {
      return LocationService.formatCoordinates(item.latitude, item.longitude)
    }
    return ''
  }

  @Builder
  ItemSummary(item: LostItem) {
    Column({ space: 12 }) {
      if (item.photoPath.length > 0) {
        Image(PhotoService.toImageUri(item.photoPath))
          .width('100%')
          .height($r('app.float.hero_image_height'))
          .objectFit(ImageFit.Cover)
          .borderRadius($r('app.float.radius_card'))
      } else {
        Column() {
          Text(this.placeholderText(item))
            .fontSize(56)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.brand'))
        }
        .width('100%')
        .height(150)
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.brand_soft'))
        .borderRadius($r('app.float.radius_card'))
      }

      Row({ space: 8 }) {
        Text(item.type === 'lost' ? '寻物' : '招领')
          .fontSize($r('app.float.font_micro'))
          .fontColor(item.type === 'lost' ? $r('app.color.lost') : $r('app.color.found'))
          .fontWeight(FontWeight.Medium)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(item.type === 'lost' ? $r('app.color.lost_soft') : $r('app.color.found_soft'))
          .borderRadius($r('app.float.radius_pill'))
        if (item.mine) {
          Text('我发布的')
            .fontSize($r('app.float.font_micro'))
            .fontColor($r('app.color.brand'))
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor($r('app.color.brand_soft'))
            .borderRadius($r('app.float.radius_pill'))
        }
        if (item.status === 'closed') {
          Text('已完成')
            .fontSize($r('app.float.font_micro'))
            .fontColor($r('app.color.text_secondary'))
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor($r('app.color.surface_alt'))
            .borderRadius($r('app.float.radius_pill'))
        }
        if (item.status === 'matched') {
          Text('已匹配')
            .fontSize($r('app.float.font_micro'))
            .fontColor($r('app.color.brand'))
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor($r('app.color.brand_soft'))
            .borderRadius($r('app.float.radius_pill'))
        }
        Blank()
        Text(this.itemTime(item))
          .fontSize($r('app.float.font_caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
      .width('100%')

      Text(this.itemTitle(item))
        .fontSize($r('app.float.font_detail_title'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .width('100%')

      Row({ space: 6 }) {
        SymbolGlyph($r('sys.symbol.pin'))
          .fontSize($r('app.float.font_body'))
          .fontColor([$r('app.color.text_tertiary')])
        Text(`地点：${item.location.length > 0 ? item.location : '未知'}`)
          .fontSize($r('app.float.font_body'))
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')

      if (this.locatedText(item).length > 0) {
        Row({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.pin'))
            .fontSize($r('app.float.font_body'))
            .fontColor([$r('app.color.brand')])
          Text(`大致位置：${this.locatedText(item)}`)
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
      }

      Row({ space: 6 }) {
        SymbolGlyph($r('sys.symbol.clock'))
          .fontSize($r('app.float.font_body'))
          .fontColor([$r('app.color.text_tertiary')])
        Text(`时间：${this.itemTime(item)}`)
          .fontSize($r('app.float.font_body'))
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')

      Text(`描述：${item.description}`)
        .fontSize($r('app.float.font_body'))
        .fontColor($r('app.color.text_secondary'))
        .lineHeight(21)
        .width('100%')

      if (item.contact.length > 0) {
        Row({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.person'))
            .fontSize($r('app.float.font_body'))
            .fontColor([$r('app.color.text_tertiary')])
          Text(`联系方式：${item.contact}`)
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.text_secondary'))
            .layoutWeight(1)
        }
        .width('100%')
      }

      if (item.imageSummary.length > 0) {
        Row({ space: 8 }) {
          Text('AI')
            .fontSize($r('app.float.font_micro'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ai'))
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor($r('app.color.ai_soft'))
            .borderRadius($r('app.float.radius_pill'))
          Text(`识图：${item.imageSummary}`)
            .fontSize($r('app.float.font_caption'))
            .fontColor($r('app.color.ai'))
            .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 8, bottom: 8 })
        .backgroundColor($r('app.color.ai_soft'))
        .borderRadius($r('app.float.radius_button'))
      }
    }
    .width('100%')
    .padding($r('app.float.card_padding'))
    .backgroundColor($r('app.color.surface'))
    .borderRadius($r('app.float.radius_card'))
    .border({ width: 1, color: $r('app.color.border') })
    .shadow({
      radius: 12,
      color: $r('app.color.shadow'),
      offsetX: 0,
      offsetY: 4
    })
  }

  @Builder
  ResultCard(result: MatchResult) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        if (result.item.photoPath.length > 0) {
          Image(PhotoService.toImageUri(result.item.photoPath))
            .width($r('app.float.thumb_card'))
            .height($r('app.float.thumb_card'))
            .objectFit(ImageFit.Cover)
            .borderRadius($r('app.float.radius_image'))
        } else {
          Column() {
            Text(this.placeholderText(result.item))
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.brand'))
          }
          .justifyContent(FlexAlign.Center)
          .width($r('app.float.thumb_card'))
          .height($r('app.float.thumb_card'))
          .backgroundColor($r('app.color.brand_soft'))
          .borderRadius($r('app.float.radius_image'))
        }

        Column({ space: 5 }) {
          Row({ space: 6 }) {
            Text(result.item.type === 'lost' ? '寻物' : '招领')
              .fontSize($r('app.float.font_micro'))
              .fontColor(result.item.type === 'lost' ? $r('app.color.lost') : $r('app.color.found'))
              .fontWeight(FontWeight.Medium)
            Text(this.itemTitle(result.item))
              .fontSize($r('app.float.font_card_title'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Text(`匹配度 ${result.score}`)
              .fontSize($r('app.float.font_micro'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.brand'))
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor($r('app.color.brand_soft'))
              .borderRadius($r('app.float.radius_pill'))
          }
          .width('100%')

          Text(`${this.itemTime(result.item)} · ${result.item.location.length > 0 ? result.item.location : '未知'}`)
            .fontSize($r('app.float.font_caption'))
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      Text(result.item.description)
        .fontSize($r('app.float.font_body'))
        .fontColor($r('app.color.text_secondary'))
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      if (result.item.imageSummary.length > 0) {
        Text(`AI 识图：${result.item.imageSummary}`)
          .fontSize($r('app.float.font_caption'))
          .fontColor($r('app.color.ai'))
          .width('100%')
      }

      Row({ space: 6 }) {
        Text('匹配理由')
          .fontSize($r('app.float.font_micro'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ai'))
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .backgroundColor($r('app.color.ai_soft'))
          .borderRadius($r('app.float.radius_pill'))
        Text(result.reason)
          .fontSize($r('app.float.font_caption'))
          .fontColor($r('app.color.text_secondary'))
          .layoutWeight(1)
      }
      .width('100%')

      if (result.item.contact.length > 0) {
        Text(`联系方式：${result.item.contact}`)
          .fontSize($r('app.float.font_caption'))
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
      }
    }
    .width('100%')
    .padding($r('app.float.card_padding'))
    .backgroundColor($r('app.color.surface_alt'))
    .borderRadius($r('app.float.radius_button'))
    .border({ width: 1, color: $r('app.color.border') })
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

        Text('详情')
          .fontSize($r('app.float.font_page_title'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })

      if (this.notFound) {
        Column({ space: 12 }) {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(44)
            .fontColor([$r('app.color.text_tertiary')])
          Text('物品不存在或已删除')
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.text_secondary'))
          Button('返回列表')
            .height($r('app.float.button_height'))
            .fontSize($r('app.float.font_button'))
            .fontColor($r('app.color.white'))
            .backgroundColor($r('app.color.brand'))
            .borderRadius($r('app.float.radius_button'))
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
            .color($r('app.color.brand'))
          Text('正在加载…')
            .fontSize($r('app.float.font_caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 14 }) {
            this.ItemSummary(this.item)

            if (this.item.mine) {
              Row({ space: 18 }) {
                Row({ space: 4 }) {
                  SymbolGlyph($r('sys.symbol.square_and_pencil'))
                    .fontSize($r('app.float.font_body'))
                    .fontColor([$r('app.color.brand')])
                  Text('编辑')
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.brand'))
                }
                .onClick(() => {
                  this.editItem()
                })

                Row({ space: 4 }) {
                  SymbolGlyph($r('sys.symbol.trash'))
                    .fontSize($r('app.float.font_body'))
                    .fontColor([$r('app.color.danger')])
                  Text('删除')
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.danger'))
                }
                .onClick(() => {
                  this.deleteItem()
                })
                Blank()
              }
              .width('100%')
              .padding({ left: 4, right: 4 })
            }

            Column({ space: 12 }) {
              Row() {
                Text(`匹配结果（${this.results.length}）`)
                  .fontSize($r('app.float.font_section'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                Blank()
                if (this.item.status !== 'closed') {
                  Row({ space: 6 }) {
                    if (this.loading) {
                      LoadingProgress()
                        .width(14)
                        .height(14)
                        .color($r('app.color.brand'))
                    }
                    Text('重新匹配')
                      .fontSize($r('app.float.font_caption'))
                      .fontColor($r('app.color.brand'))
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .onClick(() => {
                    if (!this.loading) {
                      this.rematch()
                    }
                  })
                }
              }
              .width('100%')

              Row({ space: 8 }) {
                Text(this.source === 'llm' ? 'AI Agent 匹配' : '本地规则匹配')
                  .fontSize($r('app.float.font_micro'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.source === 'llm' ? $r('app.color.ai') : $r('app.color.warning'))
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  .backgroundColor(this.source === 'llm' ? $r('app.color.ai_soft') : $r('app.color.warning_soft'))
                  .borderRadius($r('app.float.radius_pill'))
                if (this.loading) {
                  Text('AI 正在检索候选…')
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.text_secondary'))
                }
              }
              .width('100%')

              if (this.loading) {
                LoadingProgress()
                  .width(28)
                  .height(28)
                  .color($r('app.color.brand'))
                  .margin({ top: 8, bottom: 8 })
              } else {
                if (this.summary.length > 0) {
                  Text(this.summary)
                    .fontSize($r('app.float.font_caption'))
                    .fontColor($r('app.color.text_secondary'))
                    .lineHeight(18)
                    .width('100%')
                }

                if (this.steps.length > 0) {
                  Column({ space: 8 }) {
                    Row({ space: 4 }) {
                      Text('Agent 执行过程')
                        .fontSize($r('app.float.font_micro'))
                        .fontWeight(FontWeight.Medium)
                        .fontColor($r('app.color.text_secondary'))
                      SymbolGlyph(this.showTrace ? $r('sys.symbol.chevron_down') : $r('sys.symbol.chevron_right'))
                        .fontSize($r('app.float.font_caption'))
                        .fontColor([$r('app.color.text_tertiary')])
                      Blank()
                    }
                    .width('100%')
                    .onClick(() => {
                      this.showTrace = !this.showTrace
                    })

                    if (this.showTrace) {
                      Text(this.steps.join('\n'))
                        .fontSize($r('app.float.font_micro'))
                        .fontColor($r('app.color.text_secondary'))
                        .lineHeight(18)
                        .width('100%')
                    }
                  }
                  .width('100%')
                  .padding(10)
                  .backgroundColor($r('app.color.ai_soft'))
                  .borderRadius($r('app.float.radius_button'))
                }

                if (this.results.length > 0) {
                  ForEach(this.results, (result: MatchResult) => {
                    this.ResultCard(result)
                  }, (result: MatchResult) => result.item.id)
                } else {
                  Column({ space: 6 }) {
                    SymbolGlyph($r('sys.symbol.magnifyingglass'))
                      .fontSize(28)
                      .fontColor([$r('app.color.text_tertiary')])
                    Text('暂无匹配结果')
                      .fontSize($r('app.float.font_caption'))
                      .fontColor($r('app.color.text_secondary'))
                  }
                  .width('100%')
                  .padding({ top: 12, bottom: 12 })
                }
              }
            }
            .width('100%')
            .padding($r('app.float.card_padding'))
            .backgroundColor($r('app.color.surface'))
            .borderRadius($r('app.float.radius_card'))
            .border({ width: 1, color: $r('app.color.border') })

            if (this.errorMsg.length > 0) {
              Text(this.errorMsg)
                .fontSize($r('app.float.font_caption'))
                .fontColor($r('app.color.danger'))
                .padding(10)
                .backgroundColor($r('app.color.danger_soft'))
                .borderRadius($r('app.float.radius_button'))
                .width('100%')
            }

            if (this.source === 'llm' && !this.loading) {
              Text('匹配结果由 AI 生成，仅供参考。')
                .fontSize($r('app.float.font_micro'))
                .fontColor($r('app.color.text_tertiary'))
                .width('100%')
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')

        if (this.item.mine && this.item.status !== 'closed') {
          Column() {
            Button(this.closeLabel(this.item))
              .width('100%')
              .height($r('app.float.button_height'))
              .fontSize($r('app.float.font_button'))
              .fontColor($r('app.color.white'))
              .backgroundColor($r('app.color.brand'))
              .borderRadius($r('app.float.radius_button'))
              .enabled(!this.loading)
              .onClick(() => {
                this.markClosed()
              })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 10, bottom: 16 })
          .backgroundColor($r('app.color.surface'))
          .border({ width: { top: 1 }, color: $r('app.color.border') })
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }
}
