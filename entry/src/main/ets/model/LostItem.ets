export type ItemType = 'lost' | 'found'
export type ItemStatus = 'open' | 'matched' | 'closed'

export interface LostItem {
  id: string
  type: ItemType
  category: string
  color: string
  location: string
  time: string
  description: string
  status: ItemStatus
}

export interface MatchResult {
  item: LostItem
  score: number
  reason: string
}

export function createMockItems(): LostItem[] {
  return [
    {
      id: 'mock-1',
      type: 'found',
      category: '雨伞',
      color: '黑色',
      location: '图书馆',
      time: '昨天',
      description: '图书馆三楼捡到一把黑色长柄雨伞',
      status: 'open'
    },
    {
      id: 'mock-2',
      type: 'found',
      category: '证件',
      color: '蓝色',
      location: '食堂',
      time: '今天中午',
      description: '食堂二楼捡到一张蓝色校园卡',
      status: 'open'
    },
    {
      id: 'mock-3',
      type: 'found',
      category: '电子产品',
      color: '白色',
      location: '教学楼',
      time: '今天上午',
      description: '教学楼 A 座捡到白色充电宝一个',
      status: 'open'
    },
    {
      id: 'mock-4',
      type: 'lost',
      category: '钥匙',
      color: '银色',
      location: '小区门口',
      time: '昨天晚上',
      description: '小区门口丢了一串银色钥匙，挂着小熊挂件',
      status: 'open'
    },
    {
      id: 'mock-5',
      type: 'lost',
      category: '耳机',
      color: '黑色',
      location: '体育馆',
      time: '今天下午',
      description: '体育馆看台丢了黑色无线耳机充电盒',
      status: 'open'
    }
  ]
}