import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { commonEventManager } from '@kit.BasicServicesKit';
import { connection } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CoreBridge, ExitIpResult, PatchConfigPayload } from '../core/CoreBridge';
import { ProfileManager } from '../core/ProfileManager';
import {
  configFailure,
  Failure,
  FailureKind,
  formatFailure,
  networkFailure,
  softwareFailure,
} from '../common/Failure';
import { CoreMethodName, LOG_DOMAIN, LOG_TAG, VpnState } from '../common/Constants';
import { OutboundMode } from '../common/FlTheme';
import { t } from '../common/I18n';
import { VpnStatusSnapshot, VpnStatusStore } from '../common/VpnStatusStore';
import {
  AppSettings,
  AppSettingsPatch,
  AppState,
  ProfileInfo,
  ProxyGroup,
  ProxyNode,
  ServiceCheckState,
  ServiceTargetDef,
  Traffic,
  UNTESTED_PROXY_DELAY,
} from '../model/Models';

type StateListener = () => void;

const MAX_TRAFFIC_SAMPLES: number = 36;

export const SERVICE_TARGETS: ServiceTargetDef[] = [
  { id: 'google', label: 'Google', icon: 'google', url: 'https://www.google.com/generate_204' },
  { id: 'github', label: 'GitHub', icon: 'github', url: 'https://github.com/' },
  { id: 'youtube', label: 'YouTube', icon: 'youtube', url: 'https://www.youtube.com/' },
  { id: 'chatgpt', label: 'ChatGPT', icon: 'openai', url: 'https://chatgpt.com/' },
  { id: 'claude', label: 'Claude', icon: 'claude', url: 'https://claude.ai/' },
  { id: 'gemini', label: 'Gemini', icon: 'gemini', url: 'https://gemini.google.com/' },
  { id: 'netflix', label: 'Netflix', icon: 'netflix', url: 'https://www.netflix.com/title/81280792' },
  { id: 'disney-plus', label: 'Disney+', icon: 'disneyplus', url: 'https://www.disneyplus.com/' },
  { id: 'prime-video', label: 'Prime Video', icon: 'primevideo', url: 'https://www.primevideo.com/' },
  { id: 'spotify', label: 'Spotify', icon: 'spotify', url: 'https://open.spotify.com/' },
  { id: 'tiktok', label: 'TikTok', icon: 'tiktok', url: 'https://www.tiktok.com/' },
  { id: 'discord', label: 'Discord', icon: 'discord', url: 'https://discord.com/' },
  { id: 'bilibili', label: 'Bilibili', icon: 'bilibili', url: 'https://www.bilibili.com/' },
];

@Observed
export class AppStateStore {
  private static instance: AppStateStore | undefined;
  private context?: common.Context;
  private bridge: CoreBridge = CoreBridge.getInstance();
  private refreshTimer: number = -1;
  private tickCount: number = 0;
  private listeners: StateListener[] = [];
  private vpnStatusSubscriber?: commonEventManager.CommonEventSubscriber;
  private trafficInFlight: boolean = false;
  private detailPollInFlight: boolean = false;
  private initialized: boolean = false;
  private initPromise?: Promise<void>;
  private localDelays: Map<string, number> = new Map();
  private appliedColorMode?: ConfigurationConstant.ColorMode;

  state: AppState = new AppState();

  static getInstance(): AppStateStore {
    if (AppStateStore.instance === undefined) {
      AppStateStore.instance = new AppStateStore();
    }
    return AppStateStore.instance;
  }

  private constructor() {}

  getContext(): common.Context | undefined {
    return this.context;
  }

  getBridge(): CoreBridge {
    return this.bridge;
  }

  setSystemDark(isDark: boolean): void {
    if (this.state.systemDark !== isDark) {
      this.state.systemDark = isDark;
      this.notify();
    }
  }

  isEffectiveDark(): boolean {
    if (this.state.settings.themeMode === 'dark') {
      return true;
    }
    if (this.state.settings.themeMode === 'light') {
      return false;
    }
    return this.state.systemDark;
  }

  private applyThemeColorMode(): void {
    if (this.context === undefined) {
      return;
    }
    let mode: ConfigurationConstant.ColorMode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    if (this.state.settings.themeMode === 'dark') {
      mode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    } else if (this.state.settings.themeMode === 'light') {
      mode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
    }
    if (mode === this.appliedColorMode) {
      return;
    }
    this.appliedColorMode = mode;
    try {
      this.context.getApplicationContext().setColorMode(mode);
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `setColorMode failed: ${JSON.stringify(error)}`);
    }
  }

  private overlayLocalDelays(groups: ProxyGroup[]): ProxyGroup[] {
    if (this.localDelays.size === 0) {
      return groups;
    }
    const present = new Set<string>();
    for (const group of groups) {
      for (const node of group.nodes) {
        present.add(node.name);
      }
    }
    const stale: string[] = [];
    this.localDelays.forEach((_value: number, name: string): void => {
      if (!present.has(name)) {
        stale.push(name);
      }
    });
    for (const name of stale) {
      this.localDelays.delete(name);
    }
    return groups.map((group: ProxyGroup): ProxyGroup => {
      let changed = false;
      const nodes = group.nodes.map((node: ProxyNode): ProxyNode => {
        const local = this.localDelays.get(node.name);
        if (node.delay !== UNTESTED_PROXY_DELAY || local === undefined) {
          return node;
        }
        changed = true;
        return { name: node.name, type: node.type, delay: local, selected: node.selected };
      });
      return changed
        ? { name: group.name, type: group.type, now: group.now, hidden: group.hidden, nodes: nodes }
        : group;
    });
  }

  addListener(listener: StateListener): void {
    if (!this.listeners.includes(listener)) {
      this.listeners.push(listener);
    }
  }

  removeListener(listener: StateListener): void {
    this.listeners = this.listeners.filter((item: StateListener) => item !== listener);
  }

  private notify(): void {
    for (const listener of this.listeners) {
      listener();
    }
  }

  private formatError(error: Object): string {
    if (error instanceof Error) {
      return error.message;
    }
    return JSON.stringify(error);
  }

  private classifyImportError(prefix: string, error: Object, fallback: FailureKind): Failure {
    const message = this.formatError(error);
    if (/HTTP\s+\d{3}/i.test(message) || /empty|invalid|format/i.test(message)) {
      return configFailure(t('err.importInvalid', prefix), message);
    }
    if (/timeout|connect|network|ECONN/i.test(message)) {
      return networkFailure(t('err.importNetwork', prefix), message);
    }
    return fallback === FailureKind.Config
      ? configFailure(t('err.importGeneric', prefix, message))
      : softwareFailure(t('err.importGeneric', prefix, message));
  }

  isInitialized(): boolean {
    return this.initialized;
  }

  prepare(context: common.Context): void {
    this.context = context;
    this.state.settings = ProfileManager.loadSettings(context);
  }

  ensureInitialized(): Promise<void> {
    if (this.initialized) {
      return Promise.resolve();
    }
    if (this.initPromise !== undefined) {
      return this.initPromise;
    }
    this.initPromise = new Promise<void>((resolve: () => void): void => {
      setTimeout((): void => {
        try {
          if (this.context !== undefined) {
            this.init(this.context);
          }
        } finally {
          this.initialized = true;
          this.initPromise = undefined;
          resolve();
        }
      }, 0);
    });
    return this.initPromise;
  }

  init(context: common.Context): void {
    if (this.initialized) {
      return;
    }
    this.context = context;
    this.state.settings = ProfileManager.loadSettings(context);
    this.applyThemeColorMode();
    if (this.vpnStatusSubscriber === undefined) {
      this.vpnStatusSubscriber = VpnStatusStore.subscribe((snapshot: VpnStatusSnapshot): void => {
        this.applyVpnStatus(snapshot);
      });
    }
    const init = this.bridge.initWithContext(context);
    if (!init.ok) {
      this.setError(init.failure ?? softwareFailure(t('err.coreInit')));
    }
    this.state.profiles = ProfileManager.loadProfiles(context);
    const active = this.getCurrentProfile();
    if (active !== undefined) {
      this.bridge.reloadConfig(active.path, this.state.settings);
      this.applySavedSelections(context);
    }
    this.state.version = this.bridge.getVersion();
    if (this.bridge.hasVpnCore()) {
      this.state.vpnState = VpnState.RUNNING;
      this.state.vpnStartedAt = Date.now();
    }
    this.initialized = true;
    this.refreshLocalIp();
    this.refresh();
  }

  updateSettings(patch: AppSettingsPatch, patchCore?: PatchConfigPayload, reloadProfile: boolean = false): void {
    const cur = this.state.settings;
    const next: AppSettings = {
      themeMode: patch.themeMode ?? cur.themeMode,
      pureBlack: patch.pureBlack ?? cur.pureBlack,
      primaryColor: patch.primaryColor ?? cur.primaryColor,
      floatingBar: patch.floatingBar ?? cur.floatingBar,
      liquidGlass: patch.liquidGlass ?? cur.liquidGlass,
      outboundMode: patch.outboundMode ?? cur.outboundMode,
      proxiesViewType: patch.proxiesViewType ?? cur.proxiesViewType,
      proxiesSortType: patch.proxiesSortType ?? cur.proxiesSortType,
      proxyCardSize: patch.proxyCardSize ?? cur.proxyCardSize,
      hideTimeoutProxies: patch.hideTimeoutProxies ?? cur.hideTimeoutProxies,
      mixedPort: patch.mixedPort ?? cur.mixedPort,
      allowLan: patch.allowLan ?? cur.allowLan,
      ipv6: patch.ipv6 ?? cur.ipv6,
      tcpConcurrent: patch.tcpConcurrent ?? cur.tcpConcurrent,
      unifiedDelay: patch.unifiedDelay ?? cur.unifiedDelay,
      appendSystemDns: patch.appendSystemDns ?? cur.appendSystemDns,
      dnsMode: patch.dnsMode ?? cur.dnsMode,
      nameservers: patch.nameservers ?? cur.nameservers,
      defaultNameservers: patch.defaultNameservers ?? cur.defaultNameservers,
      addedRules: patch.addedRules ?? cur.addedRules,
      delayTestUrl: patch.delayTestUrl ?? cur.delayTestUrl,
      delayTestTimeout: patch.delayTestTimeout ?? cur.delayTestTimeout,
      autoCloseConnections: patch.autoCloseConnections ?? cur.autoCloseConnections,
      onlyStatisticsProxy: patch.onlyStatisticsProxy ?? cur.onlyStatisticsProxy,
      openLogs: patch.openLogs ?? cur.openLogs,
      logLevel: patch.logLevel ?? cur.logLevel,
      hideIp: patch.hideIp ?? cur.hideIp,
      developerMode: patch.developerMode ?? cur.developerMode,
      accessControlEnable: patch.accessControlEnable ?? cur.accessControlEnable,
      accessControlMode: patch.accessControlMode ?? cur.accessControlMode,
      accessControlBundles: patch.accessControlBundles ?? cur.accessControlBundles,
      dashboardCards: patch.dashboardCards ?? cur.dashboardCards,
    };
    this.state.settings = next;
    this.applyThemeColorMode();
    if (this.context !== undefined) {
      ProfileManager.saveSettings(this.context, next);
    }
    if (patchCore !== undefined) {
      this.bridge.patchConfig(patchCore);
    }
    if (reloadProfile) {
      const active = this.getCurrentProfile();
      if (active !== undefined) {
        this.bridge.reloadConfig(active.path, next);
        if (this.context !== undefined) {
          this.applySavedSelections(this.context);
        }
      }
    }
    this.refresh();
  }

  changeOutboundMode(mode: OutboundMode): void {
    if (this.state.settings.outboundMode === mode) {
      return;
    }
    this.updateSettings({ outboundMode: mode }, { mode: mode });
    if (this.state.vpnState === VpnState.RUNNING) {
      this.refreshExitInfo();
    }
  }

  setVpnState(value: VpnState): void {
    const wasRunning = this.state.vpnState === VpnState.RUNNING;
    this.state.vpnState = value;
    if (value === VpnState.RUNNING && !wasRunning) {
      this.state.vpnStartedAt = Date.now();
      this.refreshExitInfo();
      this.checkDashboardServices();
    } else if (value === VpnState.STOPPED || value === VpnState.FAILED) {
      this.state.vpnStartedAt = 0;
    }
    VpnStatusStore.publish(value, value === VpnState.RUNNING ? t('vpn.connected') : '')
      .catch((error: Object) => { hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN status publish failed: ${JSON.stringify(error)}`); });
    this.notify();
  }

  setError(failure: Failure | string, markVpnFailed: boolean = false): void {
    const resolved: Failure = typeof failure === 'string'
      ? softwareFailure(failure)
      : failure;
    this.state.lastFailure = resolved;
    this.state.lastError = formatFailure(resolved);
    this.state.statusMessage = '';
    if (markVpnFailed) {
      this.state.vpnState = VpnState.FAILED;
      this.state.vpnStartedAt = 0;
      VpnStatusStore.publish(VpnState.FAILED, formatFailure(resolved), resolved.kind)
        .catch((error: Object) => { hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN status publish failed: ${JSON.stringify(error)}`); });
    }
    hilog.error(LOG_DOMAIN, LOG_TAG, `AppState error: ${formatFailure(resolved)}`);
    this.notify();
  }

  private applyVpnStatus(snapshot: VpnStatusSnapshot): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, `VPN status event: ${snapshot.state} ${snapshot.message}`);
    let changed = false;
    if (snapshot.state !== this.state.vpnState) {
      const enteringRunning = snapshot.state === VpnState.RUNNING;
      this.state.vpnState = snapshot.state;
      if (enteringRunning) {
        this.state.vpnStartedAt = Date.now();
        this.refreshExitInfo();
        this.checkDashboardServices();
      } else if (snapshot.state === VpnState.STOPPED || snapshot.state === VpnState.FAILED) {
        this.state.vpnStartedAt = 0;
      }
      changed = true;
    }
    if (snapshot.message.length > 0) {
      if (snapshot.state === VpnState.FAILED) {
        if (this.state.lastError !== snapshot.message) {
          this.state.lastError = snapshot.message;
          this.state.lastFailure = {
            kind: snapshot.kind === '' ? FailureKind.Software : snapshot.kind,
            reason: snapshot.message,
            detail: '',
          };
          this.state.statusMessage = '';
          changed = true;
        }
      } else if (this.state.statusMessage !== snapshot.message) {
        this.state.statusMessage = snapshot.message;
        this.state.lastError = '';
        this.state.lastFailure = undefined;
        changed = true;
      }
    }
    if (changed) {
      this.notify();
    }
  }

  setStatusMessage(message: string): void {
    this.state.statusMessage = message;
    this.state.lastError = '';
    this.state.lastFailure = undefined;
    this.notify();
  }

  clearMessages(): void {
    this.state.lastError = '';
    this.state.lastFailure = undefined;
    this.state.statusMessage = '';
    this.notify();
  }

  getCurrentProfile(): ProfileInfo | undefined {
    for (const item of this.state.profiles) {
      if (item.current) {
        return item;
      }
    }
    return undefined;
  }

  private copyProfile(item: ProfileInfo, current: boolean): ProfileInfo {
    return {
      id: item.id,
      name: item.name,
      path: item.path,
      sourceType: item.sourceType,
      url: item.url,
      updatedAt: item.updatedAt,
      sizeBytes: item.sizeBytes,
      current: current,
    };
  }

  private insertProfile(profile: ProfileInfo, activate: boolean): void {
    const updated: ProfileInfo[] = this.state.profiles.map((item: ProfileInfo): ProfileInfo => {
      return this.copyProfile(item, activate ? false : item.current);
    });
    updated.unshift(profile);
    this.state.profiles = updated;
    if (this.context !== undefined) {
      ProfileManager.saveProfiles(this.context, updated);
    }
    this.notify();
  }

  private finishImport(profile: ProfileInfo, label: string, removeOnConfigError: boolean): boolean {
    const loaded = this.bridge.reloadConfig(profile.path, this.state.settings);
    if (!loaded.ok) {
      const failure = loaded.failure ?? configFailure(t('err.configLoad'));
      if (failure.kind === FailureKind.Config && removeOnConfigError) {
        ProfileManager.removeFileQuietly(profile.path);
      } else {
        profile.current = false;
        this.insertProfile(profile, false);
      }
      this.setError(failure);
      return false;
    }
    this.insertProfile(profile, true);
    this.setStatusMessage(t('status.withName', label, profile.name));
    this.refresh();
    return true;
  }

  async importProfileFromUrl(url: string, name: string = ''): Promise<boolean> {
    if (this.context === undefined) {
      this.setError(softwareFailure(t('err.contextUnavailable')));
      return false;
    }
    this.state.importing = true;
    this.clearMessages();
    this.notify();
    try {
      const profile = await ProfileManager.importFromUrl(this.context, url, name);
      return this.finishImport(profile, t('status.imported'), true);
    } catch (error) {
      this.setError(this.classifyImportError(t('err.subImport'), error as Object, FailureKind.Config));
      return false;
    } finally {
      this.state.importing = false;
      this.notify();
    }
  }

  async importProfileFromFile(): Promise<boolean> {
    if (this.context === undefined) {
      this.setError(softwareFailure(t('err.contextUnavailable')));
      return false;
    }
    this.state.importing = true;
    this.clearMessages();
    this.notify();
    try {
      const profile = await ProfileManager.importFromFile(this.context);
      if (profile === undefined) {
        return false;
      }
      return this.finishImport(profile, t('status.importedFile'), true);
    } catch (error) {
      this.setError(this.classifyImportError(t('err.fileImport'), error as Object, FailureKind.Software));
      return false;
    } finally {
      this.state.importing = false;
      this.notify();
    }
  }

  importProfileFromText(content: string, name: string = ''): boolean {
    if (this.context === undefined) {
      this.setError(softwareFailure(t('err.contextUnavailable')));
      return false;
    }
    this.clearMessages();
    try {
      const profile = ProfileManager.importFromText(this.context, content, name);
      return this.finishImport(profile, t('status.imported'), true);
    } catch (error) {
      this.setError(this.classifyImportError(t('err.textImport'), error as Object, FailureKind.Config));
      return false;
    }
  }

  saveEditedProfile(id: string, newName: string, content: string): boolean {
    const target = this.state.profiles.find((item: ProfileInfo) => item.id === id);
    if (target === undefined) {
      return false;
    }
    try {
      const sizeBytes = ProfileManager.saveProfileContent(target.path, content);
      const updated = this.state.profiles.map((item: ProfileInfo): ProfileInfo => {
        if (item.id !== id) {
          return item;
        }
        return {
          id: item.id,
          name: newName.trim().length > 0 ? newName.trim() : item.name,
          path: item.path,
          sourceType: item.sourceType,
          url: item.url,
          updatedAt: Date.now(),
          sizeBytes: sizeBytes,
          current: item.current,
        };
      });
      this.state.profiles = updated;
      if (this.context !== undefined) {
        ProfileManager.saveProfiles(this.context, updated);
      }
      if (target.current) {
        const loaded = this.bridge.reloadConfig(target.path, this.state.settings);
        if (!loaded.ok) {
          this.setError(loaded.failure ?? configFailure(t('err.editedConfigLoad')));
          return false;
        }
      }
      this.setStatusMessage(t('status.profileSaved', newName));
      this.refresh();
      return true;
    } catch (error) {
      this.setError(softwareFailure(t('err.saveProfile'), this.formatError(error as Object)));
      return false;
    }
  }

  selectProfile(id: string): void {
    let selected: ProfileInfo | undefined;
    const updated: ProfileInfo[] = this.state.profiles.map((item: ProfileInfo): ProfileInfo => {
      const isCurrent = item.id === id;
      const next = this.copyProfile(item, isCurrent);
      if (isCurrent) {
        selected = next;
      }
      return next;
    });
    if (selected === undefined) {
      return;
    }
    const loaded = this.bridge.reloadConfig(selected.path, this.state.settings);
    if (!loaded.ok) {
      this.setError(loaded.failure ?? configFailure(t('err.configLoad')));
      return;
    }
    this.state.profiles = updated;
    if (this.context !== undefined) {
      ProfileManager.saveProfiles(this.context, updated);
    }
    this.setStatusMessage(t('status.profileSelected', selected.name));
    this.refresh();
    if (this.state.vpnState === VpnState.RUNNING) {
      this.refreshExitInfo();
      this.checkDashboardServices();
    }
  }

  async updateProfile(id: string): Promise<boolean> {
    const target = this.state.profiles.find((item: ProfileInfo) => item.id === id);
    if (target === undefined) {
      return false;
    }
    this.state.importing = true;
    this.clearMessages();
    this.notify();
    try {
      const refreshed = await ProfileManager.updateUrlProfile(target);
      const updated: ProfileInfo[] = this.state.profiles.map((item: ProfileInfo): ProfileInfo => {
        return item.id === id ? refreshed : item;
      });
      this.state.profiles = updated;
      if (this.context !== undefined) {
        ProfileManager.saveProfiles(this.context, updated);
      }
      if (refreshed.current) {
        const loaded = this.bridge.reloadConfig(refreshed.path, this.state.settings);
        if (!loaded.ok) {
          this.setError(loaded.failure ?? configFailure(t('err.updatedConfigLoad')));
          return false;
        }
      }
      this.setStatusMessage(t('status.subUpdated', refreshed.name));
      this.refresh();
      return true;
    } catch (error) {
      this.setError(this.classifyImportError(t('err.updateSub'), error as Object, FailureKind.Config));
      return false;
    } finally {
      this.state.importing = false;
      this.notify();
    }
  }

  async updateAllUrlProfiles(): Promise<void> {
    const urlProfiles = this.state.profiles.filter((p: ProfileInfo) => p.sourceType === 'url');
    for (const p of urlProfiles) {
      await this.updateProfile(p.id);
    }
  }

  moveProfile(id: string, delta: number): void {
    const list = this.state.profiles.slice();
    const index = list.findIndex((item: ProfileInfo) => item.id === id);
    const target = index + delta;
    if (index < 0 || target < 0 || target >= list.length) {
      return;
    }
    const moved = list[index];
    list[index] = list[target];
    list[target] = moved;
    this.state.profiles = list;
    if (this.context !== undefined) {
      ProfileManager.saveProfiles(this.context, list);
    }
    this.notify();
  }

  deleteProfile(id: string): void {
    const target = this.state.profiles.find((item: ProfileInfo) => item.id === id);
    if (target === undefined) {
      return;
    }
    ProfileManager.removeFileQuietly(target.path);
    const remaining = this.state.profiles.filter((item: ProfileInfo) => item.id !== id);
    if (target.current && remaining.length > 0) {
      remaining[0] = this.copyProfile(remaining[0], true);
      const loaded = this.bridge.reloadConfig(remaining[0].path, this.state.settings);
      if (!loaded.ok) {
        this.setError(loaded.failure ?? configFailure(t('err.switchProfile')));
      }
    }
    this.state.profiles = remaining;
    if (this.context !== undefined) {
      ProfileManager.saveProfiles(this.context, remaining);
    }
    this.setStatusMessage(t('status.profileDeleted', target.name));
    this.refresh();
  }

  private applySavedSelections(context: common.Context): void {
    const selections = ProfileManager.loadSelectedProxies(context);
    for (const group of Object.keys(selections)) {
      const target = selections[group];
      if (target !== undefined && target.length > 0) {
        this.bridge.changeProxy(group, target);
      }
    }
  }

  changeProxy(groupName: string, proxyName: string): boolean {
    const autoClose = this.state.settings.autoCloseConnections;
    const result = this.bridge.changeProxy(groupName, proxyName, autoClose);
    if (!result.ok) {
      this.setError(result.failure ?? softwareFailure(t('err.switchNode'), `${groupName} -> ${proxyName}`));
      return false;
    }
    if (this.context !== undefined) {
      ProfileManager.saveSelectedProxy(this.context, groupName, proxyName);
    }
    this.refresh();
    if (this.state.vpnState === VpnState.RUNNING) {
      this.bridge.changeVpnProxyAsync(groupName, proxyName, autoClose).then((applied: boolean) => {
        if (applied) {
          this.refreshExitInfo();
          this.checkDashboardServices();
        }
      });
    }
    return true;
  }

  async testNodeDelay(proxyName: string): Promise<number> {
    if (this.state.testingNodes[proxyName] === true) {
      return 0;
    }
    const nextTesting: Record<string, boolean> = {};
    for (const k of Object.keys(this.state.testingNodes)) {
      nextTesting[k] = this.state.testingNodes[k];
    }
    nextTesting[proxyName] = true;
    this.state.testingNodes = nextTesting;
    this.notify();

    const delay = await this.bridge.testDelayAsync(
      proxyName,
      this.state.settings.delayTestUrl,
      this.state.settings.delayTestTimeout,
    );

    const afterTesting: Record<string, boolean> = {};
    for (const k of Object.keys(this.state.testingNodes)) {
      if (k !== proxyName) {
        afterTesting[k] = this.state.testingNodes[k];
      }
    }
    this.state.testingNodes = afterTesting;
    this.localDelays.set(proxyName, delay);
    this.applyLocalDelay(proxyName, delay);
    return delay;
  }

  private applyLocalDelay(proxyName: string, delay: number): void {
    this.state.groups = this.state.groups.map((g: ProxyGroup): ProxyGroup => {
      return {
        name: g.name,
        type: g.type,
        now: g.now,
        hidden: g.hidden,
        nodes: g.nodes.map((n: ProxyNode): ProxyNode => {
          if (n.name !== proxyName) {
            return n;
          }
          return { name: n.name, type: n.type, delay: delay, selected: n.selected };
        }),
      };
    });
    this.notify();
  }

  async testGroupDelays(groupName: string): Promise<void> {
    const group = this.state.groups.find((g: ProxyGroup) => g.name === groupName);
    if (group === undefined) {
      return;
    }
    const batchSize = 6;
    const nodes = group.nodes.slice();
    for (let i = 0; i < nodes.length; i += batchSize) {
      const batch = nodes.slice(i, i + batchSize);
      await Promise.all(batch.map((n: ProxyNode) => this.testNodeDelay(n.name)));
    }
    await this.syncVpnProxies();
  }

  async syncVpnProxies(): Promise<void> {
    if (this.state.vpnState === VpnState.RUNNING) {
      const snap = await this.bridge.getProxiesSnapshotAsync();
      if (snap.groups.length > 0) {
        this.state.groups = this.overlayLocalDelays(snap.groups);
        this.state.counts = snap.counts;
        this.notify();
      }
    }
  }

  async refreshExitInfo(): Promise<void> {
    if (this.state.exitInfo.checking) {
      return;
    }
    this.state.exitInfo = {
      ok: this.state.exitInfo.ok,
      ip: this.state.exitInfo.ip,
      countryCode: this.state.exitInfo.countryCode,
      country: this.state.exitInfo.country,
      org: this.state.exitInfo.org,
      asn: this.state.exitInfo.asn,
      delay: this.state.exitInfo.delay,
      checking: true,
      failed: false,
    };
    this.notify();
    const res = await this.bridge.probeExitIpAsync();
    this.state.exitInfo = {
      ok: res.ok,
      ip: res.ip,
      countryCode: res.countryCode,
      country: res.country,
      org: res.org,
      asn: res.asn,
      delay: res.delay,
      checking: false,
      failed: !res.ok,
    };
    this.notify();
  }

  private serviceStatusFromCore(status: string): string {
    switch (status) {
      case 'available':
        return 'ok';
      case 'restricted':
        return 'restricted';
      case 'timeout':
      case 'failed':
      case 'unavailable':
        return 'unavailable';
      default:
        return status;
    }
  }

  async checkServiceTarget(target: ServiceTargetDef): Promise<void> {
    const cur = this.state.services[target.id];
    if (cur !== undefined && cur.checking) {
      return;
    }
    const copy: Record<string, ServiceCheckState> = {};
    for (const k of Object.keys(this.state.services)) {
      copy[k] = this.state.services[k];
    }
    copy[target.id] = { status: cur?.status ?? 'pending', delay: cur?.delay ?? 0, checking: true };
    this.state.services = copy;
    this.notify();

    const res = await this.bridge.checkServiceAsync(target.id, target.url, 6000);
    const after: Record<string, ServiceCheckState> = {};
    for (const k of Object.keys(this.state.services)) {
      after[k] = this.state.services[k];
    }
    after[target.id] = { status: this.serviceStatusFromCore(res.status), delay: res.delay, checking: false };
    this.state.services = after;
    this.notify();
  }

  async checkDashboardServices(): Promise<void> {
    const top4 = SERVICE_TARGETS.slice(0, 4);
    await Promise.all(top4.map((target: ServiceTargetDef) => this.checkServiceTarget(target)));
  }

  async checkAllServices(): Promise<void> {
    const batchSize = 4;
    for (let i = 0; i < SERVICE_TARGETS.length; i += batchSize) {
      const slice = SERVICE_TARGETS.slice(i, i + batchSize);
      await Promise.all(slice.map((target: ServiceTargetDef) => this.checkServiceTarget(target)));
    }
  }

  refreshLocalIp(): void {
    try {
      const netHandle = connection.getDefaultNetSync();
      const props = connection.getConnectionPropertiesSync(netHandle);
      for (const linkAddr of props.linkAddresses) {
        const addr = linkAddr.address.address;
        if (addr.includes('.') && !addr.startsWith('127.') && !addr.startsWith('198.18.')) {
          this.state.localIp = addr;
          return;
        }
      }
      for (const linkAddr of props.linkAddresses) {
        const addr = linkAddr.address.address;
        if (!addr.startsWith('fe80') && !addr.startsWith('fdfe:dcba') && !addr.startsWith('127.')) {
          this.state.localIp = addr;
          return;
        }
      }
      this.state.localIp = '';
    } catch (_err) {
      this.state.localIp = '';
    }
  }

  async refreshRuntimeDetails(): Promise<void> {
    if (this.detailPollInFlight) {
      return;
    }
    this.detailPollInFlight = true;
    try {
      const mem = await this.bridge.getMemoryAsync();
      const conns = await this.bridge.getConnectionsAsync();
      this.state.memory = mem;
      this.state.connections = conns;
      if (this.state.settings.openLogs) {
        this.state.logs = await this.bridge.getLogsAsync();
      }
      this.notify();
    } finally {
      this.detailPollInFlight = false;
    }
  }

  async refreshResourcesAndRules(): Promise<void> {
    this.state.providers = await this.bridge.getProvidersAsync();
    this.state.rules = await this.bridge.getRulesAsync();
    this.notify();
  }

  async closeConnection(id: string): Promise<void> {
    await this.bridge.closeConnectionAsync(id);
    this.state.connections = await this.bridge.getConnectionsAsync();
    this.notify();
  }

  async closeAllConnections(): Promise<void> {
    await this.bridge.closeAllConnectionsAsync();
    this.state.connections = await this.bridge.getConnectionsAsync();
    this.notify();
  }

  async clearDnsCache(): Promise<boolean> {
    return await this.bridge.clearDnsCacheAsync();
  }

  async releaseMemory(): Promise<number> {
    const before = this.state.memory.heapInuse + this.state.memory.heapIdle;
    await this.bridge.forceGcAsync();
    const afterMem = await this.bridge.getMemoryAsync();
    this.state.memory = afterMem;
    this.notify();
    const after = afterMem.heapInuse + afterMem.heapIdle;
    return Math.max(0, before - after);
  }

  probeExit(): ExitIpResult {
    return this.bridge.probeExitIp();
  }

  async probeExitAsync(): Promise<ExitIpResult> {
    return this.bridge.probeExitIpAsync();
  }

  private async dumpCoreLogs(): Promise<void> {
    try {
      const entries = await this.bridge.getLogsAsync();
      for (const entry of entries.slice(0, 80)) {
        hilog.info(LOG_DOMAIN, 'FlClashCore', `[${entry.level}] ${entry.payload}`);
      }
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `dumpCoreLogs failed: ${JSON.stringify(error)}`);
    }
  }

  async exportAppBackup(): Promise<boolean> {
    if (this.context === undefined) {
      return false;
    }
    try {
      const ok = await ProfileManager.exportBackup(this.context);
      if (ok) {
        this.setStatusMessage(t('status.backupExported'));
      }
      return ok;
    } catch (error) {
      this.setError(softwareFailure(t('err.exportBackup'), this.formatError(error as Object)));
      return false;
    }
  }

  async importAppBackup(): Promise<boolean> {
    if (this.context === undefined) {
      return false;
    }
    try {
      const ok = await ProfileManager.importBackup(this.context);
      if (ok) {
        this.state.settings = ProfileManager.loadSettings(this.context);
        this.state.profiles = ProfileManager.loadProfiles(this.context);
        const active = this.getCurrentProfile();
        if (active !== undefined) {
          this.bridge.reloadConfig(active.path, this.state.settings);
          this.applySavedSelections(this.context);
        }
        this.setStatusMessage(t('status.backupRestored'));
        this.refresh();
      }
      return ok;
    } catch (error) {
      this.setError(softwareFailure(t('err.restoreBackup'), this.formatError(error as Object)));
      return false;
    }
  }

  async updateResourceProvider(name: string): Promise<boolean> {
    const ok = await this.bridge.updateProviderAsync(name);
    this.state.providers = await this.bridge.getProvidersAsync();
    this.notify();
    return ok;
  }

  clearCoreLogsForDebug(): void {
    this.bridge.clearLogsAsync();
    this.state.logs = [];
    this.notify();
  }

  async diagnoseConnectivity(targetLabel: string): Promise<Failure> {
    const core = this.bridge.coreFailure();
    if (core !== undefined) {
      return core;
    }
    const active = this.getCurrentProfile();
    if (active === undefined) {
      return configFailure(t('diag.noProfile'), t('diag.noProfileDetail'));
    }
    if (this.bridge.getGroups().length === 0) {
      return configFailure(t('diag.noGroups'), t('diag.noGroupsDetail'));
    }
    const probe = await this.bridge.probeExitIpAsync();
    await this.dumpCoreLogs();
    if (!probe.ok) {
      return configFailure(t('diag.unreachable'), t('diag.unreachableDetail'));
    }
    const exit = probe.ip.length > 0
      ? t('diag.exit', probe.ip, probe.countryCode).trim()
      : t('diag.exitUnknown');
    return configFailure(t('diag.targetUnreachable', targetLabel), t('diag.checkRules', exit));
  }

  private recordTrafficSample(t: Traffic): void {
    this.state.traffic = t;
    const upList = this.state.trafficHistoryUp.slice();
    const downList = this.state.trafficHistoryDown.slice();
    upList.push(t.up);
    downList.push(t.down);
    while (upList.length > MAX_TRAFFIC_SAMPLES) {
      upList.shift();
    }
    while (downList.length > MAX_TRAFFIC_SAMPLES) {
      downList.shift();
    }
    this.state.trafficHistoryUp = upList;
    this.state.trafficHistoryDown = downList;
  }

  refresh(): void {
    this.state.version = this.bridge.getVersion();
    const snap = this.bridge.getProxiesSnapshot();
    if (this.state.vpnState !== VpnState.RUNNING || this.state.groups.length === 0) {
      this.state.groups = this.overlayLocalDelays(snap.groups);
      this.state.counts = snap.counts;
    } else if (snap.counts.rules > 0 && this.state.counts.rules === 0) {
      this.state.counts = snap.counts;
    }

    this.tickCount++;
    if (this.tickCount % 5 === 1) {
      this.refreshLocalIp();
    }
    if (this.tickCount % 2 === 0) {
      this.refreshRuntimeDetails();
    }

    const onlyProxy = this.state.settings.onlyStatisticsProxy;
    if (this.state.vpnState !== VpnState.RUNNING) {
      this.recordTrafficSample(this.bridge.getTraffic(onlyProxy));
      this.notify();
      return;
    }
    if (this.tickCount % 3 === 0) {
      this.syncVpnProxies();
    }
    this.notify();
    if (this.trafficInFlight) {
      return;
    }
    this.trafficInFlight = true;
    this.bridge.getVpnTrafficAsync(onlyProxy).then((traffic: Traffic | undefined) => {
      this.trafficInFlight = false;
      if (traffic !== undefined) {
        this.recordTrafficSample(traffic);
        this.notify();
      }
    });
  }

  startPolling(intervalMs: number = 1000): void {
    this.stopPolling();
    this.refreshTimer = setInterval(() => {
      this.refresh();
    }, intervalMs);
  }

  stopPolling(): void {
    if (this.refreshTimer !== -1) {
      clearInterval(this.refreshTimer);
      this.refreshTimer = -1;
    }
  }
}
