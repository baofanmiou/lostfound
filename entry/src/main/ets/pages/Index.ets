import { router } from '@kit.ArkUI'
import { LostItem, MatchResult, createMockItems } from '../model/LostItem'
import { NotifyService } from '../service/NotifyService'
import { common } from '@kit.AbilityKit'

@Entry
@Component
struct Index {
  @State items: LostItem[] = createMockItems()
  @State matchResults: MatchResult[] = []
  @State lastInputDesc: string = ''

  aboutToAppear(): void {
    const context = getContext(this) as common.UIAbilityContext
    NotifyService.requestPermission(context)
  }

  async doMatch(): Promise<void> {
    if (this.matchResults.length > 0) {
      await NotifyService.sendMatchNotification('寻物匹配提醒', `找到 ${this.matchResults.length} 条可能匹配`)
    }
  }

  build() {
    Column() {
      Row() {
        Text('寻物')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
        Blank()
        Button('发布')
          .onClick(() => {
            router.pushUrl({ url: 'pages/Publish' })
          })
      }
      .width('100%')
      .padding(16)

      List({ space: 12 }) {
        ForEach(this.items, (item: LostItem) => {
          ListItem() {
            Column({ space: 6 }) {
              Row() {
                Text(item.type === 'lost' ? '寻物' : '招领')
                  .fontSize(14)
                  .fontColor(item.type === 'lost' ? Color.Red : Color.Green)
                Blank()
                Text(item.time)
                  .fontSize(12)
                  .fontColor(Color.Gray)
              }
              .width('100%')

              Text(`${item.color}${item.category}`)
                .fontSize(18)
                .fontWeight(FontWeight.Medium)

              Text(`${item.location} · ${item.description}`)
                .fontSize(14)
                .fontColor(Color.Gray)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
            .padding(12)
            .backgroundColor(Color.White)
            .borderRadius(12)
            .onClick(() => {
              router.pushUrl({
                url: 'pages/Detail',
                params: { item: item }
              })
            })
          }
        }, (item: LostItem) => item.id)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16, bottom: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}