export const APP_NAME: string = 'FlClash';
export const MISSION_LABEL: string = 'FlClash for Harmony';
export const BUNDLE_NAME: string = 'com.follow.clash.ohos';

export const LOG_DOMAIN: number = 0x5f10;
export const LOG_TAG: string = 'FlClash';

export const TUN_ADDRESS: string = '198.18.0.1';
export const TUN_PREFIX: number = 30;
export const TUN_MTU: number = 1500;
export const TUN_DNS: string = '198.18.0.2';
export const TUN_ROUTE: string = '0.0.0.0';
export const TUN_ROUTE_PREFIX: number = 0;
export const TUN_ADDRESS6: string = 'fdfe:dcba:9876::1';
export const TUN_PREFIX6: number = 126;
export const TUN_DNS6: string = 'fdfe:dcba:9876::2';
export const TUN_ROUTE6: string = '::';

export const STORE_PROFILES: string = 'flclash_profiles';
export const STORE_SETTINGS: string = 'flclash_settings';

export enum VpnState {
  STOPPED,
  STARTING,
  RUNNING,
  STOPPING,
  FAILED
}

export enum CoreMethodName {
  GET_VERSION = 'getVersion',
  GET_TRAFFIC = 'getTraffic',
  GET_MEMORY = 'getMemory',
  FORCE_GC = 'forceGc',
  GET_PROXIES = 'getProxies',
  GET_PROFILE = 'getProfile',
  CHANGE_PROXY = 'changeProxy',
  PATCH_CONFIG = 'patchConfig',
  RELOAD_CONFIG = 'reloadConfig',
  TEST_DELAY = 'testDelay',
  GET_CONNECTIONS = 'getConnections',
  CLOSE_CONNECTION = 'closeConnection',
  CLOSE_ALL_CONNECTIONS = 'closeAllConnections',
  PROBE_EXIT_IP = 'probeExitIp',
  CHECK_SERVICE = 'checkService',
  GET_PROVIDERS = 'getProviders',
  UPDATE_PROVIDER = 'updateProvider',
  GET_RULES = 'getRules',
  CLEAR_DNS_CACHE = 'clearDnsCache',
  UPDATE_DNS = 'updateDns',
  GET_LOGS = 'getLogs',
  CLEAR_LOGS = 'clearLogs'
}
