import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { ItemStore } from '../data/ItemStore';
import { SettingsService } from '../service/SettingsService';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  private windowStage: window.WindowStage | undefined = undefined;
  private pendingPublish: boolean = false;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    this.pendingPublish = EntryAbility.isPublishWant(want);
    ItemStore.init(this.context).catch((err: Error) => {
      hilog.error(DOMAIN, 'testTag', 'init item store failed: %{public}s', err.message);
    });
    SettingsService.init(this.context).catch((err: Error) => {
      hilog.error(DOMAIN, 'testTag', 'init settings failed: %{public}s', err.message);
    });
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    if (EntryAbility.isPublishWant(want)) {
      this.openPublishPage();
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');
    this.windowStage = windowStage;

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      if (this.pendingPublish) {
        this.pendingPublish = false;
        this.openPublishPage();
      }
    });

    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    this.windowStage = undefined;
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  private static isPublishWant(want: Want): boolean {
    const parameters = want.parameters;
    if (parameters === undefined) {
      return false;
    }
    const targetPage = parameters['targetPage'];
    return targetPage !== undefined && String(targetPage) === 'publish';
  }

  private async openPublishPage(): Promise<void> {
    if (this.windowStage === undefined) {
      return;
    }
    try {
      const mainWindow = this.windowStage.getMainWindowSync();
      await mainWindow.getUIContext().getRouter().pushUrl({ url: 'pages/Publish' });
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'open publish page failed: %{public}s', String(err));
    }
  }
}
