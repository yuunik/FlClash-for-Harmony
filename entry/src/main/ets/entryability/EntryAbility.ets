import { AbilityConstant, bundleManager, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LOG_DOMAIN, LOG_TAG, MISSION_LABEL } from '../common/Constants';
import { syncLanguage } from '../common/I18n';
import { applySplashSystemBar } from '../common/SystemBar';
import { AppStateStore } from '../store/AppStateStore';

export default class EntryAbility extends UIAbility {
  private appliedIconDark?: boolean;
  private mainWindow?: window.Window;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility onCreate');
    syncLanguage(this.context.config.language);
    this.context.setMissionLabel(MISSION_LABEL).catch((error: BusinessError) => {
      hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to set mission label: ${JSON.stringify(error)}`);
    });
    const isDark = this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    const store = AppStateStore.getInstance();
    store.setSystemDark(isDark);
    store.prepare(this.context);
  }

  private applyAppIcon(colorMode: ConfigurationConstant.ColorMode): void {
    const isDark = colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    if (this.appliedIconDark === isDark) {
      return;
    }
    this.appliedIconDark = isDark;
    try {
      bundleManager.setAlternateIcon(isDark ? '' : 'light').catch((error: BusinessError): void => {
        hilog.warn(LOG_DOMAIN, LOG_TAG, `setAlternateIcon failed: ${JSON.stringify(error)}`);
      });
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `setAlternateIcon unavailable: ${JSON.stringify(error)}`);
    }
  }

  onConfigurationUpdate(newConfig: Configuration): void {
    if (newConfig.language !== undefined && newConfig.language.length > 0) {
      syncLanguage(newConfig.language);
    }
    if (newConfig.colorMode !== undefined) {
      const isDark = newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      AppStateStore.getInstance().setSystemDark(isDark);
      this.applyAppIcon(newConfig.colorMode);
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility onWindowStageCreate');
    try {
      const mainWindow = windowStage.getMainWindowSync();
      this.mainWindow = mainWindow;
      // 开屏阶段状态栏直接取开屏背景顶部颜色，保证背景一直填充到状态栏且没有分界条
      const isDark = this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      applySplashSystemBar(mainWindow, isDark);
      mainWindow.setSpecificSystemBarEnabled('navigationIndicator', false).catch((error: BusinessError) => {
        hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to hide navigation indicator: ${JSON.stringify(error)}`);
      });
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to get main window: ${JSON.stringify(error)}`);
    }
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(LOG_DOMAIN, LOG_TAG,
          `Failed to load content: ${JSON.stringify(err)}`);
        return;
      }
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Content loaded');
      this.applyAppIcon(this.context.config.colorMode ?? ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    });
  }

  onForeground(): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility onForeground');
    const store = AppStateStore.getInstance();
    if (store.isInitialized()) {
      store.refresh();
    }
  }

  onBackground(): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility onBackground');
  }

  onDestroy(): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility onDestroy');
  }
}
