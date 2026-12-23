import { formBindingData, FormExtensionAbility, formInfo } from '@kit.FormKit'
import { Want } from '@kit.AbilityKit'

export default class PublishFormAbility extends FormExtensionAbility {
  onAddForm(want: Want) {
    return formBindingData.createFormBindingData('')
  }

  onAcquireFormState(want: Want) {
    return formInfo.FormState.READY
  }
}
