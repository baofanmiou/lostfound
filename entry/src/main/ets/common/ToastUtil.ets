import { UIContext } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0000
const TAG = 'ToastUtil'

export class ToastUtil {
  static show(uiContext: UIContext, message: string): void {
    try {
      uiContext.getPromptAction().showToast({ message: message })
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'showToast failed: %{public}s', String(err))
    }
  }
}
