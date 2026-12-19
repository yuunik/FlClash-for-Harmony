import { common } from '@kit.AbilityKit';
import { process } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import native from 'libflclashcore.so';
import {
  CoreResult,
  Failure,
  failureFromCore,
  failureFromException,
  softwareFailure,
} from '../common/Failure';
import { CoreMethodName, LOG_DOMAIN, LOG_TAG } from '../common/Constants';
import { t } from '../common/I18n';
import {
  AppSettings,
  ConfigCounts,
  ConnectionItem,
  GeoFileStat,
  LogEntry,
  MemoryStats,
  ProviderItem,
  ProxyGroup,
  ProxyNode,
  RuleItem,
  Traffic,
  UNTESTED_PROXY_DELAY,
} from '../model/Models';

interface ReloadConfigResult {
  ok?: boolean;
  error?: string;
  kind?: string;
}

interface CoreErrorResult {
  error?: string;
  kind?: string;
}

interface VpnRuntimeState {
  running?: boolean;
  port?: number;
  token?: string;
  pid?: number;
}

const VPN_RUNTIME_FILE: string = 'vpn_runtime.json';
const VPN_RPC_READ_TIMEOUT_MS: number = 20000;

export interface ProxiesSnapshot {
  mode: string;
  groups: ProxyGroup[];
  counts: ConfigCounts;
}

interface ConnectionsResponse {
  uploadTotal?: number;
  downloadTotal?: number;
  connections?: ConnectionItem[];
}

export interface ServiceCheckResponse {
  id: string;
  available: boolean;
  status: string;
  delay: number;
}

interface TestDelayResponse {
  name?: string;
  delay?: number;
}

export interface ExitIpResult {
  ok: boolean;
  ip: string;
  countryCode: string;
  country: string;
  org: string;
  asn: string;
  delay: number;
  error: string;
}

export interface PatchConfigPayload {
  mode?: string;
  allowLan?: boolean;
  mixedPort?: number;
  logLevel?: string;
  ipv6?: boolean;
  unifiedDelay?: boolean;
  tcpConcurrent?: boolean;
}

export class CoreBridge {
  private static instance: CoreBridge | undefined;

  static getInstance(): CoreBridge {
    if (CoreBridge.instance === undefined) {
      CoreBridge.instance = new CoreBridge();
    }
    return CoreBridge.instance;
  }

  private constructor() {}

  private homeDir: string = '';

  init(homeDir: string): CoreResult {
    this.homeDir = homeDir;
    try {
      if (native.initCore(homeDir)) {
        return { ok: true };
      }
      const failure = this.readLastFailure();
      return {
        ok: false,
        failure: failure ?? softwareFailure(t('err.coreInit')),
      };
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `initCore failed: ${JSON.stringify(error)}`);
      return { ok: false, failure: failureFromException(error as Object) };
    }
  }

  initWithContext(context: common.Context): CoreResult {
    this.ensureGeoFile(context, 'GEOIP.metadb');
    this.ensureGeoFile(context, 'GEOSITE.dat');
    this.ensureGeoFile(context, 'cacert.pem');
    return this.init(context.filesDir);
  }

  private ensureGeoFile(context: common.Context, filename: string): void {
    const destPath = `${context.filesDir}/${filename}`;
    try {
      if (fileIo.accessSync(destPath)) {
        return;
      }
      const bytes = context.resourceManager.getRawFileContentSync(filename);
      const file = fileIo.openSync(
        destPath,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC,
      );
      try {
        fileIo.writeSync(file.fd, bytes.buffer);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `ensureGeoFile ${filename} skipped: ${JSON.stringify(error)}`);
    }
  }

  getGeoFileInfo(filename: string): GeoFileStat {
    if (this.homeDir.length === 0) {
      return { exists: false, sizeBytes: 0, mtimeMs: 0 };
    }
    const path = `${this.homeDir}/${filename}`;
    try {
      if (!fileIo.accessSync(path)) {
        return { exists: false, sizeBytes: 0, mtimeMs: 0 };
      }
      const st = fileIo.statSync(path);
      return { exists: true, sizeBytes: st.size, mtimeMs: st.mtime * 1000 };
    } catch (_err) {
      return { exists: false, sizeBytes: 0, mtimeMs: 0 };
    }
  }

  isCoreLoaded(): boolean {
    try {
      return native.isCoreLoaded();
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `isCoreLoaded failed: ${JSON.stringify(error)}`);
      return false;
    }
  }

  private readRawLastError(): string {
    try {
      return native.getLastError();
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `getLastError failed: ${JSON.stringify(error)}`);
      return '';
    }
  }

  private readLastFailure(): Failure | undefined {
    const raw = this.readRawLastError();
    if (raw.length === 0) {
      return undefined;
    }
    try {
      const parsed = JSON.parse(raw) as CoreErrorResult;
      if (typeof parsed.error === 'string' && parsed.error.length > 0) {
        return failureFromCore(parsed.kind, parsed.error);
      }
    } catch (_error) {
      // Plain loader message.
    }
    return failureFromCore(undefined, raw);
  }

  coreFailure(): Failure | undefined {
    if (this.isCoreLoaded()) {
      return undefined;
    }
    return this.readLastFailure() ?? softwareFailure(t('core.notLoaded'));
  }

  setSocketProtector(protect: (fd: number) => Promise<void>): CoreResult {
    try {
      if (native.setSocketProtector((reqId: number, fd: number): void => {
        protect(fd).then(
          () => { native.completeProtect(reqId, true); },
          () => { native.completeProtect(reqId, false); },
        );
      })) {
        return { ok: true };
      }
      return {
        ok: false,
        failure: softwareFailure(t('core.protectorFailed'), t('core.protectorLoop')),
      };
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `setSocketProtector failed: ${JSON.stringify(error)}`);
      return { ok: false, failure: failureFromException(error as Object) };
    }
  }

  clearSocketProtector(): void {
    try {
      native.setSocketProtector(undefined);
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `clearSocketProtector failed: ${JSON.stringify(error)}`);
    }
  }

  startTun(fd: number, configJson: string): CoreResult {
    try {
      if (native.startTun(fd, configJson)) {
        return { ok: true };
      }
      const failure = this.readLastFailure();
      return {
        ok: false,
        failure: failure ?? softwareFailure(t('core.tunFailed'), t('core.noDetail')),
      };
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `startTun failed: ${JSON.stringify(error)}`);
      return { ok: false, failure: failureFromException(error as Object) };
    }
  }

  stopTun(): void {
    try {
      native.stopTun();
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `stopTun failed: ${JSON.stringify(error)}`);
    }
  }

  invoke(method: CoreMethodName, payload: string): string {
    try {
      return native.invokeMethod(method, payload);
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `invoke ${method} failed: ${JSON.stringify(error)}`);
      return '';
    }
  }

  async invokeAsync(method: CoreMethodName, payload: string): Promise<string> {
    const remote = await this.invokeVpnCoreAsync(method, payload);
    if (remote !== undefined) {
      return remote;
    }
    try {
      return await native.invokeMethodAsync(method, payload);
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `invokeAsync ${method} failed: ${JSON.stringify(error)}`);
      return '';
    }
  }

  // The VPN extension runs in its own process with its own Go core; only that
  // core carries TUN traffic, so the UI must reach it over its loopback RPC.
  private readVpnRuntime(): VpnRuntimeState | undefined {
    if (this.homeDir.length === 0) {
      return undefined;
    }
    const path = `${this.homeDir}/${VPN_RUNTIME_FILE}`;
    try {
      if (!fileIo.accessSync(path)) {
        return undefined;
      }
      const state = JSON.parse(fileIo.readTextSync(path)) as VpnRuntimeState;
      if (state.running !== true || state.port === undefined || state.port <= 0 ||
        state.token === undefined || state.token.length === 0 || state.pid === process.pid) {
        return undefined;
      }
      return state;
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `read VPN runtime failed: ${JSON.stringify(error)}`);
      return undefined;
    }
  }

  hasVpnCore(): boolean {
    return this.readVpnRuntime() !== undefined;
  }

  async invokeVpnCoreAsync(method: CoreMethodName, payload: string): Promise<string | undefined> {
    const state = this.readVpnRuntime();
    if (state === undefined) {
      return undefined;
    }
    const request = http.createHttp();
    try {
      const response = await request.request(`http://127.0.0.1:${state.port}/invoke`, {
        method: http.RequestMethod.POST,
        header: { 'Content-Type': 'application/json', 'X-FlClash-Token': state.token },
        extraData: JSON.stringify({ method: method, payload: payload }),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 3000,
        readTimeout: VPN_RPC_READ_TIMEOUT_MS,
        usingProxy: false,
      });
      if (Number(response.responseCode) === 200) {
        return response.result as string;
      }
      hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN core ${method} HTTP ${response.responseCode}`);
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN core ${method} unreachable: ${JSON.stringify(error)}`);
    } finally {
      request.destroy();
    }
    return undefined;
  }

  async getVpnTrafficAsync(onlyProxy: boolean = false): Promise<Traffic | undefined> {
    const raw = await this.invokeAsync(
      CoreMethodName.GET_TRAFFIC,
      JSON.stringify({ onlyProxy: onlyProxy }),
    );
    if (raw.length === 0) {
      return undefined;
    }
    try {
      return JSON.parse(raw) as Traffic;
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `VPN traffic parse failed: ${JSON.stringify(error)}`);
      return undefined;
    }
  }

  async changeVpnProxyAsync(groupName: string, proxyName: string, closeConnections: boolean = true): Promise<boolean> {
    const raw = await this.invokeVpnCoreAsync(
      CoreMethodName.CHANGE_PROXY,
      JSON.stringify({ group: groupName, name: proxyName, closeConnections: closeConnections }),
    );
    return raw === 'ok' || raw === 'true';
  }

  getVersion(): string {
    const raw = this.invoke(CoreMethodName.GET_VERSION, '{}');
    if (raw.length > 0) {
      return raw;
    }
    const failure = this.coreFailure();
    return failure !== undefined ? t('core.unavailable', failure.reason) : t('core.notLinked');
  }

  getTraffic(onlyProxy: boolean = false): Traffic {
    const raw = this.invoke(CoreMethodName.GET_TRAFFIC, JSON.stringify({ onlyProxy: onlyProxy }));
    if (raw.length === 0) {
      return { up: 0, down: 0, totalUp: 0, totalDown: 0 };
    }
    try {
      return JSON.parse(raw) as Traffic;
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `getTraffic parse failed: ${JSON.stringify(error)}`);
      return { up: 0, down: 0, totalUp: 0, totalDown: 0 };
    }
  }

  private normalizeProxyGroups(groups: ProxyGroup[]): ProxyGroup[] {
    return groups.map((group: ProxyGroup): ProxyGroup => {
      return {
        name: group.name,
        type: group.type,
        now: group.now,
        hidden: group.hidden,
        nodes: group.nodes.map((node: ProxyNode): ProxyNode => {
          return {
            name: node.name,
            type: node.type,
            delay: node.delay === 65535 ? UNTESTED_PROXY_DELAY : node.delay,
            selected: node.selected,
          };
        }),
      };
    });
  }

  parseProxiesSnapshot(raw: string): ProxiesSnapshot {
    const emptyCounts: ConfigCounts = { groups: 0, proxies: 0, rules: 0, providers: 0 };
    if (raw.length === 0) {
      return { mode: 'rule', groups: [], counts: emptyCounts };
    }
    try {
      const parsed = JSON.parse(raw) as Record<string, Object> | ProxyGroup[];
      if (Array.isArray(parsed)) {
        return {
          mode: 'rule',
          groups: this.normalizeProxyGroups(parsed),
          counts: { groups: parsed.length, proxies: 0, rules: 0, providers: 0 },
        };
      }
      const groups = this.normalizeProxyGroups(
        Array.isArray(parsed['groups']) ? (parsed['groups'] as ProxyGroup[]) : [],
      );
      const rawCounts = parsed['counts'] as Record<string, number> | undefined;
      const counts: ConfigCounts = rawCounts !== undefined ? {
        groups: Number(rawCounts['groups'] ?? groups.length),
        proxies: Number(rawCounts['proxies'] ?? 0),
        rules: Number(rawCounts['rules'] ?? 0),
        providers: Number(rawCounts['providers'] ?? 0),
      } : { groups: groups.length, proxies: 0, rules: 0, providers: 0 };
      const mode = typeof parsed['mode'] === 'string' ? (parsed['mode'] as string) : 'rule';
      return { mode: mode, groups: groups, counts: counts };
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `parseProxiesSnapshot failed: ${JSON.stringify(error)}`);
      return { mode: 'rule', groups: [], counts: emptyCounts };
    }
  }

  getProxiesSnapshot(): ProxiesSnapshot {
    return this.parseProxiesSnapshot(this.invoke(CoreMethodName.GET_PROXIES, '{}'));
  }

  async getProxiesSnapshotAsync(): Promise<ProxiesSnapshot> {
    const raw = await this.invokeAsync(CoreMethodName.GET_PROXIES, '{}');
    return this.parseProxiesSnapshot(raw);
  }

  getGroups(): ProxyGroup[] {
    return this.getProxiesSnapshot().groups;
  }

  changeProxy(groupName: string, proxyName: string, closeConnections: boolean = false): CoreResult {
    const raw = this.invoke(
      CoreMethodName.CHANGE_PROXY,
      JSON.stringify({ group: groupName, name: proxyName, closeConnections: closeConnections }),
    );
    if (raw === 'ok' || raw === 'true') {
      return { ok: true };
    }
    const failure = this.coreFailure();
    return {
      ok: false,
      failure: failure ?? softwareFailure(t('core.proxyRejected'), `${groupName} -> ${proxyName}`),
    };
  }

  patchConfig(patch: PatchConfigPayload): void {
    const payload = JSON.stringify(patch);
    this.invoke(CoreMethodName.PATCH_CONFIG, payload);
    this.invokeVpnCoreAsync(CoreMethodName.PATCH_CONFIG, payload);
  }

  private buildReloadPayload(path: string, settings?: AppSettings): string {
    if (settings === undefined) {
      return JSON.stringify({ path: path });
    }
    const ns = settings.nameservers
      .split(',')
      .map((s: string) => s.trim())
      .filter((s: string) => s.length > 0);
    const defaultNs = settings.defaultNameservers
      .split(',')
      .map((s: string) => s.trim())
      .filter((s: string) => s.length > 0);
    const rules = settings.addedRules
      .split('\n')
      .map((s: string) => s.trim())
      .filter((s: string) => s.length > 0 && !s.startsWith('#'));
    return JSON.stringify({
      path: path,
      mode: settings.outboundMode,
      mixedPort: settings.mixedPort,
      allowLan: settings.allowLan,
      ipv6: settings.ipv6,
      logLevel: settings.logLevel,
      unifiedDelay: settings.unifiedDelay,
      tcpConcurrent: settings.tcpConcurrent,
      appendSystemDns: settings.appendSystemDns,
      dnsMode: settings.dnsMode,
      nameservers: ns,
      defaultNameservers: defaultNs,
      addedRules: rules,
    });
  }

  reloadConfig(path: string, settings?: AppSettings): CoreResult {
    const payload = this.buildReloadPayload(path, settings);
    const raw = this.invoke(CoreMethodName.RELOAD_CONFIG, payload);
    this.invokeVpnCoreAsync(CoreMethodName.RELOAD_CONFIG, payload);
    if (raw.length === 0) {
      const failure = this.coreFailure();
      return {
        ok: false,
        failure: failure ?? softwareFailure(t('core.noResponse')),
      };
    }
    try {
      const parsed = JSON.parse(raw) as ReloadConfigResult;
      if (parsed.ok === true) {
        return { ok: true };
      }
      return {
        ok: false,
        failure: failureFromCore(parsed.kind, parsed.error ?? t('err.configLoad')),
      };
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `reloadConfig parse failed: ${JSON.stringify(error)}`);
      return { ok: false, failure: softwareFailure(t('core.badReloadResult')) };
    }
  }

  async testDelayAsync(proxyName: string, url: string, timeoutMs: number): Promise<number> {
    const raw = await this.invokeAsync(
      CoreMethodName.TEST_DELAY,
      JSON.stringify({ name: proxyName, url: url, timeout: timeoutMs }),
    );
    if (raw.length === 0) {
      return -2;
    }
    try {
      const parsed = JSON.parse(raw) as TestDelayResponse;
      return typeof parsed.delay === 'number' ? parsed.delay : -2;
    } catch (_e) {
      return -2;
    }
  }

  async getMemoryAsync(): Promise<MemoryStats> {
    const raw = await this.invokeAsync(CoreMethodName.GET_MEMORY, '{}');
    const empty: MemoryStats = { rss: 0, heapInuse: 0, heapIdle: 0, stackInuse: 0, runtimeOther: 0 };
    if (raw.length === 0) {
      return empty;
    }
    try {
      const parsed = JSON.parse(raw) as MemoryStats;
      return {
        rss: Number(parsed.rss ?? 0),
        heapInuse: Number(parsed.heapInuse ?? 0),
        heapIdle: Number(parsed.heapIdle ?? 0),
        stackInuse: Number(parsed.stackInuse ?? 0),
        runtimeOther: Number(parsed.runtimeOther ?? 0),
      };
    } catch (_e) {
      return empty;
    }
  }

  async forceGcAsync(): Promise<boolean> {
    const raw = await this.invokeAsync(CoreMethodName.FORCE_GC, '{}');
    return raw === 'ok';
  }

  async getConnectionsAsync(): Promise<ConnectionItem[]> {
    const raw = await this.invokeAsync(CoreMethodName.GET_CONNECTIONS, '{}');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as ConnectionsResponse;
      return Array.isArray(parsed.connections) ? parsed.connections : [];
    } catch (_e) {
      return [];
    }
  }

  async closeConnectionAsync(id: string): Promise<boolean> {
    const raw = await this.invokeAsync(CoreMethodName.CLOSE_CONNECTION, JSON.stringify({ id: id }));
    return raw === 'ok';
  }

  async closeAllConnectionsAsync(): Promise<boolean> {
    const raw = await this.invokeAsync(CoreMethodName.CLOSE_ALL_CONNECTIONS, '{}');
    return raw === 'ok';
  }

  async getLogsAsync(): Promise<LogEntry[]> {
    const raw = await this.invokeAsync(CoreMethodName.GET_LOGS, '{}');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as LogEntry[];
      return Array.isArray(parsed) ? parsed : [];
    } catch (_e) {
      return [];
    }
  }

  async clearLogsAsync(): Promise<void> {
    await this.invokeAsync(CoreMethodName.CLEAR_LOGS, '{}');
  }

  async getProvidersAsync(): Promise<ProviderItem[]> {
    const raw = await this.invokeAsync(CoreMethodName.GET_PROVIDERS, '{}');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as ProviderItem[];
      return Array.isArray(parsed) ? parsed : [];
    } catch (_e) {
      return [];
    }
  }

  async updateProviderAsync(name: string): Promise<boolean> {
    const raw = await this.invokeAsync(CoreMethodName.UPDATE_PROVIDER, JSON.stringify({ name: name }));
    return raw === 'ok';
  }

  async getRulesAsync(): Promise<RuleItem[]> {
    const raw = await this.invokeAsync(CoreMethodName.GET_RULES, '{}');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as RuleItem[];
      return Array.isArray(parsed) ? parsed : [];
    } catch (_e) {
      return [];
    }
  }

  async clearDnsCacheAsync(): Promise<boolean> {
    const raw = await this.invokeAsync(CoreMethodName.CLEAR_DNS_CACHE, '{}');
    return raw === 'ok';
  }

  async checkServiceAsync(id: string, url: string, timeoutMs: number = 6000): Promise<ServiceCheckResponse> {
    const raw = await this.invokeAsync(
      CoreMethodName.CHECK_SERVICE,
      JSON.stringify({ id: id, url: url, timeout: timeoutMs }),
    );
    if (raw.length === 0) {
      return { id: id, available: false, status: 'failed', delay: 0 };
    }
    try {
      return JSON.parse(raw) as ServiceCheckResponse;
    } catch (_e) {
      return { id: id, available: false, status: 'failed', delay: 0 };
    }
  }

  probeExitIp(): ExitIpResult {
    const raw = this.invoke(CoreMethodName.PROBE_EXIT_IP, '{}');
    return this.parseExitIp(raw);
  }

  async probeExitIpAsync(): Promise<ExitIpResult> {
    const raw = await this.invokeAsync(CoreMethodName.PROBE_EXIT_IP, '{}');
    return this.parseExitIp(raw);
  }

  private parseExitIp(raw: string): ExitIpResult {
    const empty: ExitIpResult = {
      ok: false, ip: '', countryCode: '', country: '', org: '', asn: '', delay: 0, error: '',
    };
    if (raw.length === 0) {
      empty.error = t('core.exitNoResponse');
      return empty;
    }
    try {
      return JSON.parse(raw) as ExitIpResult;
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `probeExitIp parse failed: ${JSON.stringify(error)}`);
      empty.error = t('core.exitBadResult');
      return empty;
    }
  }
}
