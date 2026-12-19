import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LOG_DOMAIN, LOG_TAG } from './Constants';

/**
 * 开屏期间状态栏底色：
 * 取 splash_bg.png 顶部实测均色（浅 #E8EBF9 / 深 #4D3D7D），
 * 使状态栏与开屏背景连成一整块，不出现分界条。
 */
export const SPLASH_STATUS_BAR_LIGHT: string = '#FFE8EBF9';
export const SPLASH_STATUS_BAR_DARK: string = '#FF4D3D7D';

/** 深浅两种底色对应的状态栏图标颜色 */
const STATUS_CONTENT_DARK: string = '#FF1F1F26';
const STATUS_CONTENT_LIGHT: string = '#FFFFFFFF';

export function applySystemBarColor(mainWindow: window.Window, statusBarColor: string, dark: boolean): void {
  const properties: window.SystemBarProperties = {
    statusBarColor: statusBarColor,
    statusBarContentColor: dark ? STATUS_CONTENT_LIGHT : STATUS_CONTENT_DARK,
  };
  try {
    mainWindow.setWindowSystemBarProperties(properties).catch((error: BusinessError) => {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `Failed to set system bar properties: ${JSON.stringify(error)}`);
    });
  } catch (error) {
    hilog.warn(LOG_DOMAIN, LOG_TAG, `System bar properties unavailable: ${JSON.stringify(error)}`);
  }
}

/** 启动阶段（开屏未结束）使用 */
export function applySplashSystemBar(mainWindow: window.Window, dark: boolean): void {
  applySystemBarColor(mainWindow, dark ? SPLASH_STATUS_BAR_DARK : SPLASH_STATUS_BAR_LIGHT, dark);
}

/** 页面阶段使用：状态栏跟随页面底色 */
export function applyPageSystemBar(context: common.Context, pageColor: string, dark: boolean): void {
  window.getLastWindow(context).then((mainWindow: window.Window) => {
    applySystemBarColor(mainWindow, pageColor, dark);
  }).catch((error: BusinessError) => {
    hilog.warn(LOG_DOMAIN, LOG_TAG, `Failed to get last window: ${JSON.stringify(error)}`);
  });
}
