import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo, picker } from '@kit.CoreFileKit';
import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LOG_DOMAIN, LOG_TAG, STORE_PROFILES, STORE_SETTINGS } from '../common/Constants';
import {
  AppSettings,
  AppSettingsPatch,
  createDefaultSettings,
  ProfileInfo,
  ProfileSourceType,
} from '../model/Models';

const PROFILES_KEY: string = 'profiles_json';
const SELECTED_PROXIES_KEY: string = 'selected_proxies_json';
const SETTINGS_KEY: string = 'settings_json';
const PROFILES_DIR_NAME: string = 'profiles';

interface DownloadResult {
  content: string;
  filename: string;
}

interface BackupProfileEntry {
  info: ProfileInfo;
  content: string;
}

class BackupPayload {
  version: number = 1;
  exportedAt: number = 0;
  settings?: AppSettings;
  selectedProxies?: Record<string, string>;
  profiles?: BackupProfileEntry[];
}

export class ProfileManager {
  private static ensureProfilesDir(context: common.Context): string {
    const dir = `${context.filesDir}/${PROFILES_DIR_NAME}`;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
    } catch (_err) {
      try {
        fileIo.mkdirSync(dir, true);
      } catch (mkdirErr) {
        hilog.error(LOG_DOMAIN, LOG_TAG, `ensureProfilesDir failed: ${JSON.stringify(mkdirErr)}`);
      }
    }
    return dir;
  }

  private static createProfileId(): string {
    const now = Date.now();
    const suffix = Math.floor(Math.random() * 10000);
    return `profile_${now}_${suffix}`;
  }

  private static sanitizeName(raw: string, fallback: string): string {
    const trimmed = raw.trim();
    if (trimmed.length === 0) {
      return fallback;
    }
    return trimmed;
  }

  private static nameFromUrl(url: string): string {
    const withoutQuery = url.split('?')[0];
    const segments = withoutQuery.split('/').filter((part: string) => part.length > 0);
    if (segments.length >= 3) {
      const last = segments[segments.length - 1];
      try {
        const decoded = decodeURIComponent(last);
        if (decoded.length > 0) {
          return decoded;
        }
      } catch (_err) {
        if (last.length > 0) {
          return last;
        }
      }
    }
    if (segments.length >= 2) {
      return segments[1];
    }
    return 'Subscription';
  }

  private static nameFromUri(uri: string): string {
    const segments = uri.split('/').filter((part: string) => part.length > 0);
    if (segments.length > 0) {
      const last = segments[segments.length - 1];
      try {
        const decoded = decodeURIComponent(last);
        if (decoded.length > 0) {
          return decoded;
        }
      } catch (_err) {
        if (last.length > 0) {
          return last;
        }
      }
    }
    return 'Local Profile';
  }

  private static extractFilenameFromHeader(header: Object | undefined): string {
    if (header === undefined) {
      return '';
    }
    const record = header as Record<string, string>;
    const disposition = record['content-disposition'] ?? record['Content-Disposition'] ?? '';
    if (disposition.length === 0) {
      return '';
    }
    const utf8Match = /filename\*=UTF-8''([^;]+)/i.exec(disposition);
    if (utf8Match !== null && utf8Match.length > 1) {
      try {
        return decodeURIComponent(utf8Match[1].trim());
      } catch (_err) {
        return utf8Match[1].trim();
      }
    }
    const plainMatch = /filename="?([^";]+)"?/i.exec(disposition);
    if (plainMatch !== null && plainMatch.length > 1) {
      return plainMatch[1].trim();
    }
    return '';
  }

  private static writeTextFile(path: string, content: string): number {
    let fd: number = -1;
    try {
      const file = fileIo.openSync(
        path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC,
      );
      fd = file.fd;
      return fileIo.writeSync(fd, content);
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `writeTextFile failed: ${JSON.stringify(error)}`);
      throw new Error(`writeTextFile failed: ${JSON.stringify(error)}`);
    } finally {
      if (fd >= 0) {
        try {
          fileIo.closeSync(fd);
        } catch (_closeErr) {
          hilog.warn(LOG_DOMAIN, LOG_TAG, `close ${path} failed`);
        }
      }
    }
  }

  private static copyUriToFile(uri: string, destPath: string): number {
    let srcFd: number = -1;
    let dstFd: number = -1;
    try {
      const src = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      srcFd = src.fd;
      const dst = fileIo.openSync(
        destPath,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC,
      );
      dstFd = dst.fd;
      const buffer = new ArrayBuffer(16384);
      let totalBytes = 0;
      while (true) {
        const readLen = fileIo.readSync(srcFd, buffer);
        if (readLen <= 0) {
          break;
        }
        const chunk = readLen === buffer.byteLength ? buffer : buffer.slice(0, readLen);
        fileIo.writeSync(dstFd, chunk);
        totalBytes += readLen;
      }
      return totalBytes;
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `copyUriToFile failed: ${JSON.stringify(error)}`);
      throw new Error(`copyUriToFile failed: ${JSON.stringify(error)}`);
    } finally {
      if (srcFd >= 0) {
        try {
          fileIo.closeSync(srcFd);
        } catch (_closeErr) {
          hilog.warn(LOG_DOMAIN, LOG_TAG, `close ${uri} failed`);
        }
      }
      if (dstFd >= 0) {
        try {
          fileIo.closeSync(dstFd);
        } catch (_closeErr) {
          hilog.warn(LOG_DOMAIN, LOG_TAG, `close ${destPath} failed`);
        }
      }
    }
  }

  private static async downloadSubscription(url: string): Promise<DownloadResult> {
    const client = http.createHttp();
    try {
      const response = await client.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 30000,
        header: {
          'User-Agent': 'FlClash/ohos clash-verge/v1.0',
        },
      });
      if (response.responseCode < 200 || response.responseCode >= 300) {
        throw new Error(`HTTP ${response.responseCode}`);
      }
      const body = typeof response.result === 'string' ? response.result : '';
      if (body.trim().length === 0) {
        throw new Error('Downloaded profile content is empty');
      }
      const filename = ProfileManager.extractFilenameFromHeader(response.header);
      return { content: body, filename: filename };
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `downloadSubscription failed: ${JSON.stringify(error)}`);
      throw new Error(`downloadSubscription failed: ${JSON.stringify(error)}`);
    } finally {
      client.destroy();
    }
  }

  static loadProfiles(context: common.Context): ProfileInfo[] {
    try {
      const pref = preferences.getPreferencesSync(context, { name: STORE_PROFILES });
      const raw = pref.getSync(PROFILES_KEY, '[]') as string;
      const parsed = JSON.parse(raw) as ProfileInfo[];
      if (!Array.isArray(parsed)) {
        return [];
      }
      return parsed;
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `loadProfiles failed: ${JSON.stringify(error)}`);
      return [];
    }
  }

  static saveProfiles(context: common.Context, profiles: ProfileInfo[]): void {
    try {
      const pref = preferences.getPreferencesSync(context, { name: STORE_PROFILES });
      pref.putSync(PROFILES_KEY, JSON.stringify(profiles));
      pref.flush();
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `saveProfiles failed: ${JSON.stringify(error)}`);
    }
  }

  static loadSelectedProxies(context: common.Context): Record<string, string> {
    try {
      const pref = preferences.getPreferencesSync(context, { name: STORE_PROFILES });
      const raw = pref.getSync(SELECTED_PROXIES_KEY, '{}') as string;
      return JSON.parse(raw) as Record<string, string>;
    } catch (_err) {
      return {};
    }
  }

  static saveSelectedProxy(context: common.Context, groupName: string, proxyName: string): void {
    try {
      const current = ProfileManager.loadSelectedProxies(context);
      current[groupName] = proxyName;
      const pref = preferences.getPreferencesSync(context, { name: STORE_PROFILES });
      pref.putSync(SELECTED_PROXIES_KEY, JSON.stringify(current));
      pref.flush();
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `saveSelectedProxy failed: ${JSON.stringify(error)}`);
    }
  }

  static async importFromUrl(
    context: common.Context,
    rawUrl: string,
    customName: string = '',
  ): Promise<ProfileInfo> {
    const url = rawUrl.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      throw new Error('Please enter a valid http:// or https:// subscription URL');
    }
    const result = await ProfileManager.downloadSubscription(url);
    const dir = ProfileManager.ensureProfilesDir(context);
    const id = ProfileManager.createProfileId();
    const path = `${dir}/${id}.yaml`;
    const sizeBytes = ProfileManager.writeTextFile(path, result.content);
    const fallbackName = result.filename.length > 0
      ? result.filename
      : ProfileManager.nameFromUrl(url);
    const sourceType: ProfileSourceType = 'url';
    return {
      id: id,
      name: ProfileManager.sanitizeName(customName, fallbackName),
      path: path,
      sourceType: sourceType,
      url: url,
      updatedAt: Date.now(),
      sizeBytes: sizeBytes,
      current: true,
    };
  }

  static async importFromFile(context: common.Context): Promise<ProfileInfo | undefined> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ['.yaml', '.yml', '.txt', '.conf'];
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.select(options);
    if (uris.length === 0) {
      return undefined;
    }
    const uri = uris[0];
    const dir = ProfileManager.ensureProfilesDir(context);
    const id = ProfileManager.createProfileId();
    const path = `${dir}/${id}.yaml`;
    const sizeBytes = ProfileManager.copyUriToFile(uri, path);
    if (sizeBytes <= 0) {
      ProfileManager.removeFileQuietly(path);
      throw new Error('Selected configuration file is empty');
    }
    const sourceType: ProfileSourceType = 'file';
    return {
      id: id,
      name: ProfileManager.nameFromUri(uri),
      path: path,
      sourceType: sourceType,
      url: '',
      updatedAt: Date.now(),
      sizeBytes: sizeBytes,
      current: true,
    };
  }

  static importFromText(
    context: common.Context,
    rawContent: string,
    customName: string = '',
  ): ProfileInfo {
    const content = rawContent.trim();
    if (content.length === 0) {
      throw new Error('Configuration content cannot be empty');
    }
    const dir = ProfileManager.ensureProfilesDir(context);
    const id = ProfileManager.createProfileId();
    const path = `${dir}/${id}.yaml`;
    const sizeBytes = ProfileManager.writeTextFile(path, content);
    const sourceType: ProfileSourceType = 'text';
    return {
      id: id,
      name: ProfileManager.sanitizeName(customName, 'Pasted Config'),
      path: path,
      sourceType: sourceType,
      url: '',
      updatedAt: Date.now(),
      sizeBytes: sizeBytes,
      current: true,
    };
  }

  static async updateUrlProfile(profile: ProfileInfo): Promise<ProfileInfo> {
    if (profile.sourceType !== 'url' || profile.url.length === 0) {
      throw new Error('Only URL subscriptions can be updated');
    }
    const result = await ProfileManager.downloadSubscription(profile.url);
    const sizeBytes = ProfileManager.writeTextFile(profile.path, result.content);
    return {
      id: profile.id,
      name: profile.name,
      path: profile.path,
      sourceType: profile.sourceType,
      url: profile.url,
      updatedAt: Date.now(),
      sizeBytes: sizeBytes,
      current: profile.current,
    };
  }

  static removeFileQuietly(path: string): void {
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (_err) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `removeFileQuietly ignored for ${path}`);
    }
  }

  static readProfileContent(path: string): string {
    try {
      if (!fileIo.accessSync(path)) {
        return '';
      }
      return fileIo.readTextSync(path);
    } catch (_err) {
      return '';
    }
  }

  static saveProfileContent(path: string, content: string): number {
    return ProfileManager.writeTextFile(path, content);
  }

  static loadSettings(context: common.Context): AppSettings {
    const defaults = createDefaultSettings();
    try {
      const pref = preferences.getPreferencesSync(context, { name: STORE_SETTINGS });
      const raw = pref.getSync(SETTINGS_KEY, '') as string;
      if (raw.length === 0) {
        return defaults;
      }
      const parsed = JSON.parse(raw) as AppSettingsPatch;
      return {
        themeMode: parsed.themeMode ?? defaults.themeMode,
        pureBlack: parsed.pureBlack ?? defaults.pureBlack,
        primaryColor: parsed.primaryColor ?? defaults.primaryColor,
        floatingBar: parsed.floatingBar ?? defaults.floatingBar,
        liquidGlass: parsed.liquidGlass ?? defaults.liquidGlass,
        outboundMode: parsed.outboundMode ?? defaults.outboundMode,
        proxiesViewType: parsed.proxiesViewType ?? defaults.proxiesViewType,
        proxiesSortType: parsed.proxiesSortType ?? defaults.proxiesSortType,
        proxyCardSize: parsed.proxyCardSize ?? defaults.proxyCardSize,
        hideTimeoutProxies: parsed.hideTimeoutProxies ?? defaults.hideTimeoutProxies,
        mixedPort: parsed.mixedPort ?? defaults.mixedPort,
        allowLan: parsed.allowLan ?? defaults.allowLan,
        ipv6: parsed.ipv6 ?? defaults.ipv6,
        tcpConcurrent: parsed.tcpConcurrent ?? defaults.tcpConcurrent,
        unifiedDelay: parsed.unifiedDelay ?? defaults.unifiedDelay,
        appendSystemDns: parsed.appendSystemDns ?? defaults.appendSystemDns,
        dnsMode: parsed.dnsMode ?? defaults.dnsMode,
        nameservers: parsed.nameservers ?? defaults.nameservers,
        defaultNameservers: parsed.defaultNameservers ?? defaults.defaultNameservers,
        addedRules: parsed.addedRules ?? defaults.addedRules,
        delayTestUrl: parsed.delayTestUrl ?? defaults.delayTestUrl,
        delayTestTimeout: parsed.delayTestTimeout ?? defaults.delayTestTimeout,
        autoCloseConnections: parsed.autoCloseConnections ?? defaults.autoCloseConnections,
        onlyStatisticsProxy: parsed.onlyStatisticsProxy ?? defaults.onlyStatisticsProxy,
        openLogs: parsed.openLogs ?? defaults.openLogs,
        logLevel: parsed.logLevel ?? defaults.logLevel,
        hideIp: parsed.hideIp ?? defaults.hideIp,
        developerMode: parsed.developerMode ?? defaults.developerMode,
        accessControlEnable: parsed.accessControlEnable ?? defaults.accessControlEnable,
        accessControlMode: parsed.accessControlMode ?? defaults.accessControlMode,
        accessControlBundles: parsed.accessControlBundles ?? defaults.accessControlBundles,
        dashboardCards: Array.isArray(parsed.dashboardCards) && parsed.dashboardCards.length > 0
          ? parsed.dashboardCards
          : defaults.dashboardCards,
      };
    } catch (error) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `loadSettings failed: ${JSON.stringify(error)}`);
      return defaults;
    }
  }

  static saveSettings(context: common.Context, settings: AppSettings): void {
    try {
      const pref = preferences.getPreferencesSync(context, { name: STORE_SETTINGS });
      pref.putSync(SETTINGS_KEY, JSON.stringify(settings));
      pref.flush();
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `saveSettings failed: ${JSON.stringify(error)}`);
    }
  }

  static async exportBackup(context: common.Context): Promise<boolean> {
    const profiles = ProfileManager.loadProfiles(context);
    const entries: BackupProfileEntry[] = profiles.map((p: ProfileInfo): BackupProfileEntry => {
      return {
        info: p,
        content: ProfileManager.readProfileContent(p.path),
      };
    });
    const payload = new BackupPayload();
    payload.version = 1;
    payload.exportedAt = Date.now();
    payload.settings = ProfileManager.loadSettings(context);
    payload.selectedProxies = ProfileManager.loadSelectedProxies(context);
    payload.profiles = entries;
    const json = JSON.stringify(payload, null, 2);
    const saveOpts = new picker.DocumentSaveOptions();
    saveOpts.newFileNames = [`flclash_backup_${Date.now()}.json`];
    const docPicker = new picker.DocumentViewPicker(context);
    const uris = await docPicker.save(saveOpts);
    if (uris.length === 0) {
      return false;
    }
    ProfileManager.writeTextFile(uris[0], json);
    return true;
  }

  static async importBackup(context: common.Context): Promise<boolean> {
    const selectOpts = new picker.DocumentSelectOptions();
    selectOpts.maxSelectNumber = 1;
    selectOpts.fileSuffixFilters = ['.json'];
    const docPicker = new picker.DocumentViewPicker(context);
    const uris = await docPicker.select(selectOpts);
    if (uris.length === 0) {
      return false;
    }
    let raw = '';
    try {
      const src = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
      try {
        const stat = fileIo.statSync(src.fd);
        const buf = new ArrayBuffer(Math.max(1, stat.size));
        const readLen = fileIo.readSync(src.fd, buf);
        const slice = buf.slice(0, readLen);
        const bytes = new Uint8Array(slice);
        let out = '';
        for (let i = 0; i < bytes.length; i++) {
          out += String.fromCharCode(bytes[i]);
        }
        try {
          raw = decodeURIComponent(escape(out));
        } catch (_decodeErr) {
          raw = fileIo.readTextSync(uris[0]);
        }
      } finally {
        try {
          fileIo.closeSync(src);
        } catch (_closeErr) {
          hilog.warn(LOG_DOMAIN, LOG_TAG, 'importBackup close source failed');
        }
      }
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `importBackup read failed: ${JSON.stringify(error)}`);
      return false;
    }
    const parsed = JSON.parse(raw) as BackupPayload;
    if (parsed.settings !== undefined) {
      try {
        const pref = preferences.getPreferencesSync(context, { name: STORE_SETTINGS });
        pref.putSync(SETTINGS_KEY, JSON.stringify(parsed.settings));
        pref.flush();
      } catch (error) {
        hilog.error(LOG_DOMAIN, LOG_TAG, `importBackup settings failed: ${JSON.stringify(error)}`);
      }
    }
    if (parsed.selectedProxies !== undefined) {
      try {
        const pref = preferences.getPreferencesSync(context, { name: STORE_PROFILES });
        pref.putSync(SELECTED_PROXIES_KEY, JSON.stringify(parsed.selectedProxies));
        pref.flush();
      } catch (error) {
        hilog.error(LOG_DOMAIN, LOG_TAG, `importBackup proxies failed: ${JSON.stringify(error)}`);
      }
    }
    if (Array.isArray(parsed.profiles) && parsed.profiles.length > 0) {
      const dir = ProfileManager.ensureProfilesDir(context);
      const restored: ProfileInfo[] = [];
      for (const entry of parsed.profiles) {
        const id = entry.info.id.length > 0 ? entry.info.id : ProfileManager.createProfileId();
        const path = `${dir}/${id}.yaml`;
        const sizeBytes = ProfileManager.writeTextFile(path, entry.content);
        restored.push({
          id: id,
          name: entry.info.name,
          path: path,
          sourceType: entry.info.sourceType,
          url: entry.info.url,
          updatedAt: entry.info.updatedAt,
          sizeBytes: sizeBytes,
          current: entry.info.current,
        });
      }
      ProfileManager.saveProfiles(context, restored);
    }
    return true;
  }
}
