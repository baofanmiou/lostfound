import { notificationManager } from '@kit.NotificationKit'
import { common, wantAgent, Want } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Constants } from '../common/Constants'

const DOMAIN = 0x0000
const TAG = 'NotifyService'

export class NotifyService {
  private static notificationId: number = 1001

  static async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const enabled: boolean = await notificationManager.isNotificationEnabled()
      hilog.info(DOMAIN, TAG, 'enabled before: %{public}s', String(enabled))
      if (enabled) {
        return true
      }
      await notificationManager.requestEnableNotification(context)
      const after: boolean = await notificationManager.isNotificationEnabled()
      hilog.info(DOMAIN, TAG, 'enabled after: %{public}s', String(after))
      return after
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'request permission failed: %{public}s', String(err))
      return false
    }
  }

  static async sendMatchNotification(title: string, text: string): Promise<boolean> {
    try {
      const want: Want = {
        bundleName: Constants.BUNDLE_NAME,
        abilityName: Constants.ENTRY_ABILITY
      }
      const agentInfo: wantAgent.WantAgentInfo = {
        wants: [want],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 0,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      }
      const agent = await wantAgent.getWantAgent(agentInfo)
      const request: notificationManager.NotificationRequest = {
        id: NotifyService.notificationId++,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: text
          }
        },
        wantAgent: agent
      }
      await notificationManager.publish(request)
      hilog.info(DOMAIN, TAG, 'publish success')
      return true
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'publish failed: %{public}s', String(err))
      return false
    }
  }
}
