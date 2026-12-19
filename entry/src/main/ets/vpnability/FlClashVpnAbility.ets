import { Want } from '@kit.AbilityKit';
import { VpnExtensionAbility, vpnExtension } from '@kit.NetworkKit';
import { connection } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  BUNDLE_NAME,
  LOG_DOMAIN,
  LOG_TAG,
  TUN_ADDRESS,
  TUN_PREFIX,
  TUN_MTU,
  TUN_DNS,
  TUN_ROUTE,
  TUN_ROUTE_PREFIX,
  TUN_ADDRESS6,
  TUN_PREFIX6,
  TUN_DNS6,
  TUN_ROUTE6,
  VpnState,
} from '../common/Constants';
import {
  Failure,
  configFailure,
  failureFromException,
  formatFailure,
  softwareFailure,
} from '../common/Failure';
import { CoreBridge } from '../core/CoreBridge';
import { ProfileManager } from '../core/ProfileManager';
import { ProfileInfo } from '../model/Models';
import { VpnStatusStore } from '../common/VpnStatusStore';
import { syncLanguage, t } from '../common/I18n';

interface TunStartConfig {
  address: string;
  dns: string;
  mtu: number;
  stack: string;
  mixedPort: number;
  allowLan: boolean;
  profilePath: string;
}

export default class FlClashVpnAbility extends VpnExtensionAbility {
  private vpnConnection?: vpnExtension.VpnConnection;
  private tunFd: number = -1;

  onCreate(want: Want): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'FlClashVpnAbility onCreate');
    try {
      syncLanguage(this.context.config.language);
    } catch (err) {
      syncLanguage();
    }
    const profilePath = want.parameters?.['profilePath'] as string | undefined;
    this.establish(profilePath);
  }

  onDestroy(): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, 'FlClashVpnAbility onDestroy');
    this.teardown();
  }

  private async publishFailure(failure: Failure): Promise<void> {
    await VpnStatusStore.publish(VpnState.FAILED, formatFailure(failure), failure.kind);
  }

  private resolveActiveProfilePath(explicitPath?: string): string {
    if (explicitPath !== undefined && explicitPath.length > 0) {
      return explicitPath;
    }
    const profiles = ProfileManager.loadProfiles(this.context);
    const active = profiles.find((item: ProfileInfo) => item.current);
    if (active !== undefined) {
      return active.path;
    }
    return profiles.length > 0 ? profiles[0].path : '';
  }

  private async establish(explicitProfilePath?: string): Promise<void> {
    const context = this.context;
    await VpnStatusStore.publish(VpnState.STARTING, t('vpn.startingStatus'));
    const bridge = CoreBridge.getInstance();
    try {
      const init = bridge.initWithContext(context);
      if (!init.ok) {
        await this.publishFailure(
          init.failure ?? softwareFailure(t('err.coreInit')),
        );
        return;
      }

      const profilePath = this.resolveActiveProfilePath(explicitProfilePath);
      if (profilePath.length === 0) {
        await this.publishFailure(
          configFailure(t('diag.noProfile'), t('diag.noProfileDetail')),
        );
        return;
      }
      const settings = ProfileManager.loadSettings(context);
      const reloaded = bridge.reloadConfig(profilePath, settings);
      hilog.info(LOG_DOMAIN, LOG_TAG, `VPN reloadConfig(${profilePath}) -> ${reloaded.ok}`);
      if (!reloaded.ok) {
        await this.publishFailure(
          reloaded.failure ?? configFailure(t('err.configLoad')),
        );
        return;
      }

      const selections = ProfileManager.loadSelectedProxies(context);
      for (const group of Object.keys(selections)) {
        const proxyName = selections[group];
        if (proxyName !== undefined && proxyName.length > 0) {
          const changed = bridge.changeProxy(group, proxyName);
          if (!changed.ok) {
            hilog.warn(LOG_DOMAIN, LOG_TAG, `saved proxy selection failed: ${group} -> ${proxyName}`);
          }
        }
      }

      const vpnConnection = vpnExtension.createVpnConnection(context);
      const linkAddress: connection.LinkAddress = {
        address: { address: TUN_ADDRESS, family: 1 },
        prefixLength: TUN_PREFIX,
      };
      const linkAddress6: connection.LinkAddress = {
        address: { address: TUN_ADDRESS6, family: 2 },
        prefixLength: TUN_PREFIX6,
      };
      const route: connection.RouteInfo = {
        'interface': '',
        destination: {
          address: { address: TUN_ROUTE, family: 1 },
          prefixLength: TUN_ROUTE_PREFIX,
        },
        gateway: { address: TUN_ADDRESS, family: 1 },
        hasGateway: false,
        isDefaultRoute: true,
      };
      // Without a v6 default route, DNS to an IPv6 resolver and v6 traffic
      // leave outside the TUN and receive poisoned answers.
      const route6: connection.RouteInfo = {
        'interface': '',
        destination: {
          address: { address: TUN_ROUTE6, family: 2 },
          prefixLength: 0,
        },
        gateway: { address: TUN_ADDRESS6, family: 2 },
        hasGateway: false,
        isDefaultRoute: true,
      };
      const bundleList = settings.accessControlBundles
        .split('\n')
        .map((b: string) => b.trim())
        .filter((b: string) => b.length > 0);
      const isWhitelist = settings.accessControlEnable && settings.accessControlMode === 'whitelist';
      const trustedApps = isWhitelist
        ? bundleList.filter((b: string) => b !== BUNDLE_NAME)
        : undefined;
      let blockedApps: string[] | undefined = undefined;
      if (!isWhitelist) {
        const list = settings.accessControlEnable ? bundleList.slice() : [];
        if (!list.includes(BUNDLE_NAME)) {
          list.push(BUNDLE_NAME);
        }
        blockedApps = list;
      }
      const config: vpnExtension.VpnConfig = {
        addresses: settings.ipv6 ? [linkAddress, linkAddress6] : [linkAddress],
        routes: settings.ipv6 ? [route, route6] : [route],
        dnsAddresses: settings.ipv6 ? [TUN_DNS, TUN_DNS6] : [TUN_DNS],
        mtu: TUN_MTU,
        isIPv4Accepted: true,
        isIPv6Accepted: settings.ipv6,
        isBlocking: false,
        trustedApplications: trustedApps !== undefined && trustedApps.length > 0
          ? trustedApps
          : undefined,
        blockedApplications: blockedApps,
      };

      let processProtected = false;
      try {
        await vpnConnection.protectProcessNet();
        processProtected = true;
        hilog.info(LOG_DOMAIN, LOG_TAG, 'VPN protectProcessNet succeeded');
      } catch (error) {
        hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN protectProcessNet skipped: ${JSON.stringify(error)}`);
      }

      let fd: number;
      try {
        fd = await vpnConnection.create(config);
      } catch (error) {
        await this.publishFailure(failureFromException(error as Object, t('vpn.createFailed')));
        return;
      }
      this.vpnConnection = vpnConnection;
      this.tunFd = fd;
      hilog.info(LOG_DOMAIN, LOG_TAG, `VPN established, tunFd=${fd}`);

      if (processProtected) {
        bridge.clearSocketProtector();
      } else {
        const protector = bridge.setSocketProtector((socketFd: number): Promise<void> => {
          const startedAt = Date.now();
          const task = vpnConnection.protect(socketFd);
          task.then(
            () => {
              hilog.info(LOG_DOMAIN, LOG_TAG, `protect fd=${socketFd} ok in ${Date.now() - startedAt}ms`);
            },
            (error: Object) => {
              hilog.error(LOG_DOMAIN, LOG_TAG, `protect fd=${socketFd} failed: ${JSON.stringify(error)}`);
            },
          );
          return task;
        });
        if (!protector.ok) {
          await vpnConnection.destroy().catch(() => {});
          this.vpnConnection = undefined;
          this.tunFd = -1;
          await this.publishFailure(
            protector.failure ?? softwareFailure(t('core.protectorFailed')),
          );
          return;
        }
      }

      const tunConfig: TunStartConfig = {
        address: settings.ipv6
          ? `${TUN_ADDRESS}/${TUN_PREFIX},${TUN_ADDRESS6}/${TUN_PREFIX6}`
          : `${TUN_ADDRESS}/${TUN_PREFIX}`,
        dns: settings.ipv6 ? `${TUN_DNS},${TUN_DNS6}` : TUN_DNS,
        mtu: TUN_MTU,
        stack: 'mips',
        mixedPort: settings.mixedPort,
        allowLan: settings.allowLan,
        profilePath: profilePath,
      };
      const started = bridge.startTun(fd, JSON.stringify(tunConfig));
      hilog.info(LOG_DOMAIN, LOG_TAG, `CoreBridge.startTun -> ${started.ok}`);
      if (!started.ok) {
        bridge.clearSocketProtector();
        await vpnConnection.destroy().catch(() => {});
        this.vpnConnection = undefined;
        this.tunFd = -1;
        await this.publishFailure(
          started.failure ?? softwareFailure(t('core.tunFailed')),
        );
        return;
      }
      await VpnStatusStore.publish(VpnState.RUNNING, t('vpn.connected'))
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `VPN establish failed: ${JSON.stringify(error)}`);
      await this.publishFailure(
        failureFromException(error as Object, t('err.vpnStartFailed')),
      );
    }
  }

  private async teardown(): Promise<void> {
    try {
      CoreBridge.getInstance().stopTun();
      CoreBridge.getInstance().clearSocketProtector();
      if (this.vpnConnection !== undefined) {
        await this.vpnConnection.destroy();
        hilog.info(LOG_DOMAIN, LOG_TAG, 'VPN destroyed');
      }
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `VPN teardown failed: ${JSON.stringify(error)}`);
    } finally {
      this.vpnConnection = undefined;
      this.tunFd = -1;
      await VpnStatusStore.publish(VpnState.STOPPED, '');
    }
  }
}
