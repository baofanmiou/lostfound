import { router } from '@kit.ArkUI'
import { LostItem } from '../model/LostItem'
import { IntentAgent } from '../agent/IntentAgent'
import { Matcher } from '../agent/Matcher'
import { createMockItems } from '../model/LostItem'

@Entry
@Component
struct Publish {
  @State inputText: string = ''
  @State loading: boolean = false
  @State resultCount: number = -1

  async onPublish(): Promise<void> {
    if (this.inputText.trim().length === 0) {
      return
    }
    this.loading = true
    const item: LostItem = IntentAgent.parse(this.inputText)
    const pool: LostItem[] = createMockItems()
    const results = await Matcher.matchWithFallback(item, pool)
    this.resultCount = results.length
    this.loading = false
    if (results.length > 0) {
      router.pushUrl({
        url: 'pages/Detail',
        params: { item: item, results: results }
      })
    } else {
      router.back()
    }
  }

  build() {
    Column({ space: 16 }) {
      Text('发布寻物 / 招领')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      TextArea({ placeholder: '一句话描述，如：昨天在图书馆丢了一把黑色雨伞', text: this.inputText })
        .height(140)
        .onChange((value: string) => {
          this.inputText = value
        })

      Button(this.loading ? '匹配中...' : '发布并匹配')
        .width('100%')
        .enabled(!this.loading)
        .onClick(() => {
          this.onPublish()
        })

      if (this.resultCount === 0) {
        Text('暂无匹配，已加入列表')
          .fontColor(Color.Gray)
      }
    }
    .padding(20)
    .width('100%')
    .height('100%')
  }
}