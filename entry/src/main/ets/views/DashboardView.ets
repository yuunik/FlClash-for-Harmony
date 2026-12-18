import { VpnState } from '../common/Constants';
import {
  FlGlyph,
  GlyphName,
  ServiceLogoGlyph,
  ShapeBadgeCanvas,
  SpeedSparkline,
} from '../common/FlGlyphs';
import { FlTheme, OutboundMode, ThemePalette } from '../common/FlTheme';
import {
  AppSettings,
  ConfigCounts,
  ConnectionItem,
  ALL_DASHBOARD_CARDS,
  DEFAULT_DASHBOARD_CARDS,
  ExitIpInfo,
  MemoryStats,
  ProfileInfo,
  ProxyGroup,
  ServiceCheckState,
  ServiceTargetDef,
  Traffic,
} from '../model/Models';
import { AppStateStore, SERVICE_TARGETS } from '../store/AppStateStore';
import {
  ChipTone,
  copyTextToClipboard,
  dashboardCardTitle,
  DashboardChip,
  formatBytes,
  formatDurationHms,
  formatRelativeTime,
  formatSpeed,
  maskIpAddress,
  SelectionBadge,
  sourceTypeLabel,
  showToast,
} from './UiHelpers';

@Component
export struct DashboardView {
  private store: AppStateStore = AppStateStore.getInstance();

  @Prop vpnState: VpnState = VpnState.STOPPED;
  @Prop vpnStartedAt: number = 0;
  @Prop startProgress: number = 0;
  @Prop traffic: Traffic = { up: 0, down: 0, totalUp: 0, totalDown: 0 };
  @Prop historyUp: number[] = [];
  @Prop historyDown: number[] = [];
  @Prop memory: MemoryStats = { rss: 0, heapInuse: 0, heapIdle: 0, stackInuse: 0, runtimeOther: 0 };
  @Prop counts: ConfigCounts = { groups: 0, proxies: 0, rules: 0, providers: 0 };
  @Prop groups: ProxyGroup[] = [];
  @Prop profiles: ProfileInfo[] = [];
  @Prop connections: ConnectionItem[] = [];
  @Prop localIp: string = '';
  @Prop exitInfo: ExitIpInfo = {
    ok: false, ip: '', countryCode: '', country: '', org: '', asn: '', delay: 0, checking: false, failed: false,
  };
  @Prop services: Record<string, ServiceCheckState> = {};
  @Prop settings: AppSettings;
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop lastError: string = '';
  @Prop statusMessage: string = '';
  @Prop editing: boolean = false;
  @Prop bottomInset: number = 104;

  onToggleVpn: () => void = () => {};
  onJumpToTab: (tabKey: string) => void = () => {};
  onOpenSubPage: (route: string) => void = () => {};
  onCloseEditor: () => void = () => {};

  @State private nowMs: number = Date.now();
  @State private showServicesSheet: boolean = false;
  @State private showMemorySheet: boolean = false;
  @State private showProfilesSheet: boolean = false;
  @State private cloverRotation: number = 0;
  private clockTimer: number = -1;

  aboutToAppear(): void {
    this.clockTimer = setInterval(() => {
      this.nowMs = Date.now();
      if (this.exitInfo.checking) {
        this.cloverRotation = (this.cloverRotation + 45) % 360;
      }
    }, 1000);
  }

  aboutToDisappear(): void {
    if (this.clockTimer !== -1) {
      clearInterval(this.clockTimer);
      this.clockTimer = -1;
    }
  }

  private activeProfile(): ProfileInfo | undefined {
    return this.profiles.find((p: ProfileInfo) => p.current);
  }

  private statusLabel(): string {
    if (this.vpnState === VpnState.RUNNING) {
      return '运行中';
    }
    if (this.vpnState === VpnState.STARTING) {
      return '连接中';
    }
    if (this.vpnState === VpnState.STOPPING) {
      return '断开中';
    }
    if (this.vpnState === VpnState.FAILED) {
      return '异常';
    }
    return '未运行';
  }

  private statusTone(): ChipTone {
    if (this.vpnState === VpnState.RUNNING) {
      return 'ok';
    }
    if (this.vpnState === VpnState.STARTING || this.vpnState === VpnState.STOPPING) {
      return 'warn';
    }
    if (this.vpnState === VpnState.FAILED) {
      return 'err';
    }
    return 'idle';
  }

  private countryBadgeText(): string {
    if (this.exitInfo.countryCode.length > 0) {
      return this.exitInfo.countryCode.toUpperCase();
    }
    return this.vpnState === VpnState.RUNNING ? 'IP' : '--';
  }

  private exitIpHeadline(): string {
    if (this.exitInfo.checking && this.exitInfo.ip.length === 0) {
      return '正在检测出口...';
    }
    if (this.exitInfo.ip.length > 0) {
      return maskIpAddress(this.exitInfo.ip, this.settings.hideIp);
    }
    if (this.vpnState === VpnState.RUNNING) {
      return '点击检测出口';
    }
    return '未连接网络隧道';
  }

  private exitSubInfo(): string {
    if (this.exitInfo.org.length > 0) {
      return this.exitInfo.org;
    }
    if (this.exitInfo.asn.length > 0) {
      return this.exitInfo.asn;
    }
    if (this.groups.length > 0 && this.groups[0].now.length > 0) {
      return this.groups[0].now;
    }
    const cur = this.activeProfile();
    return cur !== undefined ? cur.name : '未选择配置';
  }

  private serviceSummaryLabel(): string {
    const top4 = SERVICE_TARGETS.slice(0, 4);
    let checking = 0;
    let okCount = 0;
    let tested = 0;
    for (const t of top4) {
      const st = this.services[t.id];
      if (st !== undefined) {
        if (st.checking) {
          checking++;
        } else if (st.status !== 'pending') {
          tested++;
          if (st.status === 'ok' || st.status === 'available' || st.status === 'slow') {
            okCount++;
          }
        }
      }
    }
    if (checking > 0) {
      return '检测中';
    }
    if (tested === 0) {
      return '点击检测';
    }
    if (okCount === tested) {
      return '全部可用';
    }
    return `${tested - okCount} 项异常`;
  }

  private serviceSummaryTone(): ChipTone {
    const label = this.serviceSummaryLabel();
    if (label === '全部可用') {
      return 'ok';
    }
    if (label === '检测中') {
      return 'warn';
    }
    if (label === '点击检测') {
      return 'idle';
    }
    return 'warn';
  }

  private serviceDotColor(state?: ServiceCheckState): string {
    if (state === undefined || state.status === 'pending') {
      return this.palette.onSurfaceVariant;
    }
    if (state.checking) {
      return this.palette.warning;
    }
    if (state.status === 'ok' || state.status === 'available') {
      return this.palette.success;
    }
    if (state.status === 'slow' || state.status === 'restricted') {
      return this.palette.warning;
    }
    return this.palette.error;
  }

  private serviceStateText(state?: ServiceCheckState): string {
    if (state === undefined || state.status === 'pending') {
      return '待检测';
    }
    if (state.checking) {
      return '检测中...';
    }
    if (state.status === 'ok' || state.status === 'available') {
      return state.delay > 0 ? `${state.delay} ms` : '可用';
    }
    if (state.status === 'slow') {
      return state.delay > 0 ? `${state.delay} ms` : '较慢';
    }
    if (state.status === 'restricted') {
      return '区域受限';
    }
    return '不可达';
  }

  private totalMemoryBytes(): number {
    if (this.memory.rss > 0) {
      return this.memory.rss;
    }
    return this.memory.heapInuse + this.memory.heapIdle + this.memory.stackInuse + this.memory.runtimeOther;
  }

  private toggleCardEnabled(cardId: string): void {
    if (cardId === 'currentOutbound') {
      return;
    }
    const list = this.settings.dashboardCards.slice();
    const idx = list.indexOf(cardId);
    if (idx >= 0) {
      list.splice(idx, 1);
    } else {
      list.push(cardId);
    }
    this.store.updateSettings({ dashboardCards: list });
  }

  private moveCard(cardId: string, delta: number): void {
    const list = this.settings.dashboardCards.slice();
    const idx = list.indexOf(cardId);
    const target = idx + delta;
    if (idx < 0 || target < 0 || target >= list.length) {
      return;
    }
    const tmp = list[idx];
    list[idx] = list[target];
    list[target] = tmp;
    this.store.updateSettings({ dashboardCards: list });
  }

  @Builder
  private CardHeader(glyph: GlyphName, title: string, showChevron: boolean = false): void {
    Row({ space: 8 }) {
      FlGlyph({
        name: glyph,
        glyphSize: 18,
        color: this.palette.onSurfaceVariant,
      })
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.onSurface)
      Blank()
      if (showChevron) {
        FlGlyph({
          name: GlyphName.ChevronForward,
          glyphSize: 16,
          color: this.palette.onSurfaceVariant,
        })
      }
    }
    .width('100%')
  }

  @Builder
  private CurrentOutboundCard(): void {
    Stack({ alignContent: Alignment.TopEnd }) {
      ShapeBadgeCanvas({
        lobes: 12,
        badgeSize: 172,
        depth: 0.065,
        color: this.palette.primarySoft,
        morphProgress: 1,
        rotationDeg: 15,
      })
        .offset({ x: 48, y: -56 })
        .opacity(0.85)

      Column({ space: 16 }) {
        Row({ space: 8 }) {
          FlGlyph({
            name: GlyphName.Status,
            glyphSize: 18,
            color: this.palette.onSurfaceVariant,
          })
          Text('状态')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
          DashboardChip({
            label: this.statusLabel(),
            tone: this.statusTone(),
            showDot: true,
            palette: this.palette,
          })
          Blank()
        }
        .width('100%')

        Row({ space: 12 }) {
          Column({ space: 12 }) {
            Row({ space: 10 }) {
              Stack({ alignContent: Alignment.Center }) {
                ShapeBadgeCanvas({
                  lobes: 4,
                  badgeSize: 40,
                  depth: 0.13,
                  color: this.vpnState === VpnState.RUNNING ? this.palette.primarySoft : this.palette.block,
                  morphProgress: 1,
                  rotationDeg: this.cloverRotation,
                })
                Text(this.countryBadgeText())
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.vpnState === VpnState.RUNNING ? this.palette.primary : this.palette.onSurfaceVariant)
              }
              .width(40)
              .height(40)

              Column({ space: 2 }) {
                Text(this.exitIpHeadline())
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.palette.onSurface)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                if (this.exitInfo.country.length > 0 || this.exitInfo.delay > 0) {
                  Text(
                    `${this.exitInfo.country.length > 0 ? this.exitInfo.country : this.exitInfo.countryCode}${this.exitInfo.delay > 0 ? ` · ${this.exitInfo.delay} ms` : ''}`,
                  )
                    .fontSize(12)
                    .fontColor(this.palette.onSurfaceVariant)
                    .maxLines(1)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')
            .onClick(() => {
              if (this.vpnState === VpnState.RUNNING) {
                this.store.refreshExitInfo();
              } else {
                showToast(this.getUIContext(), '启动代理后可探测出口 IP', 1800);
              }
            })

            Row({ space: 10 }) {
              Column({ space: 2 }) {
                Text('运行时间')
                  .fontSize(11)
                  .fontColor(this.palette.onSurfaceVariant)
                Text(
                  this.vpnState === VpnState.RUNNING
                    ? formatDurationHms(this.vpnStartedAt, this.nowMs)
                    : '00:00:00',
                )
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.onSurface)
              }
              .alignItems(HorizontalAlign.Start)
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              .backgroundColor(this.palette.block)
              .borderRadius(16)

              Column({ space: 2 }) {
                Text(this.exitInfo.org.length > 0 ? '运营商 / ASN' : '当前节点')
                  .fontSize(11)
                  .fontColor(this.palette.onSurfaceVariant)
                Text(this.exitSubInfo())
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.onSurface)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              .backgroundColor(this.palette.block)
              .borderRadius(16)
            }
            .width('100%')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Stack({ alignContent: Alignment.Center }) {
            ShapeBadgeCanvas({
              lobes: 9,
              badgeSize: 82,
              depth: 0.082,
              color: this.palette.primary,
              morphProgress: this.startProgress,
              rotationDeg: 40 * this.startProgress,
            })
            if (this.vpnState === VpnState.STARTING || this.vpnState === VpnState.STOPPING) {
              LoadingProgress()
                .width(28)
                .height(28)
                .color(this.palette.onPrimary)
            } else {
              FlGlyph({
                name: this.vpnState === VpnState.RUNNING ? GlyphName.Pause : GlyphName.Play,
                glyphSize: 26,
                color: this.palette.onPrimary,
                filled: true,
              })
            }
          }
          .width(84)
          .height(84)
          .onClick(() => {
            this.onToggleVpn();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        if (this.lastError.length > 0) {
          Row({ space: 8 }) {
            FlGlyph({
              name: GlyphName.Info,
              glyphSize: 16,
              color: this.palette.onErrorContainer,
            })
            Text(this.lastError)
              .fontSize(12)
              .fontColor(this.palette.onErrorContainer)
              .layoutWeight(1)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(this.palette.errorContainer)
          .borderRadius(16)
        } else if (this.statusMessage.length > 0 && this.statusMessage !== 'VPN 已连接') {
          Text(this.statusMessage)
            .fontSize(12)
            .fontColor(this.palette.success)
            .width('100%')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    }
    .width('100%')
    .clip(true)
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
  }

  @Builder
  private NetworkSpeedCard(): void {
    Column({ space: 14 }) {
      this.CardHeader(GlyphName.Speed, '网络速度', false)

      Row({ space: 12 }) {
        Column() {
          Column({ space: 4 }) {
            Row({ space: 4 }) {
              FlGlyph({ name: GlyphName.ArrowUp, glyphSize: 13, color: this.palette.series2 })
              Text('上传')
                .fontSize(12)
                .fontColor(this.palette.onSurfaceVariant)
            }
            Text(formatSpeed(this.traffic.up))
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.palette.onSurface)
              .maxLines(1)
            Text(`总计 ${formatBytes(this.traffic.totalUp)}`)
              .fontSize(11)
              .fontColor(this.palette.onSurfaceVariant)
              .maxLines(1)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 14, right: 14, top: 12 })

          SpeedSparkline({
            samples: this.historyUp,
            lineColor: this.palette.series2,
            chartHeight: 48,
          })
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .clip(true)
        .backgroundColor(this.palette.block)
        .borderRadius(FlTheme.radiusDashboardBlock)

        Column() {
          Column({ space: 4 }) {
            Row({ space: 4 }) {
              FlGlyph({ name: GlyphName.ArrowDown, glyphSize: 13, color: this.palette.primary })
              Text('下载')
                .fontSize(12)
                .fontColor(this.palette.onSurfaceVariant)
            }
            Text(formatSpeed(this.traffic.down))
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.palette.onSurface)
              .maxLines(1)
            Text(`总计 ${formatBytes(this.traffic.totalDown)}`)
              .fontSize(11)
              .fontColor(this.palette.onSurfaceVariant)
              .maxLines(1)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 14, right: 14, top: 12 })

          SpeedSparkline({
            samples: this.historyDown,
            lineColor: this.palette.primary,
            chartHeight: 48,
          })
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .clip(true)
        .backgroundColor(this.palette.block)
        .borderRadius(FlTheme.radiusDashboardBlock)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
  }

  @Builder
  private ModeSegment(
    mode: OutboundMode,
    label: string,
    glyph: GlyphName,
    leftRadius: number,
    rightRadius: number,
  ): void {
    Row({ space: 6 }) {
      FlGlyph({
        name: glyph,
        glyphSize: 16,
        color: this.settings.outboundMode === mode ? this.palette.onPrimary : this.palette.onSurface,
      })
      Text(label)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.settings.outboundMode === mode ? this.palette.onPrimary : this.palette.onSurface)
    }
    .layoutWeight(1)
    .height(48)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.settings.outboundMode === mode ? this.palette.primary : this.palette.block)
    .borderRadius({
      topLeft: leftRadius,
      bottomLeft: leftRadius,
      topRight: rightRadius,
      bottomRight: rightRadius,
    })
    .onClick(() => {
      this.store.changeOutboundMode(mode);
    })
  }

  @Builder
  private OutboundModeCard(): void {
    Column({ space: 14 }) {
      this.CardHeader(GlyphName.Split, '出站模式', false)

      Row({ space: 5 }) {
        this.ModeSegment('rule', '规则', GlyphName.Rules, 24, 10)
        this.ModeSegment('global', '全局', GlyphName.Proxies, 10, 10)
        this.ModeSegment('direct', '直连', GlyphName.Target, 10, 24)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
  }

  @Builder
  private ServiceTile(target: ServiceTargetDef): void {
    Row({ space: 10 }) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Stack({ alignContent: Alignment.Center }) {
          ServiceLogoGlyph({
            icon: target.icon,
            glyphSize: 18,
            color: this.palette.onSurface,
          })
        }
        .width(36)
        .height(36)
        .borderRadius(12)
        .backgroundColor(this.palette.card)

        Circle()
          .width(9)
          .height(9)
          .fill(this.serviceDotColor(this.services[target.id]))
          .border({ width: 1.5, color: this.palette.block, radius: 5 })
      }
      .width(36)
      .height(36)

      Column({ space: 2 }) {
        Text(target.label)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
          .maxLines(1)
        Text(this.serviceStateText(this.services[target.id]))
          .fontSize(11)
          .fontColor(this.serviceDotColor(this.services[target.id]))
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .layoutWeight(1)
    .padding({ left: 12, right: 10, top: 11, bottom: 11 })
    .backgroundColor(this.palette.block)
    .borderRadius(FlTheme.radiusDashboardBlock)
    .onClick(() => {
      this.store.checkServiceTarget(target);
    })
  }

  @Builder
  private ServiceStatusCard(): void {
    Column({ space: 14 }) {
      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Radar, glyphSize: 18, color: this.palette.onSurfaceVariant })
        Text('服务状态')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        DashboardChip({
          label: this.serviceSummaryLabel(),
          tone: this.serviceSummaryTone(),
          showDot: true,
          palette: this.palette,
        })
        Blank()
        Stack({ alignContent: Alignment.Center }) {
          FlGlyph({ name: GlyphName.Bolt, glyphSize: 16, color: this.palette.primary })
        }
        .width(30)
        .height(30)
        .borderRadius(15)
        .backgroundColor(this.palette.primarySoft)
        .onClick(() => {
          this.store.checkDashboardServices();
        })
        FlGlyph({ name: GlyphName.ChevronForward, glyphSize: 16, color: this.palette.onSurfaceVariant })
      }
      .width('100%')
      .onClick(() => {
        this.showServicesSheet = true;
      })

      Column({ space: 10 }) {
        Row({ space: 10 }) {
          this.ServiceTile(SERVICE_TARGETS[0])
          this.ServiceTile(SERVICE_TARGETS[1])
        }
        .width('100%')

        Row({ space: 10 }) {
          this.ServiceTile(SERVICE_TARGETS[2])
          this.ServiceTile(SERVICE_TARGETS[3])
        }
        .width('100%')
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
    .bindSheet($$this.showServicesSheet, this.ServicesSheetBuilder(), {
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
      systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
      dragBar: true,
      showClose: true,
      title: { title: '服务连通性检测', subtitle: '经当前代理核心检测 13 项常用服务' },
    })
  }

  @Builder
  private ServicesSheetBuilder(): void {
    Column({ space: 12 }) {
      Row() {
        Text(`共 ${SERVICE_TARGETS.length} 项服务`)
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
        Blank()
        Row({ space: 6 }) {
          FlGlyph({ name: GlyphName.Bolt, glyphSize: 15, color: this.palette.onPrimary, filled: true })
          Text('全部检测')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onPrimary)
        }
        .height(34)
        .padding({ left: 14, right: 16 })
        .backgroundColor(this.palette.primary)
        .borderRadius(FlTheme.radiusPill)
        .onClick(() => {
          this.store.checkAllServices();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 4 })

      List({ space: 8 }) {
        ForEach(SERVICE_TARGETS, (item: ServiceTargetDef) => {
          ListItem() {
            Row({ space: 12 }) {
              Stack({ alignContent: Alignment.Center }) {
                ServiceLogoGlyph({
                  icon: item.icon,
                  glyphSize: 20,
                  color: this.palette.onSurface,
                })
              }
              .width(40)
              .height(40)
              .borderRadius(13)
              .backgroundColor(this.palette.block)

              Column({ space: 2 }) {
                Text(item.label)
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.onSurface)
                Text(item.url)
                  .fontSize(11)
                  .fontColor(this.palette.onSurfaceVariant)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Row({ space: 6 }) {
                Circle()
                  .width(7)
                  .height(7)
                  .fill(this.serviceDotColor(this.services[item.id]))
                Text(this.serviceStateText(this.services[item.id]))
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.serviceDotColor(this.services[item.id]))
              }
            }
            .width('100%')
            .padding({ left: 14, right: 16, top: 11, bottom: 11 })
            .backgroundColor(this.palette.card)
            .borderRadius(20)
            .onClick(() => {
              this.store.checkServiceTarget(item);
            })
          }
        }, (item: ServiceTargetDef) => item.id)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private ProfilesCard(): void {
    Column({ space: 14 }) {
      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Profiles, glyphSize: 18, color: this.palette.onSurfaceVariant })
        Text('配置')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        Blank()
        if (this.activeProfile() !== undefined && this.activeProfile()?.sourceType === 'url') {
          Stack({ alignContent: Alignment.Center }) {
            FlGlyph({ name: GlyphName.Sync, glyphSize: 16, color: this.palette.primary })
          }
          .width(30)
          .height(30)
          .borderRadius(15)
          .backgroundColor(this.palette.primarySoft)
          .onClick(() => {
            const cur = this.activeProfile();
            if (cur !== undefined) {
              this.store.updateProfile(cur.id);
            }
          })
        }
        FlGlyph({ name: GlyphName.ChevronForward, glyphSize: 16, color: this.palette.onSurfaceVariant })
      }
      .width('100%')
      .onClick(() => {
        this.onJumpToTab('profiles');
      })

      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text(this.activeProfile()?.name ?? '暂未启用配置')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(
            this.activeProfile() !== undefined
              ? `${sourceTypeLabel(this.activeProfile()!.sourceType)} · ${formatRelativeTime(this.activeProfile()!.updatedAt)}`
              : '点击前往配置页导入订阅或 YAML',
          )
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .maxLines(1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (this.profiles.length > 1) {
          Stack({ alignContent: Alignment.Center }) {
            FlGlyph({ name: GlyphName.Swap, glyphSize: 17, color: this.palette.onSurface })
          }
          .width(36)
          .height(36)
          .borderRadius(14)
          .backgroundColor(this.palette.card)
          .onClick(() => {
            this.showProfilesSheet = true;
          })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 14, top: 14, bottom: 14 })
      .backgroundColor(this.palette.block)
      .borderRadius(FlTheme.radiusDashboardBlock)
      .onClick(() => {
        if (this.profiles.length > 0) {
          this.showProfilesSheet = true;
        } else {
          this.onJumpToTab('profiles');
        }
      })

      Row({ space: 10 }) {
        Column({ space: 2 }) {
          Text(`${this.counts.groups > 0 ? this.counts.groups : this.groups.length}`)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
          Text('策略组')
            .fontSize(11)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .layoutWeight(1)
        .padding({ top: 10, bottom: 10 })
        .backgroundColor(this.palette.block)
        .borderRadius(16)

        Column({ space: 2 }) {
          Text(`${this.counts.proxies}`)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
          Text('代理节点')
            .fontSize(11)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .layoutWeight(1)
        .padding({ top: 10, bottom: 10 })
        .backgroundColor(this.palette.block)
        .borderRadius(16)

        Column({ space: 2 }) {
          Text(`${this.counts.rules}`)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
          Text('分流规则')
            .fontSize(11)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .layoutWeight(1)
        .padding({ top: 10, bottom: 10 })
        .backgroundColor(this.palette.block)
        .borderRadius(16)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
    .bindSheet($$this.showProfilesSheet, this.ProfileSwitchSheetBuilder(), {
      detents: [SheetSize.MEDIUM],
      backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
      systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
      dragBar: true,
      showClose: true,
      title: { title: '切换配置' },
    })
  }

  @Builder
  private ProfileSwitchSheetBuilder(): void {
    List({ space: 10 }) {
      ForEach(this.profiles, (item: ProfileInfo) => {
        ListItem() {
          Row({ space: 12 }) {
            Column({ space: 3 }) {
              Text(item.name)
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.onSurface)
              Text(`${sourceTypeLabel(item.sourceType)} · ${formatBytes(item.sizeBytes)}`)
                .fontSize(12)
                .fontColor(this.palette.onSurfaceVariant)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            if (item.current) {
              SelectionBadge({ badgeSize: 22, color: this.palette.primary, fgColor: this.palette.onPrimary })
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 14, bottom: 14 })
          .backgroundColor(this.palette.card)
          .borderRadius(20)
          .onClick(() => {
            this.store.selectProfile(item.id);
            this.showProfilesSheet = false;
          })
        }
      }, (item: ProfileInfo) => `${item.id}_${item.current}`)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 24 })
  }

  @Builder
  private ProxyGroupsSummaryCard(): void {
    Column({ space: 14 }) {
      this.CardHeader(GlyphName.NodeGroup, '策略组', true)

      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Row({ space: 6 }) {
            Text(`${this.groups.length}`)
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.palette.onSurface)
            Text('组可用')
              .fontSize(13)
              .fontColor(this.palette.onSurfaceVariant)
              .margin({ top: 6 })
          }
          Text(
            this.groups.length > 0
              ? `${this.groups[0].name} · ${this.groups[0].now}`
              : '导入配置后自动生成策略组',
          )
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          ForEach(this.groups.slice(0, 4), (g: ProxyGroup, idx: number) => {
            Stack({ alignContent: Alignment.Center }) {
              Text(g.name.substring(0, 1).toUpperCase())
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(idx === 0 ? this.palette.primary : this.palette.onSurface)
            }
            .width(36)
            .height(36)
            .borderRadius(18)
            .backgroundColor(idx === 0 ? this.palette.primarySoft : this.palette.block)
            .border({ width: 2, color: this.palette.card, radius: 18 })
            .margin({ left: idx === 0 ? 0 : -10 })
          }, (g: ProxyGroup) => g.name)

          if (this.groups.length > 4) {
            Stack({ alignContent: Alignment.Center }) {
              Text(`+${this.groups.length - 4}`)
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.palette.onPrimary)
            }
            .width(36)
            .height(36)
            .borderRadius(18)
            .backgroundColor(this.palette.primary)
            .border({ width: 2, color: this.palette.card, radius: 18 })
            .margin({ left: -10 })
          }
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
    .onClick(() => {
      if (this.groups.length > 0 || this.profiles.length > 0) {
        this.onJumpToTab('proxies');
      } else {
        this.onJumpToTab('profiles');
      }
    })
  }

  @Builder
  private ConnectionStatsCard(): void {
    Column({ space: 14 }) {
      this.CardHeader(GlyphName.Connections, '连接统计', false)

      Row({ space: 10 }) {
        Column({ space: 4 }) {
          Text(`${this.connections.length}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.primary)
          Text('活跃连接')
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .layoutWeight(1)
        .padding({ top: 14, bottom: 14 })
        .backgroundColor(this.palette.block)
        .borderRadius(FlTheme.radiusDashboardBlock)
        .onClick(() => {
          this.onOpenSubPage('requests');
        })

        Column({ space: 4 }) {
          Text(`${this.counts.rules}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
          Text('分流规则')
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .layoutWeight(1)
        .padding({ top: 14, bottom: 14 })
        .backgroundColor(this.palette.block)
        .borderRadius(FlTheme.radiusDashboardBlock)
        .onClick(() => {
          this.onOpenSubPage('requests');
        })

        Column({ space: 4 }) {
          Text(`${this.counts.providers}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
          Text('外部资源')
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .layoutWeight(1)
        .padding({ top: 14, bottom: 14 })
        .backgroundColor(this.palette.block)
        .borderRadius(FlTheme.radiusDashboardBlock)
        .onClick(() => {
          this.onOpenSubPage('resources');
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
  }

  @Builder
  private IntranetIpCard(): void {
    Column({ space: 14 }) {
      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Devices, glyphSize: 18, color: this.palette.onSurfaceVariant })
        Text('局域网 IP')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        Blank()
        if (this.localIp.length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            FlGlyph({ name: GlyphName.Copy, glyphSize: 16, color: this.palette.onSurfaceVariant })
          }
          .width(30)
          .height(30)
          .borderRadius(15)
          .backgroundColor(this.palette.block)
          .onClick(() => {
            const target = this.settings.allowLan
              ? `${this.localIp}:${this.settings.mixedPort}`
              : this.localIp;
            copyTextToClipboard(this.getUIContext(), target, `已复制 ${target}`);
          })
        }
      }
      .width('100%')

      Text(
        this.localIp.length > 0
          ? (this.settings.allowLan ? `${this.localIp}:${this.settings.mixedPort}` : this.localIp)
          : '未连接局域网',
      )
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.palette.onSurface)
        .width('100%')

      Row({ space: 12 }) {
        Stack({ alignContent: Alignment.Center }) {
          ShapeBadgeCanvas({
            lobes: 6,
            badgeSize: 38,
            depth: 0.08,
            color: this.settings.allowLan ? this.palette.primary : this.palette.inset,
            morphProgress: this.settings.allowLan ? 1 : 0,
          })
          FlGlyph({
            name: GlyphName.Wifi,
            glyphSize: 18,
            color: this.settings.allowLan ? this.palette.onPrimary : this.palette.onSurfaceVariant,
          })
        }
        .width(38)
        .height(38)

        Column({ space: 2 }) {
          Text('局域网代理共享')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
          Text(`混合端口 ${this.settings.mixedPort}`)
            .fontSize(11)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.settings.allowLan })
          .selectedColor(this.palette.primary)
          .onChange((val: boolean) => {
            if (val !== this.settings.allowLan) {
              this.store.updateSettings({ allowLan: val }, { allowLan: val });
            }
          })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.palette.block)
      .borderRadius(FlTheme.radiusDashboardBlock)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
  }

  @Builder
  private MemoryInfoCard(): void {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Memory, glyphSize: 18, color: this.palette.onSurfaceVariant })
        Text('内存信息')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        Blank()
        Stack({ alignContent: Alignment.Center }) {
          FlGlyph({ name: GlyphName.Broom, glyphSize: 15, color: this.palette.primary })
        }
        .width(30)
        .height(30)
        .borderRadius(15)
        .backgroundColor(this.palette.primarySoft)
        .onClick(() => {
          this.store.releaseMemory().then((freed: number) => {
            const tip = freed > 0 ? `已释放 ${formatBytes(freed)}` : '已完成核心内存回收';
            showToast(this.getUIContext(), tip, 1800);
          });
        })
        FlGlyph({ name: GlyphName.ChevronForward, glyphSize: 16, color: this.palette.onSurfaceVariant })
      }
      .width('100%')

      Row({ space: 8 }) {
        Text(formatBytes(this.totalMemoryBytes()))
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.onSurface)
        Text('Go 核心内存占用')
          .fontSize(12)
          .fontColor(this.palette.onSurfaceVariant)
          .margin({ top: 6 })
      }
      .width('100%')

      Row({ space: 3 }) {
        Row()
          .height(8)
          .layoutWeight(Math.max(1, this.memory.heapInuse))
          .backgroundColor(this.palette.primary)
          .borderRadius({ topLeft: 4, bottomLeft: 4 })
        Row()
          .height(8)
          .layoutWeight(Math.max(1, this.memory.heapIdle))
          .backgroundColor(this.palette.series2)
        Row()
          .height(8)
          .layoutWeight(Math.max(1, this.memory.stackInuse + this.memory.runtimeOther))
          .backgroundColor(this.palette.inset)
          .borderRadius({ topRight: 4, bottomRight: 4 })
      }
      .width('100%')

      Row({ space: 14 }) {
        Row({ space: 5 }) {
          Circle().width(7).height(7).fill(this.palette.primary)
          Text(`活跃堆 ${formatBytes(this.memory.heapInuse)}`)
            .fontSize(11)
            .fontColor(this.palette.onSurfaceVariant)
        }
        Row({ space: 5 }) {
          Circle().width(7).height(7).fill(this.palette.series2)
          Text(`空闲堆 ${formatBytes(this.memory.heapIdle)}`)
            .fontSize(11)
            .fontColor(this.palette.onSurfaceVariant)
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
    .onClick(() => {
      this.showMemorySheet = true;
    })
    .bindSheet($$this.showMemorySheet, this.MemorySheetBuilder(), {
      detents: [SheetSize.MEDIUM],
      backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
      systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
      dragBar: true,
      showClose: true,
      title: { title: '核心内存详情' },
    })
  }

  @Builder
  private MemorySheetBuilder(): void {
    Column({ space: 14 }) {
      Column({ space: 10 }) {
        this.MemoryRow('总驻留内存 (RSS)', formatBytes(this.totalMemoryBytes()), this.palette.primary)
        this.MemoryRow('使用中堆内存 (Heap Inuse)', formatBytes(this.memory.heapInuse), this.palette.primary)
        this.MemoryRow('空闲堆内存 (Heap Idle)', formatBytes(this.memory.heapIdle), this.palette.series2)
        this.MemoryRow('协程栈内存 (Stack)', formatBytes(this.memory.stackInuse), this.palette.onSurfaceVariant)
        this.MemoryRow('运行时其他 (Runtime)', formatBytes(this.memory.runtimeOther), this.palette.onSurfaceVariant)
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.palette.card)
      .borderRadius(FlTheme.radiusListGroup)

      Row({ space: 8 }) {
        FlGlyph({ name: GlyphName.Broom, glyphSize: 18, color: this.palette.onPrimary })
        Text('释放空闲内存 (Force GC)')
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
        this.store.releaseMemory().then(() => {
          showToast(this.getUIContext(), '已执行 Go 核心垃圾回收', 1800);
        });
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 24 })
  }

  @Builder
  private MemoryRow(label: string, val: string, dotColor: string): void {
    Row({ space: 10 }) {
      Circle().width(8).height(8).fill(dotColor)
      Text(label)
        .fontSize(14)
        .fontColor(this.palette.onSurface)
        .layoutWeight(1)
      Text(val)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.onSurface)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  private vpnSubtitle(): string {
    if (this.vpnState === VpnState.RUNNING) {
      return '已启用';
    }
    if (this.vpnState === VpnState.STARTING) {
      return '正在启动…';
    }
    if (this.vpnState === VpnState.STOPPING) {
      return '正在停止…';
    }
    if (this.vpnState === VpnState.FAILED) {
      return '启动失败，点击重试';
    }
    return '未启用';
  }

  private vpnBusy(): boolean {
    return this.vpnState === VpnState.STARTING || this.vpnState === VpnState.STOPPING;
  }

  private onVpnSwitch(val: boolean): void {
    const running = this.vpnState === VpnState.RUNNING;
    if (this.vpnBusy() || val === running) {
      return;
    }
    this.onToggleVpn();
  }

  @Builder
  private VpnButtonCard(): void {
    Row({ space: 14 }) {
      Stack({ alignContent: Alignment.Center }) {
        FlGlyph({
          name: GlyphName.Vpn,
          glyphSize: 22,
          color: this.vpnState === VpnState.RUNNING ? this.palette.onPrimary : this.palette.onSurfaceVariant,
        })
      }
      .width(46)
      .height(46)
      .borderRadius(23)
      .backgroundColor(this.vpnState === VpnState.RUNNING ? this.palette.primary : this.palette.block)

      Column({ space: 2 }) {
        Text('VPN')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        Text(this.vpnSubtitle())
          .fontSize(12)
          .fontColor(this.vpnState === VpnState.FAILED ? this.palette.error : this.palette.onSurfaceVariant)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.vpnState === VpnState.RUNNING })
        .selectedColor(this.palette.primary)
        .enabled(!this.vpnBusy())
        .onChange((val: boolean) => {
          this.onVpnSwitch(val);
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(this.palette.card)
    .borderRadius(FlTheme.radiusDashboardCard)
    .shadow({ radius: 18, color: this.palette.shadowColor, offsetX: 0, offsetY: 6 })
    .onClick(() => {
      if (!this.vpnBusy()) {
        this.onToggleVpn();
      }
    })
  }

  @Builder
  private RenderCardById(cardId: string): void {
    if (cardId === 'currentOutbound') {
      this.CurrentOutboundCard()
    } else if (cardId === 'networkSpeed') {
      this.NetworkSpeedCard()
    } else if (cardId === 'outboundMode') {
      this.OutboundModeCard()
    } else if (cardId === 'vpnButton') {
      this.VpnButtonCard()
    } else if (cardId === 'serviceStatus') {
      this.ServiceStatusCard()
    } else if (cardId === 'profiles') {
      this.ProfilesCard()
    } else if (cardId === 'proxyGroups') {
      this.ProxyGroupsSummaryCard()
    } else if (cardId === 'connectionStats') {
      this.ConnectionStatsCard()
    } else if (cardId === 'intranetIp') {
      this.IntranetIpCard()
    } else if (cardId === 'memoryInfo') {
      this.MemoryInfoCard()
    }
  }

  @Builder
  private DashboardEditorView(): void {
    Column({ space: 14 }) {
      Row() {
        Text('自定义仪表盘卡片顺序与显示状态')
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .layoutWeight(1)
        Text('恢复默认')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .onClick(() => {
            this.store.updateSettings({ dashboardCards: DEFAULT_DASHBOARD_CARDS.slice() });
          })
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Column({ space: 8 }) {
        ForEach(this.settings.dashboardCards, (cardId: string, index: number) => {
          Row({ space: 10 }) {
            SelectionBadge({ badgeSize: 20, color: this.palette.primary, fgColor: this.palette.onPrimary })
            Text(dashboardCardTitle(cardId))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.onSurface)
              .layoutWeight(1)

            if (index > 0) {
              Stack({ alignContent: Alignment.Center }) {
                FlGlyph({ name: GlyphName.ArrowUp, glyphSize: 16, color: this.palette.onSurface })
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.palette.block)
              .onClick(() => {
                this.moveCard(cardId, -1);
              })
            }

            if (index < this.settings.dashboardCards.length - 1) {
              Stack({ alignContent: Alignment.Center }) {
                FlGlyph({ name: GlyphName.ArrowDown, glyphSize: 16, color: this.palette.onSurface })
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.palette.block)
              .onClick(() => {
                this.moveCard(cardId, 1);
              })
            }

            if (cardId !== 'currentOutbound') {
              Stack({ alignContent: Alignment.Center }) {
                FlGlyph({ name: GlyphName.Close, glyphSize: 15, color: this.palette.error })
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.palette.errorContainer)
              .onClick(() => {
                this.toggleCardEnabled(cardId);
              })
            }
          }
          .width('100%')
          .padding({ left: 16, right: 14, top: 12, bottom: 12 })
          .backgroundColor(this.palette.card)
          .borderRadius(20)
        }, (cardId: string) => `enabled_${cardId}`)
      }
      .width('100%')

      if (ALL_DASHBOARD_CARDS.some((id: string) => !this.settings.dashboardCards.includes(id))) {
        Text('已隐藏的卡片')
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .width('100%')
          .padding({ left: 4, top: 6 })

        Column({ space: 8 }) {
          ForEach(
            ALL_DASHBOARD_CARDS.filter((id: string) => !this.settings.dashboardCards.includes(id)),
            (cardId: string) => {
              Row({ space: 10 }) {
                FlGlyph({ name: GlyphName.AddCircle, glyphSize: 20, color: this.palette.primary })
                Text(dashboardCardTitle(cardId))
                  .fontSize(15)
                  .fontColor(this.palette.onSurface)
                  .layoutWeight(1)
                Text('添加')
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.primary)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 13, bottom: 13 })
              .backgroundColor(this.palette.card)
              .borderRadius(20)
              .onClick(() => {
                this.toggleCardEnabled(cardId);
              })
            },
            (cardId: string) => `hidden_${cardId}`,
          )
        }
        .width('100%')
      }

      Row({ space: 6 }) {
        FlGlyph({ name: GlyphName.Check, glyphSize: 17, color: this.palette.onPrimary })
        Text('完成编辑')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onPrimary)
      }
      .width('100%')
      .height(46)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.palette.primary)
      .borderRadius(FlTheme.radiusPill)
      .margin({ top: 8 })
      .onClick(() => {
        this.onCloseEditor();
      })
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        if (this.editing) {
          this.DashboardEditorView()
        } else {
          ForEach(this.settings.dashboardCards, (cardId: string) => {
            this.RenderCardById(cardId)
          }, (cardId: string) => cardId)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: this.bottomInset })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
