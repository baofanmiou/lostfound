import { notificationManager } from '@kit.NotificationKit'
import { common } from '@kit.AbilityKit'

export class NotifyService {
  private static notificationId: number = 1001

  static async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const enabled: boolean = await notificationManager.isNotificationEnabled()
      if (enabled) {
        return true
      }
      await notificationManager.requestEnableNotification(context)
      return await notificationManager.isNotificationEnabled()
    } catch (err) {
      console.warn(`request notification permission failed: ${JSON.stringify(err)}`)
      return false
    }
  }

  static async sendMatchNotification(title: string, text: string): Promise<void> {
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
    } catch (err) {
      console.warn(`publish notification failed: ${JSON.stringify(err)}`)
    }
  }

  static async cancelAll(): Promise<void> {
    try {
      await notificationManager.cancelAll()
    } catch (err) {
      console.warn(`cancel notification failed: ${JSON.stringify(err)}`)
    }
  }
}