import { common, Want } from '@kit.AbilityKit';
import { commonEventManager } from '@kit.BasicServicesKit';
import { vpnExtension } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  Failure,
  failureFromStatus,
  permissionFailure,
  softwareFailure,
} from '../common/Failure';
import { BUNDLE_NAME, LOG_DOMAIN, LOG_TAG, VpnState } from '../common/Constants';
import { t } from '../common/I18n';
import { VpnStatusSnapshot, VpnStatusStore } from '../common/VpnStatusStore';

const VPN_ABILITY: string = 'FlClashVpnAbility';
const START_TIMEOUT_MS: number = 18000;

export interface VpnStartResult {
  ok: boolean;
  failure?: Failure;
}

/**
 * Starts the VPN extension and waits for a definitive tunnel outcome.
 * The consent callback only fires when the user actually taps the dialog: a
 * remembered authorization produces no callback. The extension's own status
 * event is therefore the authoritative RUNNING/FAILED signal; the consent
 * callback is only used to report an explicit denial early.
 */
export class VpnController {
  private static observer: vpnExtension.VpnObserver | undefined;

  private static getObserver(): vpnExtension.VpnObserver {
    if (VpnController.observer === undefined) {
      VpnController.observer = vpnExtension.createVpnObserver();
    }
    return VpnController.observer;
  }

  static async start(context: common.Context, profilePath: string = ''): Promise<VpnStartResult> {
    const want: Want = {
      bundleName: BUNDLE_NAME,
      abilityName: VPN_ABILITY,
      parameters: {
        'profilePath': profilePath,
      },
    };

    const observer = VpnController.getObserver();
    let statusSubscriber: commonEventManager.CommonEventSubscriber | undefined;
    let authTimer: number = -1;
    let settled: boolean = false;
    let resolveStart: (value: VpnStartResult) => void = (): void => {};
    let settle: (outcome: VpnStartResult) => void = (): void => {};

    const cleanup = (): void => {
      if (authTimer >= 0) {
        clearTimeout(authTimer);
      }
      try {
        observer.offAuthorizationResult();
      } catch (error) {
        hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN observer cleanup: ${JSON.stringify(error)}`);
      }
      if (statusSubscriber !== undefined) {
        VpnStatusStore.unsubscribe(statusSubscriber);
      }
    };

    const started = new Promise<VpnStartResult>(
      (resolve: (value: VpnStartResult) => void): void => {
        resolveStart = resolve;
        authTimer = setTimeout((): void => {
          settle({
            ok: false,
            failure: softwareFailure(t('vpn.timeoutTitle'), t('vpn.timeoutDetail')),
          });
        }, START_TIMEOUT_MS);
      });

    settle = (outcome: VpnStartResult): void => {
      if (settled) {
        return;
      }
      settled = true;
      cleanup();
      resolveStart(outcome);
    };

    statusSubscriber = VpnStatusStore.subscribe((snapshot: VpnStatusSnapshot): void => {
      if (snapshot.state === VpnState.RUNNING) {
        settle({ ok: true });
      } else if (snapshot.state === VpnState.FAILED) {
        settle({
          ok: false,
          failure: failureFromStatus(snapshot.message, snapshot.kind),
        });
      }
    });

    observer.onAuthorizationResult((result: boolean): void => {
      if (result) {
        hilog.info(LOG_DOMAIN, LOG_TAG, 'VPN consent granted; waiting for tunnel status');
      } else {
        settle({ ok: false, failure: permissionFailure(t('vpn.denied')) });
      }
    });

    try {
      await vpnExtension.startVpnExtensionAbility(want);
      const outcome = await started;
      hilog.info(LOG_DOMAIN, LOG_TAG, `VPN start outcome: ${outcome.ok}`);
      return outcome;
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `VPN start failed: ${JSON.stringify(error)}`);
      settle({
        ok: false,
        failure: softwareFailure(t('vpn.startExtensionFailed'), JSON.stringify(error)),
      });
      return await started;
    }
  }

  static async stop(context: common.Context): Promise<boolean> {
    const want: Want = {
      bundleName: BUNDLE_NAME,
      abilityName: VPN_ABILITY,
    };
    try {
      await vpnExtension.stopVpnExtensionAbility(want);
      hilog.info(LOG_DOMAIN, LOG_TAG, 'VPN extension stop requested');
      return true;
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `VPN stop failed: ${JSON.stringify(error)}`);
      return false;
    }
  }
}
