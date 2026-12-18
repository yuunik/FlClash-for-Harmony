import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
import { FailureKind } from './Failure';
import { BUNDLE_NAME, VpnState } from './Constants';

const VPN_STATUS_EVENT: string = 'com.follow.clash.ohos.vpn.STATUS';

interface VpnStatusWire {
  message: string;
  kind: string;
}

export interface VpnStatusSnapshot {
  state: VpnState;
  message: string;
  kind: FailureKind | '';
}

export class VpnStatusStore {
  private static parseState(value: number | undefined): VpnState {
    switch (value) {
      case VpnState.STARTING:
        return VpnState.STARTING;
      case VpnState.RUNNING:
        return VpnState.RUNNING;
      case VpnState.STOPPING:
        return VpnState.STOPPING;
      case VpnState.FAILED:
        return VpnState.FAILED;
      default:
        return VpnState.STOPPED;
    }
  }

  private static parseKind(value: string): FailureKind | '' {
    switch (value) {
      case FailureKind.Config:
        return FailureKind.Config;
      case FailureKind.Software:
        return FailureKind.Software;
      case FailureKind.Permission:
        return FailureKind.Permission;
      case FailureKind.Network:
        return FailureKind.Network;
      case FailureKind.User:
        return FailureKind.User;
      default:
        return '';
    }
  }

  static publish(state: VpnState, message: string,
    kind: FailureKind | '' = ''): Promise<void> {
    const wire: VpnStatusWire = { message: message, kind: kind };
    return new Promise<void>((resolve: () => void, reject: (error: BusinessError) => void): void => {
      commonEventManager.publish(VPN_STATUS_EVENT, {
        code: state,
        data: JSON.stringify(wire),
        bundleName: BUNDLE_NAME,
        isOrdered: false,
      }, (error: BusinessError): void => {
        if (error) {
          reject(error);
        } else {
          resolve();
        }
      });
    });
  }

  static subscribe(callback: (snapshot: VpnStatusSnapshot) => void): commonEventManager.CommonEventSubscriber {
    const subscriber = commonEventManager.createSubscriberSync({
      events: [VPN_STATUS_EVENT],
      publisherBundleName: BUNDLE_NAME,
    });
    commonEventManager.subscribe(subscriber,
      (error: BusinessError, data: commonEventManager.CommonEventData): void => {
        if (error || data === undefined) {
          return;
        }
        const raw = typeof data.data === 'string' ? data.data : '';
        let message = raw;
        let kind: FailureKind | '' = '';
        if (raw.length > 0 && raw.startsWith('{')) {
          try {
            const wire = JSON.parse(raw) as VpnStatusWire;
            if (typeof wire.message === 'string') {
              message = wire.message;
              kind = VpnStatusStore.parseKind(wire.kind);
            }
          } catch (_error) {
            // Plain-text status from an older build is still readable.
          }
        }
        callback({
          state: VpnStatusStore.parseState(data.code),
          message: message,
          kind: kind,
        });
      });
    return subscriber;
  }

  static unsubscribe(subscriber: commonEventManager.CommonEventSubscriber): void {
    commonEventManager.unsubscribe(subscriber);
  }
}
