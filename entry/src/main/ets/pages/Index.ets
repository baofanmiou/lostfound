import { common } from '@kit.AbilityKit'
import { LostItem } from '../model/LostItem'
import { ItemStore } from '../data/ItemStore'
import { PhotoService } from '../service/PhotoService'

@Entry
@Component
struct Index {
  @StorageLink('items') items: LostItem[] = []
  @State filter: string = 'all'
  @State ready: boolean = false

  aboutToAppear(): void {
    this.load()
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    await ItemStore.init(context)
    this.ready = true
  }

  private visibleItems(): LostItem[] {
    const filtered: LostItem[] = []
    for (const item of this.items) {
      if (this.filter === 'all' || (this.filter === 'mine' && item.mine) || item.type === this.filter) {
        filtered.push(item)
      }
    }
    filtered.sort((a, b) => {
      if (a.status !== b.status) {
        return a.status === 'open' ? -1 : 1
      }
      return b.createdAt - a.createdAt
    })
    return filtered
  }

  private itemTitle(item: LostItem): string {
    const title = `${item.color}${item.category}`.trim()
    return title.length > 0 ? title : '未分类物品'
  }

  private itemTime(item: LostItem): string {
    return item.time.length > 0 ? item.time : '刚刚'
  }

  @Builder
  FilterChip(label: string, value: string) {
    Button(label)
      .fontSize(14)
      .fontColor(this.filter === value ? Color.White : '#333333')
      .backgroundColor(this.filter === value ? '#007DFF' : Color.White)
      .borderRadius(16)
      .height(32)
      .padding({ left: 14, right: 14 })
      .onClick(() => {
        this.filter = value
      })
  }

  @Builder
  EmptyState() {
    Column({ space: 12 }) {
      Text('还没有失物招领记录')
        .fontSize(16)
        .fontColor(Color.Gray)
      Text('点击右上角“发布”，用一句话发布寻物或招领信息')
        .fontSize(13)
        .fontColor(Color.Gray)
        .textAlign(TextAlign.Center)
        .padding({ left: 32, right: 32 })
      Button('发布第一条')
        .onClick(() => {
          this.getUIContext().getRouter().pushUrl({ url: 'pages/Publish' })
        })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  ItemCard(item: LostItem) {
    Column({ space: 6 }) {
      Row() {
        Text(item.type === 'lost' ? '寻物' : '招领')
          .fontSize(14)
          .fontColor(item.type === 'lost' ? Color.Red : Color.Green)
        if (item.mine) {
          Text('我发布的')
            .fontSize(12)
            .fontColor('#007DFF')
            .margin({ left: 8 })
        }
        if (item.status === 'closed') {
          Text('已完成')
            .fontSize(12)
            .fontColor(Color.Gray)
            .margin({ left: 8 })
        }
        Blank()
        Text(this.itemTime(item))
          .fontSize(12)
          .fontColor(Color.Gray)
      }
      .width('100%')

      Text(this.itemTitle(item))
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .width('100%')

      if (item.photoPath.length > 0) {
        Image(PhotoService.toImageUri(item.photoPath))
          .width('100%')
          .height(140)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)
      }

      Text(`${item.location.length > 0 ? item.location + ' · ' : ''}${item.description}`)
        .fontSize(14)
        .fontColor(Color.Gray)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/Detail', params: { itemId: item.id } })
    })
  }

  build() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text('寻物')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
          Text('校园失物招领 · AI 匹配')
            .fontSize(12)
            .fontColor(Color.Gray)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Button('设置')
          .fontSize(13)
          .fontColor('#333333')
          .backgroundColor(Color.White)
          .height(36)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/Settings' })
          })
        Button('发布')
          .fontSize(13)
          .height(36)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/Publish' })
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

      Row({ space: 8 }) {
        this.FilterChip('全部', 'all')
        this.FilterChip('寻物', 'lost')
        this.FilterChip('招领', 'found')
        this.FilterChip('我的', 'mine')
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 8 })

      if (!this.ready) {
        Column() {
          LoadingProgress()
            .width(32)
            .height(32)
          Text('正在加载…')
            .fontSize(13)
            .fontColor(Color.Gray)
            .margin({ top: 8 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.visibleItems().length === 0) {
        this.EmptyState()
      } else {
        List({ space: 12 }) {
          ForEach(this.visibleItems(), (item: LostItem) => {
            ListItem() {
              this.ItemCard(item)
            }
          }, (item: LostItem) => item.id)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, bottom: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
