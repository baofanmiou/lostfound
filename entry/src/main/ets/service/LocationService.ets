import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit'
import { geoLocationManager } from '@kit.LocationKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0000
const TAG = 'LocationService'

export interface LocationInfo {
  latitude: number
  longitude: number
  address: string
}

export class LocationService {
  static async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const manager = abilityAccessCtrl.createAtManager()
      const permissions: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION']
      const result = await manager.requestPermissionsFromUser(context, permissions)
      return result.authResults.length > 0 && result.authResults[0] === 0
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'request location permission failed: %{public}s', String(err))
      return false
    }
  }

  static async getApproximateLocation(): Promise<LocationInfo> {
    if (!canIUse('SystemCapability.Location.Location.Core')) {
      throw new Error('设备不支持定位')
    }
    if (!geoLocationManager.isLocationEnabled()) {
      throw new Error('定位服务未开启')
    }
    const request: geoLocationManager.CurrentLocationRequest = {
      priority: geoLocationManager.LocationRequestPriority.LOW_POWER,
      timeoutMs: 15000
    }
    const location = await geoLocationManager.getCurrentLocation(request)
    let address = ''
    if (geoLocationManager.isGeocoderAvailable()) {
      try {
        const addresses = await geoLocationManager.getAddressesFromLocation({
          latitude: location.latitude,
          longitude: location.longitude,
          maxItems: 1,
          locale: 'zh-CN'
        })
        if (addresses.length > 0) {
          address = LocationService.formatAddress(addresses[0])
        }
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'reverse geocode failed: %{public}s', String(err))
      }
    }
    return {
      latitude: location.latitude,
      longitude: location.longitude,
      address: address
    }
  }

  static formatCoordinates(latitude: number, longitude: number): string {
    const latDir = latitude >= 0 ? 'N' : 'S'
    const lonDir = longitude >= 0 ? 'E' : 'W'
    return `${Math.abs(latitude).toFixed(5)}°${latDir} ${Math.abs(longitude).toFixed(5)}°${lonDir}`
  }

  private static formatAddress(address: geoLocationManager.GeoAddress): string {
    if (address.placeName !== undefined && address.placeName.length > 0) {
      return address.placeName
    }
    const parts: string[] = []
    if (address.administrativeArea !== undefined) {
      parts.push(address.administrativeArea)
    }
    if (address.locality !== undefined) {
      parts.push(address.locality)
    }
    if (address.subLocality !== undefined) {
      parts.push(address.subLocality)
    }
    if (address.roadName !== undefined) {
      parts.push(address.roadName)
    }
    if (address.subRoadName !== undefined) {
      parts.push(address.subRoadName)
    }
    return parts.join('')
  }
}
