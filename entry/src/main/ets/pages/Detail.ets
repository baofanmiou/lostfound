import { router, promptAction } from '@kit.ArkUI'
import { common } from '@kit.AbilityKit'
import { LostItem, MatchResult } from '../model/LostItem'
import { NotifyService } from '../service/NotifyService'

interface DetailParams {
  item?: LostItem
  results?: MatchResult[]
}

@Entry
@Component
struct Detail {
  @State item: LostItem | undefined = undefined
  @State results: MatchResult[] = []

  aboutToAppear(): void {
    const params = router.getParams() as DetailParams
    if (params) {
      this.item = params.item
      if (params.results) {
        this.results = params.results
      }
    }
  }

  aboutToDisappear(): void {
    NotifyService.cancelAll()
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        Button('返回')
          .onClick(() => router.back())
        Blank()
        Text('匹配详情')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
        Blank()
        Blank()
      }
      .width('100%')

      if (this.item) {
        Column({ space: 8 }) {
          Text(`${this.item.color}${this.item.category}`)
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
          Text(`地点：${this.item.location}`)
          Text(`时间：${this.item.time}`)
          Text(`描述：${this.item.description}`)
        }
        .width('100%')
        .padding(12)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }

      if (this.results.length > 0) {
        Text(`匹配结果（${this.results.length}）`)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .width('100%')

        List({ space: 10 }) {
          ForEach(this.results, (res: MatchResult) => {
            ListItem() {
              Column({ space: 4 }) {
                Text(`${res.item.color}${res.item.category}`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                Text(`${res.item.location} · ${res.item.description}`)
                  .fontSize(13)
                  .fontColor(Color.Gray)
                Text(`匹配度：${res.score} · ${res.reason}`)
                  .fontSize(12)
                  .fontColor(Color.Blue)
              }
              .width('100%')
              .padding(10)
              .backgroundColor(Color.White)
              .borderRadius(10)
            }
          }, (res: MatchResult) => res.item.id)
        }
        .width('100%')
        .layoutWeight(1)

        Button('发送匹配提醒')
          .width('100%')
          .onClick(async () => {
            const context = getContext(this) as common.UIAbilityContext
            const ok: boolean = await NotifyService.requestPermission(context)
            if (!ok) {
              promptAction.showToast({ message: '通知权限未开启，请在系统设置中允许通知' })
              return
            }
            const sent: boolean = await NotifyService.sendMatchNotification(
              '寻物匹配提醒',
              `找到 ${this.results.length} 条可能匹配，请查看详情`
            )
            promptAction.showToast({ message: sent ? '提醒已发送' : '发送失败' })
          })
      } else {
        Text('暂无匹配结果')
          .fontColor(Color.Gray)
      }
    }
    .padding(16)
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}