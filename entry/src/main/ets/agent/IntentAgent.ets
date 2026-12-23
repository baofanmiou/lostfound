import { LostItem, ItemType } from '../model/LostItem'

export class IntentAgent {
  static parse(inputText: string): LostItem {
    const text = inputText.trim()
    const type: ItemType = IntentAgent.detectType(text)
    const category = IntentAgent.extractCategory(text)
    const color = IntentAgent.extractColor(text)
    const location = IntentAgent.extractLocation(text)
    const time = IntentAgent.extractTime(text)

    return {
      id: `local-${Date.now()}`,
      type: type,
      category: category,
      color: color,
      location: location,
      time: time,
      description: text,
      status: 'open'
    }
  }

  private static detectType(text: string): ItemType {
    if (text.includes('捡到') || text.includes('拾到') || text.includes('招领')) {
      return 'found'
    }
    return 'lost'
  }

  private static extractCategory(text: string): string {
    const categories: string[] = ['雨伞', '证件', '校园卡', '充电宝', '钥匙', '耳机', '手机', '钱包', '水杯', '书包']
    for (const c of categories) {
      if (text.includes(c)) {
        return c
      }
    }
    if (text.includes('卡')) {
      return '证件'
    }
    if (text.includes('伞')) {
      return '雨伞'
    }
    return ''
  }

  private static extractColor(text: string): string {
    const colors: string[] = ['黑色', '白色', '蓝色', '红色', '银色', '绿色', '黄色', '灰色', '粉色']
    for (const c of colors) {
      if (text.includes(c)) {
        return c
      }
    }
    return ''
  }

  private static extractLocation(text: string): string {
    const locations: string[] = ['图书馆', '食堂', '教学楼', '体育馆', '宿舍', '小区门口', '操场', '超市', '公园']
    for (const loc of locations) {
      if (text.includes(loc)) {
        return loc
      }
    }
    return ''
  }

  private static extractTime(text: string): string {
    const times: string[] = ['昨天', '今天上午', '今天中午', '今天下午', '今天晚上', '前天']
    for (const t of times) {
      if (text.includes(t)) {
        return t
      }
    }
    if (text.includes('今天')) {
      return '今天'
    }
    return ''
  }
}