import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import {
  DnsEnhancedMode,
  FlTheme,
  PRESET_PRIMARY_COLORS,
  ThemeModeOption,
  ThemePalette,
} from '../common/FlTheme';
import { ProfileManager } from '../core/ProfileManager';
import { AppLanguage, getLanguage, languageName, t } from '../common/I18n';
import {
  AccessControlMode,
  AppSettings,
  ConnectionItem,
  GeoFileStat,
  LogEntry,
  MemoryStats,
  ProfileInfo,
  ProviderItem,
  RuleItem,
} from '../model/Models';
import { AppStateStore } from '../store/AppStateStore';
import {
  copyTextToClipboard,
  formatBytes,
  formatRelativeTime,
  NullStatusView,
  SelectionBadge,
  showToast,
} from './UiHelpers';
import { AmbientLight } from './AmbientLight';

interface PresetBundleItem {
  labelKey: string;
  bundle: string;
}

const PRESET_BUNDLES: PresetBundleItem[] = [
  { labelKey: 'preset.wechat', bundle: 'com.tencent.wechat' },
  { labelKey: 'preset.alipay', bundle: 'com.alipay.mobile.client' },
  { labelKey: 'preset.huaweiBrowser', bundle: 'com.huawei.hmos.browser' },
  { labelKey: 'preset.appGallery', bundle: 'com.huawei.hmsapp.appgallery' },
  { labelKey: 'preset.bilibili', bundle: 'yylx.danmaku.bili' },
  { labelKey: 'preset.douyin', bundle: 'com.ss.hm.ugc.aweme' },
];

const LANGUAGE_ROWS: AppLanguage[] = ['zh', 'en', 'ja', 'ko'];

const DISCLAIMER_KEYS: string[] = [
  'disclaimer.1',
  'disclaimer.2',
  'disclaimer.3',
  'disclaimer.4',
  'disclaimer.5',
  'disclaimer.6',
  'disclaimer.7',
  'disclaimer.8',
  'disclaimer.9',
  'disclaimer.10',
];

@Component
export struct ToolsSubPageHost {
  private store: AppStateStore = AppStateStore.getInstance();

  @Prop route: string = '';
  @Prop settings: AppSettings;
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop connections: ConnectionItem[] = [];
  @Prop logs: LogEntry[] = [];
  @Prop providers: ProviderItem[] = [];
  @Prop rules: RuleItem[] = [];
  @Prop profiles: ProfileInfo[] = [];
  @Prop memory: MemoryStats = { rss: 0, heapInuse: 0, heapIdle: 0, stackInuse: 0, runtimeOther: 0 };
  @Prop version: string = '';

  onPop: () => void = () => {};

  @State private reqTab: 'connections' | 'rules' = 'connections';
  @State private reqSearch: string = '';
  @State private logSearch: string = '';
  @State private logLevelFilter: string = 'all';

  @State private portText: string = '7890';
  @State private delayUrlText: string = '';
  @State private delayTimeoutText: string = '5000';

  @State private nsText: string = '';
  @State private defaultNsText: string = '';
  @State private addedRulesText: string = '';

  @State private bundlesText: string = '';

  @State private editorName: string = '';
  @State private editorYaml: string = '';

  @State private aboutTapCount: number = 0;
  @State private probeSummary: string = '';

  aboutToAppear(): void {
    this.portText = `${this.settings.mixedPort}`;
    this.delayUrlText = this.settings.delayTestUrl;
    this.delayTimeoutText = `${this.settings.delayTestTimeout}`;
    this.nsText = this.settings.nameservers;
    this.defaultNsText = this.settings.defaultNameservers;
    this.addedRulesText = this.settings.addedRules;
    this.bundlesText = this.settings.accessControlBundles;

    if (this.route === 'requests' || this.route === 'resources') {
      this.store.refreshRuntimeDetails();
      this.store.refreshResourcesAndRules();
    } else if (this.route === 'logs') {
      this.store.refreshRuntimeDetails();
    } else if (this.route.startsWith('profileEditor:')) {
      const id = this.route.substring('profileEditor:'.length);
      const target = this.profiles.find((p: ProfileInfo) => p.id === id);
      if (target !== undefined) {
        this.editorName = target.name;
        this.editorYaml = ProfileManager.readProfileContent(target.path);
      }
    }
  }

  private pageTitle(): string {
    if (this.route.startsWith('profileEditor:')) {
      return t('page.editYaml');
    }
    switch (this.route) {
      case 'requests':
        return t('page.requests');
      case 'resources':
        return t('page.resources');
      case 'logs':
        return t('page.logs');
      case 'language':
        return t('page.language');
      case 'theme':
        return t('page.theme');
      case 'accessControl':
        return t('page.accessControl');
      case 'backup':
        return t('page.backup');
      case 'advancedConfig':
        return t('page.advanced');
      case 'generalConfig':
        return t('page.general');
      case 'disclaimer':
        return t('page.disclaimer');
      case 'developer':
        return t('page.developer');
      case 'about':
        return t('page.about');
      default:
        return t('page.settings');
    }
  }

  private filteredConnections(): ConnectionItem[] {
    const q = this.reqSearch.trim().toLowerCase();
    if (q.length === 0) {
      return this.connections;
    }
    return this.connections.filter((c: ConnectionItem) => {
      return c.host.toLowerCase().includes(q) ||
        c.destIp.toLowerCase().includes(q) ||
        c.rule.toLowerCase().includes(q) ||
        c.chains.join(' ').toLowerCase().includes(q);
    });
  }

  private filteredRules(): RuleItem[] {
    const q = this.reqSearch.trim().toLowerCase();
    if (q.length === 0) {
      return this.rules.slice(0, 250);
    }
    return this.rules
      .filter((r: RuleItem) => {
        return r.payload.toLowerCase().includes(q) ||
          r.type.toLowerCase().includes(q) ||
          r.proxy.toLowerCase().includes(q);
      })
      .slice(0, 250);
  }

  private filteredLogs(): LogEntry[] {
    const q = this.logSearch.trim().toLowerCase();
    return this.logs.filter((item: LogEntry) => {
      if (this.logLevelFilter !== 'all' && item.level.toLowerCase() !== this.logLevelFilter) {
        return false;
      }
      if (q.length > 0 && !item.payload.toLowerCase().includes(q)) {
        return false;
      }
      return true;
    });
  }

  private logLevelColor(level: string): string {
    const lv = level.toLowerCase();
    if (lv === 'error' || lv === 'err') {
      return this.palette.error;
    }
    if (lv === 'warning' || lv === 'warn') {
      return this.palette.warning;
    }
    if (lv === 'info') {
      return this.palette.primary;
    }
    return this.palette.onSurfaceVariant;
  }

  private toggleBundlePreset(bundle: string): void {
    const lines = this.bundlesText
      .split('\n')
      .map((s: string) => s.trim())
      .filter((s: string) => s.length > 0);
    const idx = lines.indexOf(bundle);
    if (idx >= 0) {
      lines.splice(idx, 1);
    } else {
      lines.push(bundle);
    }
    this.bundlesText = lines.join('\n');
    this.store.updateSettings({ accessControlBundles: this.bundlesText });
  }

  private isBundleSelected(bundle: string): boolean {
    const lines = this.bundlesText
      .split('\n')
      .map((s: string) => s.trim());
    return lines.includes(bundle);
  }

  @Builder
  private SwitchItem(title: string, subtitle: string, value: boolean, onToggle: (v: boolean) => void): void {
    Row({ space: 12 }) {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        if (subtitle.length > 0) {
          Text(subtitle)
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: value })
        .selectedColor(this.palette.primary)
        .onChange((v: boolean) => {
          if (v !== value) {
            onToggle(v);
          }
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
  }

  @Builder
  private RequestsPage(): void {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Text(t('requests.activeTab', `${this.connections.length}`))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.reqTab === 'connections' ? this.palette.onPrimary : this.palette.onSurface)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(36)
          .backgroundColor(this.reqTab === 'connections' ? this.palette.primary : this.palette.card)
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.reqTab = 'connections';
          })

        Text(t('requests.rulesTab', `${this.rules.length}`))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.reqTab === 'rules' ? this.palette.onPrimary : this.palette.onSurface)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(36)
          .backgroundColor(this.reqTab === 'rules' ? this.palette.primary : this.palette.card)
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.reqTab = 'rules';
            if (this.rules.length === 0) {
              this.store.refreshResourcesAndRules();
            }
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })

      Row({ space: 8 }) {
        Row({ space: 6 }) {
          FlGlyph({ name: GlyphName.Search, glyphSize: 16, color: this.palette.onSurfaceVariant })
          TextInput({
            placeholder: this.reqTab === 'connections' ? t('requests.searchConn') : t('requests.searchRule'),
            text: this.reqSearch,
          })
            .layoutWeight(1)
            .height(38)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .placeholderColor(this.palette.onSurfaceVariant)
            .backgroundColor(Color.Transparent)
            .padding({ left: 2, right: 2 })
            .onChange((v: string) => {
              this.reqSearch = v;
            })
        }
        .layoutWeight(1)
        .padding({ left: 12, right: 10 })
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(18)

        Text(t('requests.clearDns'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.palette.primarySoft)
          .borderRadius(16)
          .onClick(() => {
            this.store.clearDnsCache().then(() => {
              showToast(this.getUIContext(), t('toast.dnsCleared'), 1600);
            });
          })

        if (this.reqTab === 'connections' && this.connections.length > 0) {
          Text(t('requests.closeAll'))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.error)
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor(this.palette.errorContainer)
            .borderRadius(16)
            .onClick(() => {
              this.store.closeAllConnections();
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16 })

      if (this.reqTab === 'connections') {
        if (this.filteredConnections().length === 0) {
          NullStatusView({
            glyph: GlyphName.Requests,
            title: t('requests.emptyTitle'),
            subtitle: t('requests.emptySubtitle'),
            palette: this.palette,
          })
        } else {
          List({ space: 10 }) {
            ForEach(this.filteredConnections(), (conn: ConnectionItem) => {
              ListItem() {
                Column({ space: 8 }) {
                  Row({ space: 8 }) {
                    Text(conn.network.toUpperCase())
                      .fontSize(10)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.palette.primary)
                      .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                      .backgroundColor(this.palette.primarySoft)
                      .borderRadius(8)

                    Text(
                      conn.host.length > 0
                        ? `${conn.host}:${conn.destPort}`
                        : `${conn.destIp}:${conn.destPort}`,
                    )
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.palette.onSurface)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)

                    Stack({ alignContent: Alignment.Center }) {
                      FlGlyph({ name: GlyphName.Close, glyphSize: 14, color: this.palette.onSurfaceVariant })
                    }
                    .width(26)
                    .height(26)
                    .borderRadius(13)
                    .backgroundColor(this.palette.block)
                    .onClick(() => {
                      this.store.closeConnection(conn.id);
                    })
                  }
                  .width('100%')

                  Text(`${conn.rule}${conn.rulePayload.length > 0 ? ` (${conn.rulePayload})` : ''}  →  ${conn.chains.slice().reverse().join(' → ')}`)
                    .fontSize(12)
                    .fontColor(this.palette.primary)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')

                  Row() {
                    Text(`↑ ${formatBytes(conn.upload)}   ↓ ${formatBytes(conn.download)}`)
                      .fontSize(11)
                      .fontColor(this.palette.onSurfaceVariant)
                    Blank()
                    if (conn.destIp.length > 0 && conn.host.length > 0) {
                      Text(conn.destIp)
                        .fontSize(11)
                        .fontColor(this.palette.onSurfaceVariant)
                    }
                  }
                  .width('100%')
                }
                .width('100%')
                .padding(14)
                .backgroundColor(this.palette.card)
                .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
                .borderRadius(20)
              }
            }, (conn: ConnectionItem) => conn.id)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16, bottom: 28 })
          .scrollBar(BarState.Off)
        }
      } else {
        if (this.filteredRules().length === 0) {
          NullStatusView({
            glyph: GlyphName.Rules,
            title: t('requests.noRules'),
            subtitle: t('requests.noRulesSubtitle'),
            palette: this.palette,
          })
        } else {
          List({ space: 8 }) {
            ForEach(this.filteredRules(), (rule: RuleItem, index: number) => {
              ListItem() {
                Row({ space: 10 }) {
                  Column({ space: 3 }) {
                    Text(rule.payload.length > 0 ? rule.payload : t('requests.matchFallback'))
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(this.palette.onSurface)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(rule.type)
                      .fontSize(11)
                      .fontColor(this.palette.onSurfaceVariant)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text(rule.proxy)
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.palette.primary)
                    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                    .backgroundColor(this.palette.primarySoft)
                    .borderRadius(FlTheme.radiusPill)
                }
                .width('100%')
                .padding({ left: 14, right: 14, top: 11, bottom: 11 })
                .backgroundColor(this.palette.card)
                .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
                .borderRadius(18)
              }
            }, (rule: RuleItem, index: number) => `${index}_${rule.type}_${rule.payload}`)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16, bottom: 28 })
          .scrollBar(BarState.Off)
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: 6 })
  }

  @Builder
  private GeoDataRow(filename: string, desc: string): void {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        FlGlyph({ name: GlyphName.Resources, glyphSize: 20, color: this.palette.primary })
      }
      .width(42)
      .height(42)
      .borderRadius(14)
      .backgroundColor(this.palette.primarySoft)

      Column({ space: 3 }) {
        Text(filename)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.onSurface)
        Text(`${desc} · ${this.geoStatText(filename)}`)
          .fontSize(12)
          .fontColor(this.palette.onSurfaceVariant)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.palette.card)
    .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
    .borderRadius(20)
  }

  private geoStatText(filename: string): string {
    const info: GeoFileStat = this.store.getBridge().getGeoFileInfo(filename);
    if (!info.exists) {
      return t('resources.builtinReady');
    }
    return `${formatBytes(info.sizeBytes)} · ${formatRelativeTime(info.mtimeMs)}`;
  }

  @Builder
  private ResourcesPage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Text(t('resources.geoTitle'))
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .width('100%')
          .padding({ left: 4 })

        this.GeoDataRow('GEOIP.metadb', t('resources.geoIpDesc'))
        this.GeoDataRow('GEOSITE.dat', t('resources.geoSiteDesc'))
        this.GeoDataRow('cacert.pem', t('resources.caCertDesc'))

        Row() {
          Text(t('resources.providers', `${this.providers.length}`))
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
          Blank()
          Text(t('resources.refresh'))
            .fontSize(13)
            .fontColor(this.palette.primary)
            .onClick(() => {
              this.store.refreshResourcesAndRules();
            })
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 8 })

        if (this.providers.length === 0) {
          Column({ space: 6 }) {
            Text(t('resources.none'))
              .fontSize(14)
              .fontColor(this.palette.onSurfaceVariant)
          }
          .width('100%')
          .padding(24)
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(20)
        } else {
          ForEach(this.providers, (p: ProviderItem) => {
            Row({ space: 12 }) {
              Column({ space: 3 }) {
                Text(p.name)
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.onSurface)
                Text(`${p.kind === 'rule' ? t('resources.ruleSet') : t('resources.nodeSet')} · ${p.vehicleType} · ${t('resources.entries', `${p.count}`)}`)
                  .fontSize(12)
                  .fontColor(this.palette.onSurfaceVariant)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Stack({ alignContent: Alignment.Center }) {
                FlGlyph({ name: GlyphName.Sync, glyphSize: 16, color: this.palette.primary })
              }
              .width(34)
              .height(34)
              .borderRadius(17)
              .backgroundColor(this.palette.primarySoft)
              .onClick(() => {
                this.store.updateResourceProvider(p.name).then((ok: boolean) => {
                  showToast(
                    this.getUIContext(),
                    ok ? t('toast.updated', p.name) : t('toast.updateFailed', p.name),
                  );
                });
              })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(this.palette.card)
            .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
            .borderRadius(20)
          }, (p: ProviderItem) => `${p.kind}_${p.name}`)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private LogsPage(): void {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Row({ space: 6 }) {
          FlGlyph({ name: GlyphName.Search, glyphSize: 16, color: this.palette.onSurfaceVariant })
          TextInput({ placeholder: t('logs.search'), text: this.logSearch })
            .layoutWeight(1)
            .height(38)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .placeholderColor(this.palette.onSurfaceVariant)
            .backgroundColor(Color.Transparent)
            .padding({ left: 2, right: 2 })
            .onChange((v: string) => {
              this.logSearch = v;
            })
        }
        .layoutWeight(1)
        .padding({ left: 12, right: 10 })
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(18)

        Text(t('common.copy'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.palette.primarySoft)
          .borderRadius(16)
          .onClick(() => {
            const text = this.filteredLogs()
              .map((l: LogEntry) => `[${l.level}] ${l.payload}`)
              .join('\n');
            copyTextToClipboard(this.getUIContext(), text, t('toast.logsCopied'));
          })

        Text(t('common.clear'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.error)
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.palette.errorContainer)
          .borderRadius(16)
          .onClick(() => {
            this.store.clearCoreLogsForDebug();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })

      Scroll() {
        Row({ space: 8 }) {
          ForEach(['all', 'info', 'warning', 'error', 'debug'], (lv: string) => {
            Text(lv === 'all' ? t('logs.all') : lv.toUpperCase())
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.logLevelFilter === lv ? this.palette.onPrimary : this.palette.onSurface)
              .padding({ left: 13, right: 13, top: 6, bottom: 6 })
              .backgroundColor(this.logLevelFilter === lv ? this.palette.primary : this.palette.card)
              .borderRadius(FlTheme.radiusPill)
              .onClick(() => {
                this.logLevelFilter = lv;
              })
          }, (lv: string) => lv)
        }
        .padding({ left: 16, right: 16 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      if (this.filteredLogs().length === 0) {
        NullStatusView({
          glyph: GlyphName.Logs,
          title: t('logs.emptyTitle'),
          subtitle: t('logs.emptySubtitle'),
          palette: this.palette,
        })
      } else {
        List({ space: 8 }) {
          ForEach(this.filteredLogs(), (entry: LogEntry) => {
            ListItem() {
              Column({ space: 4 }) {
                Row({ space: 8 }) {
                  Text(entry.level.toUpperCase())
                    .fontSize(10)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.logLevelColor(entry.level))
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor(this.palette.block)
                    .borderRadius(6)
                  Text(new Date(entry.time > 0 ? entry.time : Date.now()).toTimeString().substring(0, 8))
                    .fontSize(11)
                    .fontColor(this.palette.onSurfaceVariant)
                }
                Text(entry.payload)
                  .fontSize(12)
                  .fontColor(this.palette.onSurface)
                  .lineHeight(17)
                  .width('100%')
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(12)
              .backgroundColor(this.palette.card)
              .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
              .borderRadius(16)
            }
          }, (entry: LogEntry) => `${entry.id}_${entry.time}`)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, bottom: 28 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: 6 })
  }

  @Builder
  private LanguagePage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 6 }) {
          Text(t('language.current'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')
          Text(languageName(getLanguage()))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
            .width('100%')
          Text(t('language.systemDesc'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .lineHeight(18)
            .width('100%')
            .margin({ top: 2 })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('language.supported'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          ForEach(LANGUAGE_ROWS, (lang: AppLanguage) => {
            Row({ space: 12 }) {
              Text(languageName(lang))
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.onSurface)
                .layoutWeight(1)
              if (getLanguage() === lang) {
                SelectionBadge({ badgeSize: 22, color: this.palette.primary, fgColor: this.palette.onPrimary })
              }
            }
            .width('100%')
            .padding({ top: 6, bottom: 6 })
          }, (lang: AppLanguage) => lang)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Text(t('language.fallbackNote'))
          .fontSize(12)
          .fontColor(this.palette.onSurfaceVariant)
          .lineHeight(18)
          .width('100%')
          .padding({ left: 4, right: 4 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private ThemeModeButton(mode: ThemeModeOption, label: string): void {
    Text(label)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.settings.themeMode === mode ? this.palette.onPrimary : this.palette.onSurface)
      .textAlign(TextAlign.Center)
      .layoutWeight(1)
      .height(40)
      .backgroundColor(this.settings.themeMode === mode ? this.palette.primary : this.palette.block)
      .borderRadius(14)
      .onClick(() => {
        this.store.updateSettings({ themeMode: mode });
      })
  }

  @Builder
  private ThemePage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 12 }) {
          Text(t('theme.appearance'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')
          Row({ space: 8 }) {
            this.ThemeModeButton('system', t('theme.system'))
            this.ThemeModeButton('light', t('theme.light'))
            this.ThemeModeButton('dark', t('theme.dark'))
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 12 }) {
          Text(t('theme.accent'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(PRESET_PRIMARY_COLORS, (hex: string) => {
              Stack({ alignContent: Alignment.Center }) {
                Circle()
                  .width(38)
                  .height(38)
                  .fill(hex)
                if (this.settings.primaryColor.toUpperCase() === hex.toUpperCase()) {
                  FlGlyph({
                    name: GlyphName.Check,
                    glyphSize: 18,
                    color: '#FFFFFFFF',
                    strokeWeight: 2.5,
                  })
                }
              }
              .width('23%')
              .height(48)
              .onClick(() => {
                this.store.updateSettings({ primaryColor: hex });
              })
            }, (hex: string) => hex)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column() {
          this.SwitchItem(
            t('theme.pureBlack'),
            t('theme.pureBlackDesc'),
            this.settings.pureBlack,
            (v: boolean) => {
              this.store.updateSettings({ pureBlack: v });
            },
          )
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(
            t('theme.floatingBar'),
            t('theme.floatingBarDesc'),
            this.settings.floatingBar,
            (v: boolean) => {
              this.store.updateSettings({ floatingBar: v });
            },
          )
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(
            t('theme.liquidGlass'),
            t('theme.liquidGlassDesc'),
            this.settings.liquidGlass,
            (v: boolean) => {
              this.store.updateSettings({ liquidGlass: v });
            },
          )
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(
            t('theme.hideIp'),
            t('theme.hideIpDesc'),
            this.settings.hideIp,
            (v: boolean) => {
              this.store.updateSettings({ hideIp: v });
            },
          )
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private AccessControlPage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Column() {
          this.SwitchItem(
            t('access.enable'),
            t('access.enableDesc'),
            this.settings.accessControlEnable,
            (v: boolean) => {
              this.store.updateSettings({ accessControlEnable: v });
            },
          )
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('access.filterMode'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Row({ space: 8 }) {
            Text(t('access.blacklist'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.settings.accessControlMode === 'blacklist' ? this.palette.onPrimary : this.palette.onSurface)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(40)
              .backgroundColor(this.settings.accessControlMode === 'blacklist' ? this.palette.primary : this.palette.block)
              .borderRadius(14)
              .onClick(() => {
                const mode: AccessControlMode = 'blacklist';
                this.store.updateSettings({ accessControlMode: mode });
              })

            Text(t('access.whitelist'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.settings.accessControlMode === 'whitelist' ? this.palette.onPrimary : this.palette.onSurface)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(40)
              .backgroundColor(this.settings.accessControlMode === 'whitelist' ? this.palette.primary : this.palette.block)
              .borderRadius(14)
              .onClick(() => {
                const mode: AccessControlMode = 'whitelist';
                this.store.updateSettings({ accessControlMode: mode });
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('access.preset'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PRESET_BUNDLES, (item: PresetBundleItem) => {
              Text(t(item.labelKey))
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.isBundleSelected(item.bundle) ? this.palette.onPrimary : this.palette.onSurface)
                .padding({ left: 12, right: 12, top: 7, bottom: 7 })
                .backgroundColor(this.isBundleSelected(item.bundle) ? this.palette.primary : this.palette.block)
                .borderRadius(FlTheme.radiusPill)
                .margin({ right: 8, bottom: 8 })
                .onClick(() => {
                  this.toggleBundlePreset(item.bundle);
                })
            }, (item: PresetBundleItem) => item.bundle)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('access.bundleList'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          TextArea({
            placeholder: t('access.bundlePlaceholder'),
            text: this.bundlesText,
          })
            .width('100%')
            .height(140)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .placeholderColor(this.palette.onSurfaceVariant)
            .backgroundColor(this.palette.block)
            .borderRadius(14)
            .onChange((v: string) => {
              this.bundlesText = v;
            })

          Text(t('access.save'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onPrimary)
            .textAlign(TextAlign.Center)
            .width('100%')
            .height(44)
            .backgroundColor(this.palette.primary)
            .borderRadius(FlTheme.radiusPill)
            .onClick(() => {
              this.store.updateSettings({ accessControlBundles: this.bundlesText });
              showToast(this.getUIContext(), t('toast.bundlesSaved'), 2000);
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private BackupPage(): void {
    Column({ space: 14 }) {
      Column({ space: 12 }) {
        FlGlyph({ name: GlyphName.CloudSync, glyphSize: 36, color: this.palette.primary })
        Text(t('backup.title'))
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.onSurface)
        Text(t('backup.desc'))
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .lineHeight(19)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding(24)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
      .borderRadius(FlTheme.radiusListGroup)
      .alignItems(HorizontalAlign.Center)

      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Export, glyphSize: 18, color: this.palette.onPrimary })
        Text(t('backup.export'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onPrimary)
      }
      .width('100%')
      .height(48)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.palette.primary)
      .borderRadius(FlTheme.radiusPill)
      .onClick(() => {
        this.store.exportAppBackup();
      })

      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Profiles, glyphSize: 18, color: this.palette.primary })
        Text(t('backup.restore'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
      }
      .width('100%')
      .height(48)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
      .borderRadius(FlTheme.radiusPill)
      .onClick(() => {
        this.store.importAppBackup();
      })
    }
    .width('100%')
    .padding(16)
  }

  @Builder
  private AdvancedConfigPage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Column() {
          this.SwitchItem(t('adv.ipv6'), t('adv.ipv6Desc'), this.settings.ipv6, (v: boolean) => {
            this.store.updateSettings({ ipv6: v }, { ipv6: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(t('adv.tcp'), t('adv.tcpDesc'), this.settings.tcpConcurrent, (v: boolean) => {
            this.store.updateSettings({ tcpConcurrent: v }, { tcpConcurrent: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(t('adv.unified'), t('adv.unifiedDesc'), this.settings.unifiedDelay, (v: boolean) => {
            this.store.updateSettings({ unifiedDelay: v }, { unifiedDelay: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(t('adv.appendDns'), t('adv.appendDnsDesc'), this.settings.appendSystemDns, (v: boolean) => {
            this.store.updateSettings({ appendSystemDns: v }, undefined, true);
          })
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('adv.dnsMode'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Row({ space: 8 }) {
            Text(t('adv.fakeIp'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.settings.dnsMode === 'fake-ip' ? this.palette.onPrimary : this.palette.onSurface)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(38)
              .backgroundColor(this.settings.dnsMode === 'fake-ip' ? this.palette.primary : this.palette.block)
              .borderRadius(14)
              .onClick(() => {
                const mode: DnsEnhancedMode = 'fake-ip';
                this.store.updateSettings({ dnsMode: mode }, undefined, true);
              })

            Text(t('adv.redirHost'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.settings.dnsMode === 'normal' ? this.palette.onPrimary : this.palette.onSurface)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(38)
              .backgroundColor(this.settings.dnsMode === 'normal' ? this.palette.primary : this.palette.block)
              .borderRadius(14)
              .onClick(() => {
                const mode: DnsEnhancedMode = 'normal';
                this.store.updateSettings({ dnsMode: mode }, undefined, true);
              })
          }
          .width('100%')

          Text(t('adv.mainDns'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')
            .margin({ top: 4 })

          TextInput({ text: this.nsText, placeholder: 'https://doh.pub/dns-query' })
            .width('100%')
            .height(42)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .backgroundColor(this.palette.block)
            .borderRadius(12)
            .onChange((v: string) => {
              this.nsText = v;
            })

          Text(t('adv.defaultNs'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')

          TextInput({ text: this.defaultNsText, placeholder: '223.5.5.5, 119.29.29.29' })
            .width('100%')
            .height(42)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .backgroundColor(this.palette.block)
            .borderRadius(12)
            .onChange((v: string) => {
              this.defaultNsText = v;
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('adv.customRules'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          TextArea({
            placeholder: t('adv.rulesPlaceholder'),
            text: this.addedRulesText,
          })
            .width('100%')
            .height(120)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .placeholderColor(this.palette.onSurfaceVariant)
            .backgroundColor(this.palette.block)
            .borderRadius(12)
            .onChange((v: string) => {
              this.addedRulesText = v;
            })

          Text(t('adv.saveReload'))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onPrimary)
            .textAlign(TextAlign.Center)
            .width('100%')
            .height(46)
            .backgroundColor(this.palette.primary)
            .borderRadius(FlTheme.radiusPill)
            .onClick(() => {
              this.store.updateSettings(
                {
                  nameservers: this.nsText,
                  defaultNameservers: this.defaultNsText,
                  addedRules: this.addedRulesText,
                },
                undefined,
                true,
              );
              showToast(this.getUIContext(), t('toast.dnsReloaded'), 1800);
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private GeneralConfigPage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Column() {
          this.SwitchItem(t('general.allowLan'), t('general.allowLanDesc'), this.settings.allowLan, (v: boolean) => {
            this.store.updateSettings({ allowLan: v }, { allowLan: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(t('general.autoClose'), t('general.autoCloseDesc'), this.settings.autoCloseConnections, (v: boolean) => {
            this.store.updateSettings({ autoCloseConnections: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(t('general.onlyProxy'), t('general.onlyProxyDesc'), this.settings.onlyStatisticsProxy, (v: boolean) => {
            this.store.updateSettings({ onlyStatisticsProxy: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(t('general.openLogs'), t('general.openLogsDesc'), this.settings.openLogs, (v: boolean) => {
            this.store.updateSettings({ openLogs: v });
          })
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('general.logLevel'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Row({ space: 6 }) {
            ForEach(['info', 'warning', 'error', 'debug', 'silent'], (lv: string) => {
              Text(t(`logLevel.${lv}`))
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.settings.logLevel === lv ? this.palette.onPrimary : this.palette.onSurface)
                .textAlign(TextAlign.Center)
                .layoutWeight(1)
                .height(34)
                .backgroundColor(this.settings.logLevel === lv ? this.palette.primary : this.palette.block)
                .borderRadius(12)
                .onClick(() => {
                  this.store.updateSettings({ logLevel: lv }, { logLevel: lv });
                })
            }, (lv: string) => lv)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text(t('general.portTest'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Text(t('general.mixedPort'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')

          TextInput({ text: this.portText, placeholder: '7890' })
            .width('100%')
            .height(42)
            .type(InputType.Number)
            .fontSize(14)
            .fontColor(this.palette.onSurface)
            .backgroundColor(this.palette.block)
            .borderRadius(12)
            .onChange((v: string) => {
              this.portText = v;
            })

          Text(t('general.delayUrl'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')

          TextInput({ text: this.delayUrlText, placeholder: 'https://www.gstatic.com/generate_204' })
            .width('100%')
            .height(42)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .backgroundColor(this.palette.block)
            .borderRadius(12)
            .onChange((v: string) => {
              this.delayUrlText = v;
            })

          Row({ space: 8 }) {
            Text('Gstatic 204')
              .fontSize(11)
              .fontColor(this.palette.primary)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(this.palette.primarySoft)
              .borderRadius(10)
              .onClick(() => {
                this.delayUrlText = 'https://www.gstatic.com/generate_204';
              })
            Text('Cloudflare 204')
              .fontSize(11)
              .fontColor(this.palette.primary)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(this.palette.primarySoft)
              .borderRadius(10)
              .onClick(() => {
                this.delayUrlText = 'https://cp.cloudflare.com/generate_204';
              })
          }
          .width('100%')

          Text(t('general.delayTimeout'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')

          TextInput({ text: this.delayTimeoutText, placeholder: '5000' })
            .width('100%')
            .height(42)
            .type(InputType.Number)
            .fontSize(14)
            .fontColor(this.palette.onSurface)
            .backgroundColor(this.palette.block)
            .borderRadius(12)
            .onChange((v: string) => {
              this.delayTimeoutText = v;
            })

          Text(t('general.save'))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onPrimary)
            .textAlign(TextAlign.Center)
            .width('100%')
            .height(46)
            .backgroundColor(this.palette.primary)
            .borderRadius(FlTheme.radiusPill)
            .margin({ top: 4 })
            .onClick(() => {
              const port = Math.max(1024, Math.min(65535, parseInt(this.portText, 10) || 7890));
              const timeout = Math.max(1000, Math.min(20000, parseInt(this.delayTimeoutText, 10) || 5000));
              const url = this.delayUrlText.trim().length > 0
                ? this.delayUrlText.trim()
                : 'https://www.gstatic.com/generate_204';
              this.store.updateSettings(
                { mixedPort: port, delayTestUrl: url, delayTestTimeout: timeout },
                { mixedPort: port },
              );
              showToast(this.getUIContext(), t('toast.generalSaved'), 1800);
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private DisclaimerPage(): void {
    Scroll() {
      Column({ space: 10 }) {
        ForEach(DISCLAIMER_KEYS, (key: string) => {
          Text(t(key))
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .lineHeight(20)
            .width('100%')
            .padding(16)
            .backgroundColor(this.palette.card)
            .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
            .borderRadius(20)
        }, (key: string) => key)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private DeveloperPage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 8 }) {
          Text(t('developer.coreRuntime'))
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
            .width('100%')
          Text(t('developer.coreVersion', this.version))
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')
          Text(t('developer.vpnRpc', this.store.getBridge().hasVpnCore() ? t('common.yes') : t('common.no')))
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')
          Text(`Go Heap Inuse / Idle: ${formatBytes(this.memory.heapInuse)} / ${formatBytes(this.memory.heapIdle)}`)
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')
          if (this.probeSummary.length > 0) {
            Text(this.probeSummary)
              .fontSize(13)
              .fontColor(this.palette.primary)
              .width('100%')
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)

        Text(t('developer.probeExit'))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onPrimary)
          .textAlign(TextAlign.Center)
          .width('100%')
          .height(44)
          .backgroundColor(this.palette.primary)
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.probeSummary = t('developer.probing');
            this.store.probeExitAsync().then((res) => {
              this.probeSummary = res.ok
                ? t('developer.probeOk', res.ip, res.countryCode, res.org, res.delay)
                : t('developer.probeFailed', res.error);
            });
          })

        Text(t('developer.gc'))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .textAlign(TextAlign.Center)
          .width('100%')
          .height(44)
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.store.releaseMemory().then(() => {
              showToast(this.getUIContext(), t('toast.gcFinished'), 1500);
            });
          })

        Text(t('developer.disable'))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.error)
          .textAlign(TextAlign.Center)
          .width('100%')
          .height(44)
          .backgroundColor(this.palette.errorContainer)
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.store.updateSettings({ developerMode: false });
            this.onPop();
          })
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private AboutPage(): void {
    Scroll() {
      Column({ space: 18 }) {
        Column({ space: 12 }) {
          Image($r('app.media.app_icon'))
            .width(92)
            .height(92)
            .borderRadius(26)
            .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
            .onClick(() => {
              this.aboutTapCount++;
              if (this.aboutTapCount >= 5 && !this.settings.developerMode) {
                this.store.updateSettings({ developerMode: true });
                showToast(this.getUIContext(), t('toast.devOn'), 2000);
              }
            })

          Text('Clash for Harmony')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)

          Row({ space: 8 }) {
            Text('v0.9.5 · HarmonyOS 7')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.primary)
              .padding({ left: 12, right: 12, top: 5, bottom: 5 })
              .backgroundColor(this.palette.primarySoft)
              .borderRadius(FlTheme.radiusPill)

            Text('GPL-3.0')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.onSurfaceVariant)
              .padding({ left: 12, right: 12, top: 5, bottom: 5 })
              .backgroundColor(this.palette.card)
              .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
              .borderRadius(FlTheme.radiusPill)
          }

          Text(t('about.tagline'))
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
            .textAlign(TextAlign.Center)
            .lineHeight(19)
            .padding({ left: 18, right: 18 })
        }
        .width('100%')
        .padding({ top: 20, bottom: 8 })
        .alignItems(HorizontalAlign.Center)

        Column() {
          this.AboutInfoRow(t('about.core'), this.version)
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.AboutInfoRow(t('about.platform'), t('about.platformValue'))
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.AboutInfoRow(t('about.tunnel'), t('about.tunnelValue'))
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.AboutInfoRow(t('about.repo'), 'github.com/chen08209/FlClash')
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  private AboutInfoRow(label: string, val: string): void {
    Row({ space: 10 }) {
      Text(label)
        .fontSize(14)
        .fontColor(this.palette.onSurface)
      Blank()
      Text(val)
        .fontSize(13)
        .fontColor(this.palette.onSurfaceVariant)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(() => {
      copyTextToClipboard(this.getUIContext(), val, t('toast.copiedWithPrefix', val));
    })
  }

  @Builder
  private ProfileEditorPage(): void {
    Column({ space: 12 }) {
      TextInput({ text: this.editorName, placeholder: t('editor.name') })
        .width('100%')
        .height(44)
        .fontSize(15)
        .fontColor(this.palette.onSurface)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(16)
        .onChange((v: string) => {
          this.editorName = v;
        })

      TextArea({ text: this.editorYaml, placeholder: t('editor.yaml') })
        .width('100%')
        .layoutWeight(1)
        .fontSize(12)
        .fontColor(this.palette.onSurface)
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(18)
        .onChange((v: string) => {
          this.editorYaml = v;
        })

      Text(t('editor.save'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.onPrimary)
        .textAlign(TextAlign.Center)
        .width('100%')
        .height(46)
        .backgroundColor(this.palette.primary)
        .borderRadius(FlTheme.radiusPill)
        .onClick(() => {
          const id = this.route.substring('profileEditor:'.length);
          const ok = this.store.saveEditedProfile(id, this.editorName, this.editorYaml);
          if (ok) {
            showToast(this.getUIContext(), t('toast.yamlSaved'), 1600);
            this.onPop();
          }
        })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 24 })
  }

  build() {
    NavDestination() {
      Stack() {
        AmbientLight({
          palette: this.palette,
          active: FlTheme.glassEnabled(this.settings.liquidGlass),
          opacityScale: 0.9,
        })
        Column() {
          if (this.route === 'requests') {
            this.RequestsPage()
          } else if (this.route === 'resources') {
            this.ResourcesPage()
          } else if (this.route === 'logs') {
            this.LogsPage()
          } else if (this.route === 'language') {
            this.LanguagePage()
          } else if (this.route === 'theme') {
            this.ThemePage()
          } else if (this.route === 'accessControl') {
            this.AccessControlPage()
          } else if (this.route === 'backup') {
            this.BackupPage()
          } else if (this.route === 'advancedConfig') {
            this.AdvancedConfigPage()
          } else if (this.route === 'generalConfig') {
            this.GeneralConfigPage()
          } else if (this.route === 'disclaimer') {
            this.DisclaimerPage()
          } else if (this.route === 'developer') {
            this.DeveloperPage()
          } else if (this.route === 'about') {
            this.AboutPage()
          } else if (this.route.startsWith('profileEditor:')) {
            this.ProfileEditorPage()
          }
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
    }
    .title(this.pageTitle())
    .backgroundColor(this.palette.page)
  }
}
