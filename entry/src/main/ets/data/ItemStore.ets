import { preferences } from '@kit.ArkData'
import { common } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { createSeedItems, ItemStatus, LostItem } from '../model/LostItem'

const DOMAIN = 0x0000
const TAG = 'ItemStore'
const PREF_NAME = 'lostfound_store'
const ITEMS_KEY = 'items_v1'

export class ItemStore {
  private static prefs: preferences.Preferences | undefined = undefined
  private static initPromise: Promise<void> | undefined = undefined
  private static items: LostItem[] = []

  static init(context: common.Context): Promise<void> {
    if (ItemStore.initPromise !== undefined) {
      return ItemStore.initPromise
    }
    ItemStore.initPromise = ItemStore.load(context)
    return ItemStore.initPromise
  }

  private static async load(context: common.Context): Promise<void> {
    let loaded: LostItem[] = []
    try {
      ItemStore.prefs = await preferences.getPreferences(context, PREF_NAME)
      const raw = await ItemStore.prefs.get(ITEMS_KEY, '') as string
      if (raw.length > 0) {
        const parsed = JSON.parse(raw) as LostItem[]
        if (Array.isArray(parsed)) {
          loaded = parsed.map((item: LostItem) => ItemStore.normalize(item))
        }
      } else {
        loaded = createSeedItems()
        await ItemStore.persist(loaded)
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'load items failed: %{public}s', JSON.stringify(err))
      loaded = createSeedItems()
    }
    ItemStore.items = loaded
    AppStorage.setOrCreate<LostItem[]>('items', loaded)
    hilog.info(DOMAIN, TAG, 'loaded %{public}d items', loaded.length)
  }

  private static normalize(item: LostItem): LostItem {
    return {
      id: item.id,
      type: item.type === 'found' ? 'found' : 'lost',
      category: item.category ?? '',
      color: item.color ?? '',
      location: item.location ?? '',
      latitude: item.latitude ?? 0,
      longitude: item.longitude ?? 0,
      locatedAddress: item.locatedAddress ?? '',
      time: item.time ?? '',
      description: item.description ?? '',
      photoPath: item.photoPath ?? '',
      imageSummary: item.imageSummary ?? '',
      contact: item.contact ?? '',
      status: item.status === 'closed' ? 'closed' : (item.status === 'matched' ? 'matched' : 'open'),
      createdAt: item.createdAt ?? Date.now(),
      mine: item.mine ?? !item.id.startsWith('seed-')
    }
  }

  private static async persist(items: LostItem[]): Promise<void> {
    if (ItemStore.prefs === undefined) {
      return
    }
    try {
      await ItemStore.prefs.put(ITEMS_KEY, JSON.stringify(items))
      await ItemStore.prefs.flush()
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'persist items failed: %{public}s', JSON.stringify(err))
    }
  }

  static getItems(): LostItem[] {
    return ItemStore.items
  }

  static getById(id: string): LostItem | undefined {
    return ItemStore.items.find(item => item.id === id)
  }

  static async add(item: LostItem): Promise<void> {
    const next: LostItem[] = [item]
    for (const existing of ItemStore.items) {
      next.push(existing)
    }
    ItemStore.items = next
    AppStorage.setOrCreate<LostItem[]>('items', next)
    await ItemStore.persist(next)
  }

  static async update(item: LostItem): Promise<void> {
    const next: LostItem[] = []
    let found = false
    for (const existing of ItemStore.items) {
      if (existing.id === item.id) {
        found = true
        next.push(item)
      } else {
        next.push(existing)
      }
    }
    if (found) {
      ItemStore.items = next
      AppStorage.setOrCreate<LostItem[]>('items', next)
      await ItemStore.persist(next)
    }
  }

  static async remove(id: string): Promise<LostItem | undefined> {
    let removed: LostItem | undefined = undefined
    const next: LostItem[] = []
    for (const existing of ItemStore.items) {
      if (existing.id === id) {
        removed = existing
      } else {
        next.push(existing)
      }
    }
    if (removed !== undefined) {
      ItemStore.items = next
      AppStorage.setOrCreate<LostItem[]>('items', next)
      await ItemStore.persist(next)
    }
    return removed
  }

  static async setStatus(id: string, status: ItemStatus): Promise<LostItem | undefined> {
    const next: LostItem[] = []
    let updated: LostItem | undefined = undefined
    for (const existing of ItemStore.items) {
      if (existing.id === id) {
        const changed: LostItem = {
          id: existing.id,
          type: existing.type,
          category: existing.category,
          color: existing.color,
          location: existing.location,
          latitude: existing.latitude,
          longitude: existing.longitude,
          locatedAddress: existing.locatedAddress,
          time: existing.time,
          description: existing.description,
          photoPath: existing.photoPath,
          imageSummary: existing.imageSummary,
          contact: existing.contact,
          status: status,
          createdAt: existing.createdAt,
          mine: existing.mine
        }
        updated = changed
        next.push(changed)
      } else {
        next.push(existing)
      }
    }
    if (updated !== undefined) {
      ItemStore.items = next
      AppStorage.setOrCreate<LostItem[]>('items', next)
      await ItemStore.persist(next)
    }
    return updated
  }
}
