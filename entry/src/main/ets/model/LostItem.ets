export type ItemType = 'lost' | 'found'
export type ItemStatus = 'open' | 'matched' | 'closed'

export interface LostItem {
  id: string
  type: ItemType
  category: string
  color: string
  location: string
  latitude: number
  longitude: number
  locatedAddress: string
  time: string
  description: string
  photoPath: string
  imageSummary: string
  contact: string
  status: ItemStatus
  createdAt: number
  mine: boolean
}

export interface MatchResult {
  item: LostItem
  score: number
  reason: string
}

export function createSeedItems(): LostItem[] {
  const now = Date.now()
  return [
    {
      id: 'seed-1',
      type: 'found',
      category: '雨伞',
      color: '黑色',
      location: '图书馆',
      latitude: 0,
      longitude: 0,
      locatedAddress: '',
      time: '昨天',
      description: '图书馆三楼捡到一把黑色长柄雨伞',
      photoPath: '',
      imageSummary: '',
      contact: '图书馆服务台',
      status: 'open',
      createdAt: now - 60 * 60 * 1000,
      mine: false
    },
    {
      id: 'seed-2',
      type: 'found',
      category: '证件',
      color: '蓝色',
      location: '食堂',
      latitude: 0,
      longitude: 0,
      locatedAddress: '',
      time: '今天中午',
      description: '食堂二楼捡到一张蓝色校园卡',
      photoPath: '',
      imageSummary: '',
      contact: '食堂服务台',
      status: 'open',
      createdAt: now - 2 * 60 * 60 * 1000,
      mine: false
    },
    {
      id: 'seed-3',
      type: 'found',
      category: '电子产品',
      color: '白色',
      location: '教学楼',
      latitude: 0,
      longitude: 0,
      locatedAddress: '',
      time: '今天上午',
      description: '教学楼 A 座捡到白色充电宝一个',
      photoPath: '',
      imageSummary: '',
      contact: '教学楼值班室',
      status: 'open',
      createdAt: now - 3 * 60 * 60 * 1000,
      mine: false
    },
    {
      id: 'seed-4',
      type: 'lost',
      category: '钥匙',
      color: '银色',
      location: '小区门口',
      latitude: 0,
      longitude: 0,
      locatedAddress: '',
      time: '昨天晚上',
      description: '小区门口丢了一串银色钥匙，挂着小熊挂件',
      photoPath: '',
      imageSummary: '',
      contact: '失主：138****1234',
      status: 'open',
      createdAt: now - 4 * 60 * 60 * 1000,
      mine: false
    },
    {
      id: 'seed-5',
      type: 'lost',
      category: '耳机',
      color: '黑色',
      location: '体育馆',
      latitude: 0,
      longitude: 0,
      locatedAddress: '',
      time: '今天下午',
      description: '体育馆看台丢了黑色无线耳机充电盒',
      photoPath: '',
      imageSummary: '',
      contact: '失主：139****5678',
      status: 'open',
      createdAt: now - 5 * 60 * 60 * 1000,
      mine: false
    }
  ]
}
