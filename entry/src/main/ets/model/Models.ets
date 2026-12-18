import {
  DnsEnhancedMode,
  OutboundMode,
  ProxiesSortType,
  ProxiesViewType,
  ProxyCardSize,
  ThemeModeOption,
} from '../common/FlTheme';
import { VpnState } from '../common/Constants';
import { Failure } from '../common/Failure';

// The Core reports 0xffff for a proxy with no delay history; keep a distinct local sentinel.
export const UNTESTED_PROXY_DELAY: number = -3;

export interface Traffic {
  up: number;
  down: number;
  totalUp: number;
  totalDown: number;
}

export interface MemoryStats {
  rss: number;
  heapInuse: number;
  heapIdle: number;
  stackInuse: number;
  runtimeOther: number;
}

export interface ConfigCounts {
  groups: number;
  proxies: number;
  rules: number;
  providers: number;
}

export interface ProxyNode {
  name: string;
  type: string;
  delay: number;
  selected: boolean;
}

export interface ProxyGroup {
  name: string;
  type: string;
  now: string;
  hidden?: boolean;
  nodes: ProxyNode[];
}

export type ProfileSourceType = 'url' | 'file' | 'text';
export type AccessControlMode = 'blacklist' | 'whitelist';

export interface GeoFileStat {
  exists: boolean;
  sizeBytes: number;
  mtimeMs: number;
}

export interface ProfileInfo {
  id: string;
  name: string;
  path: string;
  sourceType: ProfileSourceType;
  url: string;
  updatedAt: number;
  sizeBytes: number;
  current: boolean;
}

export interface ConnectionItem {
  id: string;
  network: string;
  type: string;
  host: string;
  destIp: string;
  destPort: number;
  sourceIp: string;
  sourcePort: number;
  rule: string;
  rulePayload: string;
  chains: string[];
  upload: number;
  download: number;
  start: number;
}

export interface LogEntry {
  id: number;
  level: string;
  payload: string;
  time: number;
}

export interface ProviderItem {
  name: string;
  kind: string;
  type: string;
  vehicleType: string;
  count: number;
  updatedAt: number;
}

export interface RuleItem {
  type: string;
  payload: string;
  proxy: string;
  size: number;
}

export interface ServiceTargetDef {
  id: string;
  label: string;
  icon: string;
  url: string;
}

export interface ServiceCheckState {
  status: string;
  delay: number;
  checking: boolean;
}

export interface ExitIpInfo {
  ok: boolean;
  ip: string;
  countryCode: string;
  country: string;
  org: string;
  asn: string;
  delay: number;
  checking: boolean;
  failed: boolean;
}

export interface AppSettings {
  themeMode: ThemeModeOption;
  pureBlack: boolean;
  primaryColor: string;
  floatingBar: boolean;
  liquidGlass: boolean;
  outboundMode: OutboundMode;
  proxiesViewType: ProxiesViewType;
  proxiesSortType: ProxiesSortType;
  proxyCardSize: ProxyCardSize;
  hideTimeoutProxies: boolean;
  mixedPort: number;
  allowLan: boolean;
  ipv6: boolean;
  tcpConcurrent: boolean;
  unifiedDelay: boolean;
  appendSystemDns: boolean;
  dnsMode: DnsEnhancedMode;
  nameservers: string;
  defaultNameservers: string;
  addedRules: string;
  delayTestUrl: string;
  delayTestTimeout: number;
  autoCloseConnections: boolean;
  onlyStatisticsProxy: boolean;
  openLogs: boolean;
  logLevel: string;
  hideIp: boolean;
  developerMode: boolean;
  accessControlEnable: boolean;
  accessControlMode: AccessControlMode;
  accessControlBundles: string;
  dashboardCards: string[];
}

export interface AppSettingsPatch {
  themeMode?: ThemeModeOption;
  pureBlack?: boolean;
  primaryColor?: string;
  floatingBar?: boolean;
  liquidGlass?: boolean;
  outboundMode?: OutboundMode;
  proxiesViewType?: ProxiesViewType;
  proxiesSortType?: ProxiesSortType;
  proxyCardSize?: ProxyCardSize;
  hideTimeoutProxies?: boolean;
  mixedPort?: number;
  allowLan?: boolean;
  ipv6?: boolean;
  tcpConcurrent?: boolean;
  unifiedDelay?: boolean;
  appendSystemDns?: boolean;
  dnsMode?: DnsEnhancedMode;
  nameservers?: string;
  defaultNameservers?: string;
  addedRules?: string;
  delayTestUrl?: string;
  delayTestTimeout?: number;
  autoCloseConnections?: boolean;
  onlyStatisticsProxy?: boolean;
  openLogs?: boolean;
  logLevel?: string;
  hideIp?: boolean;
  developerMode?: boolean;
  accessControlEnable?: boolean;
  accessControlMode?: AccessControlMode;
  accessControlBundles?: string;
  dashboardCards?: string[];
}

export const DEFAULT_DASHBOARD_CARDS: string[] = [
  'currentOutbound',
  'networkSpeed',
  'outboundMode',
  'profiles',
  'proxyGroups',
];

export const ALL_DASHBOARD_CARDS: string[] = [
  'currentOutbound',
  'networkSpeed',
  'outboundMode',
  'vpnButton',
  'serviceStatus',
  'profiles',
  'proxyGroups',
  'connectionStats',
  'intranetIp',
  'memoryInfo',
];

export function createDefaultSettings(): AppSettings {
  return {
    themeMode: 'system',
    pureBlack: false,
    primaryColor: '#FF007AFF',
    floatingBar: true,
    liquidGlass: true,
    outboundMode: 'rule',
    proxiesViewType: 'tab',
    proxiesSortType: 'none',
    proxyCardSize: 'standard',
    hideTimeoutProxies: false,
    mixedPort: 7890,
    allowLan: false,
    ipv6: true,
    tcpConcurrent: true,
    unifiedDelay: true,
    appendSystemDns: true,
    dnsMode: 'fake-ip',
    nameservers: 'https://doh.pub/dns-query, https://dns.alidns.com/dns-query',
    defaultNameservers: '223.5.5.5, 119.29.29.29',
    addedRules: '',
    delayTestUrl: 'https://www.gstatic.com/generate_204',
    delayTestTimeout: 5000,
    autoCloseConnections: true,
    onlyStatisticsProxy: false,
    openLogs: true,
    logLevel: 'info',
    hideIp: false,
    developerMode: false,
    accessControlEnable: false,
    accessControlMode: 'blacklist',
    accessControlBundles: '',
    dashboardCards: DEFAULT_DASHBOARD_CARDS.slice(),
  };
}

export interface CoreEvent {
  type: string;
  payload: string;
}

@Observed
export class AppState {
  vpnState: VpnState = VpnState.STOPPED;
  vpnStartedAt: number = 0;
  traffic: Traffic = { up: 0, down: 0, totalUp: 0, totalDown: 0 };
  trafficHistoryUp: number[] = [];
  trafficHistoryDown: number[] = [];
  memory: MemoryStats = { rss: 0, heapInuse: 0, heapIdle: 0, stackInuse: 0, runtimeOther: 0 };
  counts: ConfigCounts = { groups: 0, proxies: 0, rules: 0, providers: 0 };
  groups: ProxyGroup[] = [];
  profiles: ProfileInfo[] = [];
  connections: ConnectionItem[] = [];
  logs: LogEntry[] = [];
  providers: ProviderItem[] = [];
  rules: RuleItem[] = [];
  localIp: string = '';
  exitInfo: ExitIpInfo = {
    ok: false,
    ip: '',
    countryCode: '',
    country: '',
    org: '',
    asn: '',
    delay: 0,
    checking: false,
    failed: false,
  };
  services: Record<string, ServiceCheckState> = {};
  testingNodes: Record<string, boolean> = {};
  settings: AppSettings = createDefaultSettings();
  systemDark: boolean = false;
  version: string = '';
  lastError: string = '';
  lastFailure?: Failure;
  statusMessage: string = '';
  importing: boolean = false;

  static storeKey(): string {
    return 'flclash_app_state';
  }
}
