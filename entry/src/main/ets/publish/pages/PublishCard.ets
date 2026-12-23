@Entry
@Component
struct PublishCard {
  build() {
    FormLink({
      action: 'router',
      abilityName: 'EntryAbility',
      params: {
        targetPage: 'publish'
      }
    }) {
      Column() {
        Column({ space: 4 }) {
          Text('寻物')
            .fontSize($r('app.float.font_hero'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.brand'))
          Text('校园失物招领')
            .fontSize($r('app.float.font_caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .alignItems(HorizontalAlign.Start)

        Row({ space: 4 }) {
          Text('快速发布')
            .fontSize($r('app.float.font_body'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.white'))
          Text('→')
            .fontSize($r('app.float.font_body'))
            .fontColor($r('app.color.white'))
        }
        .padding({ left: 14, right: 14, top: 8, bottom: 8 })
        .backgroundColor($r('app.color.brand'))
        .borderRadius($r('app.float.radius_pill'))
      }
      .width('100%')
      .height('100%')
      .padding($r('app.float.space_lg'))
      .justifyContent(FlexAlign.SpaceBetween)
      .backgroundColor($r('app.color.brand_soft'))
    }
  }
}
