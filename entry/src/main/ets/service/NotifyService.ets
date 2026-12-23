import { notificationManager } from '@kit.NotificationKit'
import { common } from '@kit.AbilityKit'

export class NotifyService {
  private static notificationId: number = 1001

  static async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const enabled: boolean = await notificationManager.isNotificationEnabled()
      console.info(`[Notify] enabled before: ${enabled}`)
      if (enabled) {
        return true
      }
      await notificationManager.requestEnableNotification(context)
      const after: boolean = await notificationManager.isNotificationEnabled()
      console.info(`[Notify] enabled after: ${after}`)
      return after
    } catch (err) {
      console.error(`[Notify] request permission failed: ${JSON.stringify(err)}`)
      return false
    }
  }

  static async sendMatchNotification(title: string, text: string): Promise<boolean> {
    try {
      const request: notificationManager.NotificationRequest = {
        id: NotifyService.notificationId++,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: text
          }
        }
      }
      await notificationManager.publish(request)
      console.info('[Notify] publish success')
      return true
    } catch (err) {
      console.error(`[Notify] publish failed: ${JSON.stringify(err)}`)
      return false
    }
  }

  static async cancelAll(): Promise<void> {
    try {
      await notificationManager.cancelAll()
    } catch (err) {
      console.warn(`[Notify] cancel failed: ${JSON.stringify(err)}`)
    }
  }
}