import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import {
  DnsEnhancedMode,
  FlTheme,
  PRESET_PRIMARY_COLORS,
  ThemeModeOption,
  ThemePalette,
} from '../common/FlTheme';
import { ProfileManager } from '../core/ProfileManager';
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

interface PresetBundleItem {
  label: string;
  bundle: string;
}

const PRESET_BUNDLES: PresetBundleItem[] = [
  { label: '微信 (鸿蒙版)', bundle: 'com.tencent.wechat' },
  { label: '支付宝', bundle: 'com.alipay.mobile.client' },
  { label: '华为浏览器', bundle: 'com.huawei.hmos.browser' },
  { label: '华为应用市场', bundle: 'com.huawei.hmsapp.appgallery' },
  { label: '哔哩哔哩', bundle: 'yylx.danmaku.bili' },
  { label: '抖音', bundle: 'com.ss.hm.ugc.aweme' },
];

const DISCLAIMER_CLAUSES: string[] = [
  '1. 本软件（Clash for Harmony）为基于 Clash.Meta (Mihomo) 协议内核构建的开源跨平台网络代理工具客户端，遵循 GPL-3.0 开源许可协议发布。',
  '2. 本软件仅提供本地网络流量转发、规则分流与配置管理能力，不内置、不提供、不销售任何代理服务器节点或订阅服务。',
  '3. 用户需自行导入合法合规的网络配置，并对其所导入配置内容的安全性、合法性及完整性承担全部责任。',
  '4. 请严格遵守您所在国家或地区的法律法规（包括但不限于《中华人民共和国网络安全法》等相关规定），切勿将本软件用于任何非法用途。',
  '5. 使用第三方未知节点可能存在流量被记录或中间人攻击风险，建议仅使用受信任的加密传输协议并妥善保管个人敏感数据。',
  '6. 启用 HarmonyOS 系统级 VPN 扩展服务（VpnExtensionAbility）后，设备全局或指定应用的流量将经由本地虚拟网卡路由。',
  '7. 开发者不对因网络配置错误、第三方节点故障或不当操作导致的网络连接中断、资费消耗或数据损失承担连带责任。',
  '8. 本软件所有配置与运行状态均保存在设备本地应用沙箱内，不会在后台收集或上传用户的隐私浏览记录。',
  '9. 如需分流国内直连应用，建议使用“规则模式”或在“访问控制”中配置鸿蒙应用黑白名单。',
  '10. 继续使用本软件即视为您已完整阅读、理解并同意上述免责声明条款。',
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
      return '编辑 YAML 配置';
    }
    switch (this.route) {
      case 'requests':
        return '请求与规则';
      case 'resources':
        return '资源管理';
      case 'logs':
        return '核心日志';
      case 'language':
        return '语言';
      case 'theme':
        return '主题与外观';
      case 'accessControl':
        return '访问控制';
      case 'backup':
        return '备份与还原';
      case 'advancedConfig':
        return '高级配置';
      case 'generalConfig':
        return '常规设置';
      case 'disclaimer':
        return '免责声明';
      case 'developer':
        return '开发者模式';
      case 'about':
        return '关于 Clash for Harmony';
      default:
        return '设置';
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
        Text(`活跃连接 (${this.connections.length})`)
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

        Text(`分流规则 (${this.rules.length})`)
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
            placeholder: this.reqTab === 'connections' ? '搜索域名、IP 或节点链...' : '搜索规则内容或策略...',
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
        .borderRadius(18)

        Text('清 DNS')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.palette.primarySoft)
          .borderRadius(16)
          .onClick(() => {
            this.store.clearDnsCache().then(() => {
              showToast(this.getUIContext(), '已清空核心 DNS 缓存', 1600);
            });
          })

        if (this.reqTab === 'connections' && this.connections.length > 0) {
          Text('全关')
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
            title: '当前无活跃连接',
            subtitle: '启动 VPN 并产生网络请求后，此处将实时展示连接目标与分流链路',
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
            title: '暂无分流规则',
            subtitle: '加载有效配置后即可浏览全部路由规则',
            palette: this.palette,
          })
        } else {
          List({ space: 8 }) {
            ForEach(this.filteredRules(), (rule: RuleItem, index: number) => {
              ListItem() {
                Row({ space: 10 }) {
                  Column({ space: 3 }) {
                    Text(rule.payload.length > 0 ? rule.payload : 'MATCH (全局兜底)')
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
    .borderRadius(20)
  }

  private geoStatText(filename: string): string {
    const info: GeoFileStat = this.store.getBridge().getGeoFileInfo(filename);
    if (!info.exists) {
      return '内置就绪';
    }
    return `${formatBytes(info.sizeBytes)} · ${formatRelativeTime(info.mtimeMs)}`;
  }

  @Builder
  private ResourcesPage(): void {
    Scroll() {
      Column({ space: 14 }) {
        Text('内置地理数据库与证书')
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .width('100%')
          .padding({ left: 4 })

        this.GeoDataRow('GEOIP.metadb', 'IP 地理位置归属库')
        this.GeoDataRow('GEOSITE.dat', '域名分类集合数据库')
        this.GeoDataRow('cacert.pem', 'Mozilla 根证书信任链')

        Row() {
          Text(`外部资源提供者 (${this.providers.length})`)
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
          Blank()
          Text('刷新列表')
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
            Text('当前配置未引用外部 Provider')
              .fontSize(14)
              .fontColor(this.palette.onSurfaceVariant)
          }
          .width('100%')
          .padding(24)
          .backgroundColor(this.palette.card)
          .borderRadius(20)
        } else {
          ForEach(this.providers, (p: ProviderItem) => {
            Row({ space: 12 }) {
              Column({ space: 3 }) {
                Text(p.name)
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.onSurface)
                Text(`${p.kind === 'rule' ? '规则集' : '节点集'} · ${p.vehicleType} · ${p.count} 条目`)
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
                    ok ? `已更新 ${p.name}` : `更新 ${p.name} 失败`,
                  );
                });
              })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(this.palette.card)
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
          TextInput({ placeholder: '搜索日志关键字...', text: this.logSearch })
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
        .borderRadius(18)

        Text('复制')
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
            copyTextToClipboard(this.getUIContext(), text, '日志已复制');
          })

        Text('清空')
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
            Text(lv === 'all' ? '全部' : lv.toUpperCase())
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
          title: '暂无核心日志',
          subtitle: '运行代理或切换节点后，Go 核心产生的日志将在此处滚动输出',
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
    Column({ space: 12 }) {
      Column() {
        Row({ space: 12 }) {
          Column({ space: 2 }) {
            Text('简体中文 (跟随系统)')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.onSurface)
            Text('HarmonyOS 原生中文界面')
              .fontSize(12)
              .fontColor(this.palette.onSurfaceVariant)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          SelectionBadge({ badgeSize: 22, color: this.palette.primary, fgColor: this.palette.onPrimary })
        }
        .width('100%')
        .padding(16)
      }
      .width('100%')
      .backgroundColor(this.palette.card)
      .borderRadius(FlTheme.radiusListGroup)
    }
    .width('100%')
    .padding(16)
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
          Text('外观模式')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')
          Row({ space: 8 }) {
            this.ThemeModeButton('system', '跟随系统')
            this.ThemeModeButton('light', '浅色模式')
            this.ThemeModeButton('dark', '深色模式')
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 12 }) {
          Text('主题强调色')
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
        .borderRadius(FlTheme.radiusListGroup)

        Column() {
          this.SwitchItem(
            '纯黑深色模式 (AMOLED)',
            '深色模式下使用 #000000 纯黑背景降低功耗',
            this.settings.pureBlack,
            (v: boolean) => {
              this.store.updateSettings({ pureBlack: v });
            },
          )
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(
            'HarmonyOS 7 悬浮胶囊导航栏',
            '启用悬浮胶囊底栏；关闭则切换为贴底导航栏',
            this.settings.floatingBar,
            (v: boolean) => {
              this.store.updateSettings({ floatingBar: v });
            },
          )
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(
            'HarmonyOS 7 沉浸式液态玻璃材质',
            '使用 ImmersiveMaterial 动态模糊透光材质渲染导航栏',
            this.settings.liquidGlass,
            (v: boolean) => {
              this.store.updateSettings({ liquidGlass: v });
            },
          )
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem(
            '隐藏仪表盘出口 IP',
            '对公网出口 IP 地址进行打码脱敏展示',
            this.settings.hideIp,
            (v: boolean) => {
              this.store.updateSettings({ hideIp: v });
            },
          )
        }
        .width('100%')
        .backgroundColor(this.palette.card)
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
            '启用分应用 VPN 访问控制',
            '重启 VPN 后通过鸿蒙 VpnConfig 生效（上限 256 个应用）',
            this.settings.accessControlEnable,
            (v: boolean) => {
              this.store.updateSettings({ accessControlEnable: v });
            },
          )
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('过滤模式')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Row({ space: 8 }) {
            Text('黑名单 (绕过选中应用)')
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

            Text('白名单 (仅代理选中)')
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
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('常用鸿蒙应用快捷点选')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PRESET_BUNDLES, (item: PresetBundleItem) => {
              Text(item.label)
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
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('应用包名列表 (BundleName，每行一个)')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          TextArea({
            placeholder: '例如：\ncom.tencent.wechat\ncom.alipay.mobile.client',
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

          Text('保存应用名单')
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
              showToast(this.getUIContext(), '已保存名单，重新连接 VPN 后生效', 2000);
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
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
        Text('本地全量备份与还原')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.onSurface)
        Text('备份文件包含：所有已导入的配置及 YAML 原文、各策略组节点选择记录、主题与高级网络设置。')
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .lineHeight(19)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding(24)
      .backgroundColor(this.palette.card)
      .borderRadius(FlTheme.radiusListGroup)
      .alignItems(HorizontalAlign.Center)

      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Export, glyphSize: 18, color: this.palette.onPrimary })
        Text('导出 JSON 备份文件')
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
        Text('从本地备份文件还原')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
      }
      .width('100%')
      .height(48)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.palette.card)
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
          this.SwitchItem('IPv6 支持', '允许核心解析与转发 IPv6 流量', this.settings.ipv6, (v: boolean) => {
            this.store.updateSettings({ ipv6: v }, { ipv6: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem('TCP 并发连接', '并发尝试所有解析出的目标 IP 并择优握手', this.settings.tcpConcurrent, (v: boolean) => {
            this.store.updateSettings({ tcpConcurrent: v }, { tcpConcurrent: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem('统一延迟测速', '消除不同节点握手差异以测试真实往返延迟', this.settings.unifiedDelay, (v: boolean) => {
            this.store.updateSettings({ unifiedDelay: v }, { unifiedDelay: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem('附加系统 DNS', '将系统默认 DNS 追加至回退解析列表', this.settings.appendSystemDns, (v: boolean) => {
            this.store.updateSettings({ appendSystemDns: v }, undefined, true);
          })
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('DNS 增强模式')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Row({ space: 8 }) {
            Text('Fake-IP (推荐)')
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

            Text('Redir-Host / 标准')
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

          Text('主 DNS 服务器 (逗号分隔)')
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

          Text('引导 Default Nameservers (逗号分隔)')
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
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('自定义前置附加规则 (每行一条)')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          TextArea({
            placeholder: '例如：\nDOMAIN-SUFFIX,google.com,PROXY\nDOMAIN-KEYWORD,claude,PROXY',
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

          Text('保存并热重载核心配置')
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
              showToast(this.getUIContext(), 'DNS 与附加规则已重载生效', 1800);
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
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
          this.SwitchItem('允许局域网连接', '允许同一局域网设备连接本地混合代理端口', this.settings.allowLan, (v: boolean) => {
            this.store.updateSettings({ allowLan: v }, { allowLan: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem('切换节点自动断开旧连接', '避免长连接继续停留在切换前的旧节点', this.settings.autoCloseConnections, (v: boolean) => {
            this.store.updateSettings({ autoCloseConnections: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem('仅统计代理流量', '开启后直连 (DIRECT) 流量不计入速度图表', this.settings.onlyStatisticsProxy, (v: boolean) => {
            this.store.updateSettings({ onlyStatisticsProxy: v });
          })
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.SwitchItem('开启日志采集', '在工具页显示实时核心日志入口', this.settings.openLogs, (v: boolean) => {
            this.store.updateSettings({ openLogs: v });
          })
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('日志级别')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Row({ space: 6 }) {
            ForEach(['info', 'warning', 'error', 'debug', 'silent'], (lv: string) => {
              Text(lv)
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
        .borderRadius(FlTheme.radiusListGroup)

        Column({ space: 10 }) {
          Text('端口与延迟测速配置')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
            .width('100%')

          Text('HTTP / SOCKS5 混合端口')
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

          Text('延迟测速 URL')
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

          Text('测速超时 (毫秒)')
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

          Text('保存常规设置')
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
              showToast(this.getUIContext(), '常规设置已保存', 1800);
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(this.palette.card)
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
        ForEach(DISCLAIMER_CLAUSES, (clause: string) => {
          Text(clause)
            .fontSize(13)
            .fontColor(this.palette.onSurface)
            .lineHeight(20)
            .width('100%')
            .padding(16)
            .backgroundColor(this.palette.card)
            .borderRadius(20)
        }, (clause: string) => clause.substring(0, 10))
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
          Text('核心运行时信息')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
            .width('100%')
          Text(`Core Version: ${this.version}`)
            .fontSize(13)
            .fontColor(this.palette.onSurfaceVariant)
            .width('100%')
          Text(`VPN 独立进程 RPC 在线: ${this.store.getBridge().hasVpnCore() ? '是' : '否'}`)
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
        .borderRadius(FlTheme.radiusListGroup)

        Text('探测当前核心出口 IP')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onPrimary)
          .textAlign(TextAlign.Center)
          .width('100%')
          .height(44)
          .backgroundColor(this.palette.primary)
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.probeSummary = '正在探测出口...';
            this.store.probeExitAsync().then((res) => {
              this.probeSummary = res.ok
                ? `出口 ${res.ip} (${res.countryCode} ${res.org}) · ${res.delay} ms`
                : `探测失败：${res.error}`;
            });
          })

        Text('强制执行 Go 核心 GC')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .textAlign(TextAlign.Center)
          .width('100%')
          .height(44)
          .backgroundColor(this.palette.card)
          .borderRadius(FlTheme.radiusPill)
          .onClick(() => {
            this.store.releaseMemory().then(() => {
              showToast(this.getUIContext(), 'GC 执行完毕', 1500);
            });
          })

        Text('关闭开发者模式')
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
                showToast(this.getUIContext(), '已开启开发者模式', 2000);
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
              .borderRadius(FlTheme.radiusPill)
          }

          Text('基于 ClashMeta 内核的多平台代理客户端，针对 HarmonyOS NEXT / 7 (API 26) 原生重构。')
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
          this.AboutInfoRow('代理核心', this.version)
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.AboutInfoRow('运行平台', 'HarmonyOS SDK API 26 (ArkUI + NAPI)')
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.AboutInfoRow('隧道架构', 'VpnExtensionAbility 双栈 IPv4/IPv6 + SNI Sniffer')
          Divider().color(this.palette.divider).margin({ left: 16, right: 16 })
          this.AboutInfoRow('开源仓库', 'github.com/chen08209/FlClash')
        }
        .width('100%')
        .backgroundColor(this.palette.card)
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
      copyTextToClipboard(this.getUIContext(), val, `已复制：${val}`);
    })
  }

  @Builder
  private ProfileEditorPage(): void {
    Column({ space: 12 }) {
      TextInput({ text: this.editorName, placeholder: '配置名称' })
        .width('100%')
        .height(44)
        .fontSize(15)
        .fontColor(this.palette.onSurface)
        .backgroundColor(this.palette.card)
        .borderRadius(16)
        .onChange((v: string) => {
          this.editorName = v;
        })

      TextArea({ text: this.editorYaml, placeholder: 'YAML 配置内容' })
        .width('100%')
        .layoutWeight(1)
        .fontSize(12)
        .fontColor(this.palette.onSurface)
        .backgroundColor(this.palette.card)
        .borderRadius(18)
        .onChange((v: string) => {
          this.editorYaml = v;
        })

      Text('保存并校验配置')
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
            showToast(this.getUIContext(), 'YAML 配置已保存', 1600);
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
    .title(this.pageTitle())
    .backgroundColor(this.palette.page)
  }
}
