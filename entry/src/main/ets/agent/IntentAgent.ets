import { AgentIntent } from './AgentTypes'
import { ItemType } from '../model/LostItem'

export class IntentAgent {
  static parse(inputText: string): AgentIntent {
    const text = inputText.trim()
    return {
      type: IntentAgent.detectType(text),
      category: IntentAgent.extractCategory(text),
      color: IntentAgent.extractColor(text),
      location: IntentAgent.extractLocation(text),
      time: IntentAgent.extractTime(text),
      description: text,
      imageSummary: '',
      visionUsed: false,
      source: 'local'
    }
  }

  static detectType(text: string): ItemType {
    if (text.includes('捡到') || text.includes('拾到') || text.includes('招领') ||
      text.includes('捡了') || text.includes('捡的')) {
      return 'found'
    }
    return 'lost'
  }

  static extractCategory(text: string): string {
    if (text.includes('雨伞') || text.includes('伞')) {
      return '雨伞'
    }
    if (text.includes('耳机') || text.includes('耳塞')) {
      return '耳机'
    }
    if (text.includes('钥匙')) {
      return '钥匙'
    }
    if (text.includes('钱包')) {
      return '钱包'
    }
    if (text.includes('水杯') || text.includes('杯子') || text.includes('水瓶')) {
      return '水杯'
    }
    if (text.includes('书包') || text.includes('背包')) {
      return '书包'
    }
    if (text.includes('证件') || text.includes('校园卡') || text.includes('一卡通') ||
      text.includes('身份证') || text.includes('学生证')) {
      return '证件'
    }
    if (text.includes('电子产品') || text.includes('电子设备') || text.includes('充电宝') ||
      text.includes('手机') || text.includes('电脑') || text.includes('平板') || text.includes('充电器')) {
      return '电子产品'
    }
    if (text.includes('卡')) {
      return '证件'
    }
    return ''
  }

  static extractColor(text: string): string {
    const colors: string[] = ['黑色', '白色', '蓝色', '红色', '银色', '绿色', '黄色', '灰色', '粉色', '紫色', '橙色', '棕色']
    for (const c of colors) {
      if (text.includes(c)) {
        return c
      }
    }
    const shortColors: string[] = ['黑', '白', '蓝', '红', '银', '绿', '黄', '灰', '粉', '紫', '橙', '棕']
    for (const c of shortColors) {
      if (text.includes(c)) {
        return `${c}色`
      }
    }
    return ''
  }

  static extractLocation(text: string): string {
    const locations: string[] = ['图书馆', '食堂', '教学楼', '体育馆', '宿舍', '小区门口', '操场',
      '超市', '公园', '实验室', '自习室', '报告厅', '校门口', '快递站']
    for (const loc of locations) {
      if (text.includes(loc)) {
        return loc
      }
    }
    return ''
  }

  static extractTime(text: string): string {
    if (text.includes('刚刚') || text.includes('刚才')) {
      return '刚刚'
    }
    const times: string[] = ['昨天晚上', '昨天上午', '昨天下午', '今天上午', '今天中午', '今天下午', '今天晚上',
      '前天', '昨天', '今天']
    for (const t of times) {
      if (text.includes(t)) {
        return t
      }
    }
    return ''
  }

  static normalizeCategory(raw: string): string {
    const text = raw.trim()
    if (text.length === 0) {
      return ''
    }
    const mapped = IntentAgent.extractCategory(text)
    return mapped.length > 0 ? mapped : text
  }

  static normalizeColor(raw: string): string {
    const text = raw.trim()
    if (text.length === 0) {
      return ''
    }
    const mapped = IntentAgent.extractColor(text)
    return mapped.length > 0 ? mapped : text
  }
}
