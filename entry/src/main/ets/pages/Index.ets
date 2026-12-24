import { common } from '@kit.AbilityKit'
import { LostItem } from '../model/LostItem'
import { ItemStore } from '../data/ItemStore'
import { PhotoService } from '../service/PhotoService'

@Entry
@Component
struct Index {
  @StorageLink('items') @Watch('onItemsChanged') items: LostItem[] = []
  @State filter: string = 'all'
  @State ready: boolean = false
  @State foundCount: number = 0
  @State lostCount: number = 0
  @State mineCount: number = 0

  aboutToAppear(): void {
    this.load()
  }

  onPageShow(): void {
    if (AppStorage.get<boolean>('pendingPublish') === true) {
      AppStorage.setOrCreate<boolean>('pendingPublish', false)
      this.getUIContext().getRouter().pushUrl({ url: 'pages/Publish' })
    }
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    await ItemStore.init(context)
    this.refreshCounts()
    this.ready = true
  }

  onItemsChanged(propName: string): void {
    this.refreshCounts()
  }

  private refreshCounts(): void {
    this.foundCount = this.items.filter(item => item.type === 'found' && item.status === 'open').length
    this.lostCount = this.items.filter(item => item.type === 'lost' && item.status === 'open').length
    this.mineCount = this.items.filter(item => item.mine).length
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

  private placeholderText(item: LostItem): string {
    return item.category.length > 0 ? item.category.substring(0, 1) : '寻'
  }

  @Builder
  FilterChip(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize($r('app.float.font_body'))
        .fontColor(this.filter === value ? $r('app.color.white') : $r('app.color.text_secondary'))
        .fontWeight(this.filter === value ? FontWeight.Medium : FontWeight.Regular)
    }
    .height(36)
    .padding({ left: 16, right: 16 })
    .backgroundColor(this.filter === value ? $r('app.color.brand') : $r('app.color.surface'))
    .borderRadius($r('app.float.radius_pill'))
    .border({
      width: 1,
      color: this.filter === value ? $r('app.color.brand') : $r('app.color.border')
    })
    .onClick(() => {
      this.filter = value
    })
  }

  @Builder
  ItemCard(item: LostItem) {
    Column({ space: 10 }) {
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
        Blank()
        Text(this.itemTime(item))
          .fontSize($r('app.float.font_caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
      .width('100%')

      Row({ space: 12 }) {
        Column({ space: 6 }) {
          Text(this.itemTitle(item))
            .fontSize($r('app.float.font_card_title'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          if (item.location.length > 0) {
            Row({ space: 4 }) {
              SymbolGlyph($r('sys.symbol.pin'))
                .fontSize($r('app.float.font_caption'))
                .fontColor([$r('app.color.text_tertiary')])
              Text(item.location)
                .fontSize($r('app.float.font_caption'))
                .fontColor($r('app.color.text_secondary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
          }

          Text(item.description)
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (item.photoPath.length > 0) {
          Image(PhotoService.toImageUri(item.photoPath))
            .width($r('app.float.thumb_small'))
            .height($r('app.float.thumb_small'))
            .objectFit(ImageFit.Cover)
            .borderRadius($r('app.float.radius_image'))
        } else {
          Column() {
            Text(this.placeholderText(item))
              .fontSize($r('app.float.font_page_title'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.brand'))
          }
          .justifyContent(FlexAlign.Center)
          .width($r('app.float.thumb_small'))
          .height($r('app.float.thumb_small'))
          .backgroundColor($r('app.color.brand_soft'))
          .borderRadius($r('app.float.radius_image'))
        }
      }
      .width('100%')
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
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/Detail', params: { itemId: item.id } })
    })
  }

  @Builder
  EmptyState() {
    Column({ space: 12 }) {
      Column() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(36)
          .fontColor([$r('app.color.brand')])
      }
      .width(76)
      .height(76)
      .justifyContent(FlexAlign.Center)
      .backgroundColor($r('app.color.brand_soft'))
      .borderRadius(38)

      Text(this.filter === 'mine' ? '还没有你发布的信息' : '还没有失物招领记录')
        .fontSize($r('app.float.font_section'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
      Text(this.filter === 'mine' ? '点右下角“发布”，让同学看到你的寻物或招领' : '点右下角“发布”，用一句话发布寻物或招领信息')
        .fontSize($r('app.float.font_caption'))
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
        .padding({ left: 32, right: 32 })
      Button('发布第一条')
        .height($r('app.float.button_height'))
        .fontSize($r('app.float.font_button'))
        .fontColor($r('app.color.white'))
        .backgroundColor($r('app.color.brand'))
        .borderRadius($r('app.float.radius_button'))
        .onClick(() => {
          this.getUIContext().getRouter().pushUrl({ url: 'pages/Publish' })
        })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  SkeletonCard() {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Text('')
          .width(36)
          .height(36)
          .backgroundColor($r('app.color.skeleton'))
          .borderRadius(18)
        Column({ space: 6 }) {
          Text('')
            .width('62%')
            .height(12)
            .backgroundColor($r('app.color.skeleton'))
            .borderRadius(6)
          Text('')
            .width('40%')
            .height(10)
            .backgroundColor($r('app.color.skeleton'))
            .borderRadius(5)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      Text('')
        .width('100%')
        .height(44)
        .backgroundColor($r('app.color.skeleton'))
        .borderRadius($r('app.float.radius_small'))
    }
    .width('100%')
    .padding($r('app.float.card_padding'))
    .backgroundColor($r('app.color.surface'))
    .borderRadius($r('app.float.radius_card'))
    .border({ width: 1, color: $r('app.color.border') })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Row() {
          Column({ space: 4 }) {
            Text('寻物')
              .fontSize($r('app.float.font_hero'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('校园失物招领 · AI 匹配')
              .fontSize($r('app.float.font_caption'))
              .fontColor($r('app.color.text_secondary'))
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Row() {
            SymbolGlyph($r('sys.symbol.gearshape'))
              .fontSize($r('app.float.icon_md'))
              .fontColor([$r('app.color.text_secondary')])
          }
          .width(42)
          .height(42)
          .justifyContent(FlexAlign.Center)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(21)
          .border({ width: 1, color: $r('app.color.border') })
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/Settings' })
          })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 18, bottom: 12 })

        Row({ space: 8 }) {
          Column({ space: 2 }) {
            Text(`${this.foundCount}`)
              .fontSize($r('app.float.font_page_title'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.found'))
            Text('待招领')
              .fontSize($r('app.float.font_caption'))
              .fontColor($r('app.color.text_secondary'))
          }
          .layoutWeight(1)
          .padding({ top: 10, bottom: 10, left: 12, right: 12 })
          .backgroundColor($r('app.color.found_soft'))
          .borderRadius($r('app.float.radius_button'))
          .alignItems(HorizontalAlign.Start)

          Column({ space: 2 }) {
            Text(`${this.lostCount}`)
              .fontSize($r('app.float.font_page_title'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.lost'))
            Text('待寻物')
              .fontSize($r('app.float.font_caption'))
              .fontColor($r('app.color.text_secondary'))
          }
          .layoutWeight(1)
          .padding({ top: 10, bottom: 10, left: 12, right: 12 })
          .backgroundColor($r('app.color.lost_soft'))
          .borderRadius($r('app.float.radius_button'))
          .alignItems(HorizontalAlign.Start)

          Column({ space: 2 }) {
            Text(`${this.mineCount}`)
              .fontSize($r('app.float.font_page_title'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.brand'))
            Text('我的发布')
              .fontSize($r('app.float.font_caption'))
              .fontColor($r('app.color.text_secondary'))
          }
          .layoutWeight(1)
          .padding({ top: 10, bottom: 10, left: 12, right: 12 })
          .backgroundColor($r('app.color.brand_soft'))
          .borderRadius($r('app.float.radius_button'))
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 14 })

        Row({ space: 8 }) {
          this.FilterChip('全部', 'all')
          this.FilterChip('寻物', 'lost')
          this.FilterChip('招领', 'found')
          this.FilterChip('我的', 'mine')
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 10 })

        if (!this.ready) {
          Column({ space: 12 }) {
            this.SkeletonCard()
            this.SkeletonCard()
            this.SkeletonCard()
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16 })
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
          .padding({ left: 16, right: 16, bottom: 90 })
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')

      Row({ space: 4 }) {
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize($r('app.float.icon_md'))
          .fontColor([$r('app.color.white')])
        Text('发布')
          .fontSize($r('app.float.font_button'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.white'))
      }
      .padding({ left: 18, right: 20, top: 12, bottom: 12 })
      .backgroundColor($r('app.color.brand'))
      .borderRadius($r('app.float.radius_pill'))
      .shadow({
        radius: 16,
        color: $r('app.color.shadow'),
        offsetX: 0,
        offsetY: 6
      })
      .margin({ right: 20, bottom: 24 })
      .onClick(() => {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/Publish' })
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }
}
