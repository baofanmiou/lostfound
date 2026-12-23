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
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1A1A1A')
          Text('校园失物招领')
            .fontSize(12)
            .fontColor('#666666')
        }
        .alignItems(HorizontalAlign.Start)

        Text('点击快速发布 →')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#007DFF')
          .width('100%')
          .textAlign(TextAlign.Start)
      }
      .width('100%')
      .height('100%')
      .padding(16)
      .justifyContent(FlexAlign.SpaceBetween)
      .backgroundColor('#FFFFFF')
    }
  }
}
