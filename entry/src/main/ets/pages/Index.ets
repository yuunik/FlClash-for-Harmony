import { common } from '@kit.AbilityKit';
import { uiMaterial } from '@kit.ArkUI';
import { applyPageSystemBar } from '../common/SystemBar';
import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import { FlTheme, ThemePalette } from '../common/FlTheme';
import { syncLanguage, t } from '../common/I18n';
import { VpnState } from '../common/Constants';
import { VpnController } from '../core/VpnController';
import { AppStateStore } from '../store/AppStateStore';
import {
  AppSettings,
  ConfigCounts,
  ConnectionItem,
  createDefaultSettings,
  ExitIpInfo,
  LogEntry,
  MemoryStats,
  ProfileInfo,
  ProviderItem,
  ProxyGroup,
  RuleItem,
  ServiceCheckState,
  Traffic,
} from '../model/Models';
import { DashboardView } from '../views/DashboardView';
import { ProfilesView } from '../views/ProfilesView';
import { ProxiesView } from '../views/ProxiesView';
import { SplashOverlay } from '../views/SplashOverlay';
import { ToolsSubPageHost } from '../views/ToolsSubPages';
import { ToolsView } from '../views/ToolsView';
import { TopActionIcon } from '../views/UiHelpers';

const TAB_DASHBOARD: number = 0;
const TAB_PROXIES: number = 1;
const TAB_PROFILES: number = 2;
const TAB_TOOLS: number = 3;
const MIN_SPLASH_MS: number = 900;

interface TabItem {
  key: string;
  index: number;
  labelKey: string;
  glyph: GlyphName;
}

const TAB_ITEMS: TabItem[] = [
  { key: 'dashboard', index: TAB_DASHBOARD, labelKey: 'tab.dashboard', glyph: GlyphName.Dashboard },
  { key: 'proxies', index: TAB_PROXIES, labelKey: 'tab.proxies', glyph: GlyphName.Proxies },
  { key: 'profiles', index: TAB_PROFILES, labelKey: 'tab.profiles', glyph: GlyphName.Profiles },
  { key: 'tools', index: TAB_TOOLS, labelKey: 'tab.tools', glyph: GlyphName.Tools },
];

@Entry
@Component
struct Index {
  private store: AppStateStore = AppStateStore.getInstance();
  private stateListener: () => void = () => { this.syncState(); };
  private pageStack: NavPathStack = new NavPathStack();
  private tabsController: TabsController = new TabsController();
  private startWatchdog: number = -1;
  private splashTimer: number = -1;
  private paletteKey: string = '';
  private startTarget: number = 0;
  private disposed: boolean = false;

  @State private vpnState: VpnState = VpnState.STOPPED;
  @State private vpnStartedAt: number = 0;
  @State private startProgress: number = 0;
  @State private traffic: Traffic = { up: 0, down: 0, totalUp: 0, totalDown: 0 };
  @State private historyUp: number[] = [];
  @State private historyDown: number[] = [];
  @State private memory: MemoryStats = { rss: 0, heapInuse: 0, heapIdle: 0, stackInuse: 0, runtimeOther: 0 };
  @State private counts: ConfigCounts = { groups: 0, proxies: 0, rules: 0, providers: 0 };
  @State private groups: ProxyGroup[] = [];
  @State private profiles: ProfileInfo[] = [];
  @State private connections: ConnectionItem[] = [];
  @State private logs: LogEntry[] = [];
  @State private providers: ProviderItem[] = [];
  @State private rules: RuleItem[] = [];
  @State private localIp: string = '';
  @State private exitInfo: ExitIpInfo = {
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
  @State private services: Record<string, ServiceCheckState> = {};
  @State private testingNodes: Record<string, boolean> = {};
  @State private settings: AppSettings = createDefaultSettings();
  @State private palette: ThemePalette = FlTheme.palette(false);
  @State private version: string = '';
  @State private lastError: string = '';
  @State private statusMessage: string = '';
  @State private importing: boolean = false;

  @State private selectedTab: number = TAB_DASHBOARD;
  @State private dashboardEditing: boolean = false;
  @State private proxiesSearchOpen: boolean = false;
  @State private locateTick: number = 0;
  @State private boltTick: number = 0;
  @State private showDisplaySheet: boolean = false;
  @State private showAddSheet: boolean = false;
  @State private showProfileSortSheet: boolean = false;
  @State private appReady: boolean = false;
  @State private showSplash: boolean = true;
  @State private splashExiting: boolean = false;

  aboutToAppear(): void {
    this.disposed = false;
    this.applySystemLanguage();
    this.store.addListener(this.stateListener);
    this.syncState();
    if (this.store.isInitialized()) {
      this.appReady = true;
      this.showSplash = false;
      this.store.refresh();
      this.store.startPolling();
      return;
    }
    const startedAt = Date.now();
    this.store.ensureInitialized().then(() => {
      if (this.disposed) {
        return;
      }
      this.syncState();
      this.store.startPolling();
      const remaining = Math.max(0, MIN_SPLASH_MS - (Date.now() - startedAt));
      this.splashTimer = setTimeout((): void => {
        this.splashTimer = -1;
        if (this.disposed) {
          return;
        }
        this.appReady = true;
        this.splashExiting = true;
      }, remaining);
    });
  }

  /** 以 Ability 的 Configuration 为准刷新界面语言，非中英日韩回退英文。 */
  private applySystemLanguage(): void {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
      if (context !== undefined) {
        syncLanguage(context.config.language);
        return;
      }
    } catch (_err) {
    }
    syncLanguage();
  }

  aboutToDisappear(): void {
    this.disposed = true;
    this.store.removeListener(this.stateListener);
    this.store.stopPolling();
    if (this.startWatchdog >= 0) {
      clearTimeout(this.startWatchdog);
      this.startWatchdog = -1;
    }
    if (this.splashTimer >= 0) {
      clearTimeout(this.splashTimer);
      this.splashTimer = -1;
    }
  }

  private syncState(): void {
    const s = this.store.state;
    this.vpnState = s.vpnState;
    if (this.vpnState !== VpnState.STARTING && this.startWatchdog >= 0) {
      clearTimeout(this.startWatchdog);
      this.startWatchdog = -1;
    }
    this.vpnStartedAt = s.vpnStartedAt;
    this.traffic = s.traffic;
    this.historyUp = s.trafficHistoryUp;
    this.historyDown = s.trafficHistoryDown;
    this.memory = s.memory;
    this.counts = s.counts;
    this.groups = s.groups;
    this.profiles = s.profiles;
    this.connections = s.connections;
    this.logs = s.logs;
    this.providers = s.providers;
    this.rules = s.rules;
    this.localIp = s.localIp;
    this.exitInfo = s.exitInfo;
    this.services = s.services;
    this.testingNodes = s.testingNodes;
    this.settings = s.settings;
    const isDark = this.store.isEffectiveDark();
    const settings = s.settings;
    const key = `${isDark}_${settings.pureBlack}_${settings.primaryColor}`;
    if (key !== this.paletteKey) {
      this.paletteKey = key;
      this.palette = FlTheme.palette(isDark, settings.pureBlack, settings.primaryColor);
      if (!this.showSplash) {
        this.syncStatusBarWithPage();
      }
    }
    this.version = s.version;
    this.lastError = s.lastError;
    this.statusMessage = s.statusMessage;
    this.importing = s.importing;
    const target = this.vpnState === VpnState.RUNNING ? 1 : 0;
    if (target !== this.startTarget) {
      this.startTarget = target;
      this.getUIContext().animateTo({ duration: 320, curve: Curve.EaseInOut }, () => {
        this.startProgress = target;
      });
    }
  }

  /** 开屏结束后让状态栏回到页面底色，避免顶部残留一块开屏色 */
  private syncStatusBarWithPage(): void {
    const context = this.store.getContext();
    if (context === undefined) {
      return;
    }
    applyPageSystemBar(context, this.palette.page, this.palette.isDark);
  }

  private async toggleVpn(): Promise<void> {
    const context = this.store.getContext();
    if (context === undefined) {
      this.store.setError(t('err.contextUnavailable'), true);
      return;
    }
    const running = this.vpnState === VpnState.RUNNING;
    if (running) {
      this.store.setVpnState(VpnState.STOPPING);
      const ok = await VpnController.stop(context);
      this.store.setVpnState(ok ? VpnState.STOPPED : VpnState.FAILED);
    } else {
      if (this.startWatchdog >= 0) {
        clearTimeout(this.startWatchdog);
      }
      this.store.setVpnState(VpnState.STARTING);
      this.startWatchdog = setTimeout((): void => {
        this.startWatchdog = -1;
        if (this.vpnState === VpnState.STARTING) {
          this.store.setError(t('err.vpnStartTimeoutRetry'), true);
        }
      }, 20000);
      const active = this.store.getCurrentProfile();
      const outcome = await VpnController.start(context, active !== undefined ? active.path : '');
      if (!outcome.ok) {
        this.store.setError(
          outcome.failure ?? t('err.vpnStartFailed'),
          true,
        );
      }
    }
  }

  private switchTab(index: number): void {
    if (index < 0 || index >= TAB_ITEMS.length) {
      return;
    }
    if (this.selectedTab !== index) {
      this.selectedTab = index;
      if (index !== TAB_DASHBOARD) {
        this.dashboardEditing = false;
      }
      this.tabsController.changeIndex(index);
    }
  }

  private switchTabByKey(key: string): void {
    for (let i = 0; i < TAB_ITEMS.length; i++) {
      if (TAB_ITEMS[i].key === key) {
        this.switchTab(TAB_ITEMS[i].index);
        return;
      }
    }
  }

  private openSubPage(route: string): void {
    this.pageStack.pushPathByName(route, null, false);
  }

  private contentBottomInset(): number {
    return this.settings.floatingBar ? 108 : 24;
  }

  private topBarTitle(): string {
    if (this.selectedTab === TAB_DASHBOARD) {
      return this.dashboardEditing ? t('title.dashboardEdit') : t('tab.dashboard');
    }
    if (this.selectedTab === TAB_PROXIES) {
      return t('tab.proxies');
    }
    if (this.selectedTab === TAB_PROFILES) {
      return t('tab.profiles');
    }
    return t('tab.tools');
  }

  private tabBarMaterial(): uiMaterial.ImmersiveMaterial | undefined {
    return FlTheme.tabBarMaterial(this.settings.liquidGlass);
  }

  private floatingTabBarStyle(): FloatingTabBarStyle | undefined {
    if (!this.settings.floatingBar) {
      return undefined;
    }
    const style: FloatingTabBarStyle = {
      maskColor: Color.Transparent,
    };
    const material = this.tabBarMaterial();
    if (material !== undefined) {
      style.systemMaterial = material;
    }
    return style;
  }

  private tabBarBackgroundColor(): ResourceColor {
    if (this.settings.floatingBar && this.tabBarMaterial() !== undefined) {
      return Color.Transparent;
    }
    return this.palette.floating;
  }

  private barMaterial(): uiMaterial.Material {
    return FlTheme.barMaterial(this.settings.liquidGlass);
  }

  /** 沉浸光感是否生效：用户开启液态玻璃且设备支持系统材质。 */
  private glassOn(): boolean {
    return FlTheme.glassEnabled(this.settings.liquidGlass);
  }

  private updateAllProfiles(): void {
    if (this.importing) {
      return;
    }
    this.store.updateAllUrlProfiles().then(() => {
      this.getUIContext().getPromptAction().showToast({ message: t('toast.allProfilesUpdated'), duration: 1600 });
    });
  }

  @Builder
  private StatusAction(): void {
    if (this.vpnState === VpnState.STARTING || this.vpnState === VpnState.STOPPING) {
      Stack({ alignContent: Alignment.Center }) {
        LoadingProgress()
          .width(18)
          .height(18)
          .color(this.palette.primary)
      }
      .width(36)
      .height(36)
      .borderRadius(18)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.blockMaterial(this.settings.liquidGlass))
    } else if (this.vpnState === VpnState.RUNNING) {
      TopActionIcon({
        glyph: GlyphName.Check,
        palette: this.palette,
        glass: FlTheme.glassEnabled(this.settings.liquidGlass),
        btnSize: 36,
        onTap: () => {
          this.store.refreshExitInfo();
        },
      })
    } else if (this.vpnState === VpnState.FAILED) {
      Stack({ alignContent: Alignment.Center }) {
        FlGlyph({
          name: GlyphName.Close,
          glyphSize: 18,
          color: this.palette.error,
        })
      }
      .width(36)
      .height(36)
      .borderRadius(18)
      .backgroundColor(this.palette.errorContainer)
      .onClick(() => {
        this.openSubPage('logs');
      })
    }
  }

  @Builder
  private DashboardActions(): void {
    if (this.dashboardEditing) {
      TopActionIcon({
        glyph: GlyphName.Check,
        palette: this.palette,
        glass: FlTheme.glassEnabled(this.settings.liquidGlass),
        active: true,
        btnSize: 36,
        onTap: () => {
          this.dashboardEditing = false;
        },
      })
    } else {
      Row({ space: 8 }) {
        this.StatusAction()
        TopActionIcon({
          glyph: GlyphName.Edit,
          palette: this.palette,
          glass: FlTheme.glassEnabled(this.settings.liquidGlass),
          btnSize: 36,
          onTap: () => {
            this.dashboardEditing = true;
          },
        })
      }
    }
  }

  @Builder
  private ProxiesActions(): void {
    if (this.groups.length > 0) {
      this.ProxiesActionRow()
    }
  }

  @Builder
  private ProxiesActionRow(): void {
    Row({ space: 8 }) {
      if (this.settings.proxiesViewType === 'tab') {
        TopActionIcon({
          glyph: GlyphName.Bolt,
          palette: this.palette,
          glass: FlTheme.glassEnabled(this.settings.liquidGlass),
          btnSize: 36,
          onTap: () => {
            this.boltTick++;
          },
        })
      }
      TopActionIcon({
        glyph: GlyphName.Search,
        palette: this.palette,
        glass: FlTheme.glassEnabled(this.settings.liquidGlass),
        active: this.proxiesSearchOpen,
        btnSize: 36,
        onTap: () => {
          this.proxiesSearchOpen = !this.proxiesSearchOpen;
        },
      })
      if (this.settings.proxiesViewType === 'tab') {
        TopActionIcon({
          glyph: GlyphName.Locate,
          palette: this.palette,
          glass: FlTheme.glassEnabled(this.settings.liquidGlass),
          btnSize: 36,
          onTap: () => {
            this.locateTick++;
          },
        })
      }
      TopActionIcon({
        glyph: GlyphName.Sliders,
        palette: this.palette,
        glass: FlTheme.glassEnabled(this.settings.liquidGlass),
        btnSize: 36,
        onTap: () => {
          this.showDisplaySheet = true;
        },
      })
    }
  }

  @Builder
  private ProfilesActions(): void {
    if (this.profiles.length > 0) {
      Row({ space: 8 }) {
        TopActionIcon({
          glyph: GlyphName.Sync,
          palette: this.palette,
          glass: FlTheme.glassEnabled(this.settings.liquidGlass),
          btnSize: 36,
          onTap: () => {
            this.updateAllProfiles();
          },
        })
        TopActionIcon({
          glyph: GlyphName.Sort,
          palette: this.palette,
          glass: FlTheme.glassEnabled(this.settings.liquidGlass),
          btnSize: 36,
          onTap: () => {
            this.showProfileSortSheet = true;
          },
        })
        TopActionIcon({
          glyph: GlyphName.AddCircle,
          palette: this.palette,
          glass: FlTheme.glassEnabled(this.settings.liquidGlass),
          btnSize: 36,
          onTap: () => {
            this.showAddSheet = true;
          },
        })
      }
    }
  }

  @Builder
  private TopBar(): void {
    Row({ space: 8 }) {
      Text(this.topBarTitle())
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.palette.onSurface)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)

      if (this.selectedTab === TAB_DASHBOARD) {
        this.DashboardActions()
      } else if (this.selectedTab === TAB_PROXIES) {
        this.ProxiesActions()
      } else if (this.selectedTab === TAB_PROFILES) {
        this.ProfilesActions()
      }
    }
    .width('100%')
    .height(60)
    .padding({ left: 20, right: 16, bottom: 4 })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page)
    .systemMaterial(this.barMaterial())
  }

  @Builder
  private TabBarItem(glyph: GlyphName, label: string, index: number): void {
    Stack({ alignContent: Alignment.Center }) {
      Column({ space: 2 }) {
        FlGlyph({
          name: glyph,
          glyphSize: 19,
          color: this.selectedTab === index ? this.palette.primary : this.palette.dockInactive,
          filled: this.selectedTab === index,
        })
        Text(label)
          .fontSize(10)
          .fontWeight(this.selectedTab === index ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(this.selectedTab === index ? this.palette.primary : this.palette.dockInactive)
          .maxLines(1)
      }
      .width('86%')
      .height(44)
      .justifyContent(FlexAlign.Center)
      .borderRadius(22)
      .backgroundColor(Color.Transparent)
      .animation({ duration: 220, curve: Curve.FastOutSlowIn })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private TabPages(): void {
    Tabs({ barPosition: BarPosition.End, index: this.selectedTab, controller: this.tabsController }) {
      TabContent() {
        DashboardView({
          vpnState: this.vpnState,
          vpnStartedAt: this.vpnStartedAt,
          startProgress: this.startProgress,
          traffic: this.traffic,
          historyUp: this.historyUp,
          historyDown: this.historyDown,
          memory: this.memory,
          counts: this.counts,
          groups: this.groups,
          profiles: this.profiles,
          connections: this.connections,
          localIp: this.localIp,
          exitInfo: this.exitInfo,
          services: this.services,
          settings: this.settings,
          palette: this.palette,
          lastError: this.lastError,
          statusMessage: this.statusMessage,
          editing: this.dashboardEditing,
          bottomInset: this.contentBottomInset(),
          onToggleVpn: () => {
            this.toggleVpn();
          },
          onJumpToTab: (tabKey: string) => {
            this.switchTabByKey(tabKey);
          },
          onOpenSubPage: (route: string) => {
            this.openSubPage(route);
          },
          onCloseEditor: () => {
            this.dashboardEditing = false;
          },
        })
      }
      .tabBar(this.TabBarItem(GlyphName.Dashboard, t('tab.dashboard'), TAB_DASHBOARD))

      TabContent() {
        ProxiesView({
          groups: this.groups,
          testingNodes: this.testingNodes,
          settings: this.settings,
          palette: this.palette,
          searchOpen: this.proxiesSearchOpen,
          locateTick: this.locateTick,
          boltTick: this.boltTick,
          bottomInset: this.contentBottomInset(),
          showDisplaySheet: $showDisplaySheet,
          onJumpToProfiles: () => {
            this.switchTab(TAB_PROFILES);
          },
        })
      }
      .tabBar(this.TabBarItem(GlyphName.Proxies, t('tab.proxies'), TAB_PROXIES))

      TabContent() {
        ProfilesView({
          profiles: this.profiles,
          importing: this.importing,
          settings: this.settings,
          palette: this.palette,
          bottomInset: this.contentBottomInset(),
          showAddSheet: $showAddSheet,
          onEditProfile: (profileId: string) => {
            this.openSubPage(`profileEditor:${profileId}`);
          },
        })
      }
      .tabBar(this.TabBarItem(GlyphName.Profiles, t('tab.profiles'), TAB_PROFILES))

      TabContent() {
        ToolsView({
          settings: this.settings,
          palette: this.palette,
          version: this.version,
          activeConnectionsCount: this.connections.length,
          bottomInset: this.contentBottomInset(),
          onNavigate: (route: string) => {
            this.openSubPage(route);
          },
        })
      }
      .tabBar(this.TabBarItem(GlyphName.Tools, t('tab.tools'), TAB_TOOLS))
    }
    .barOverlap(this.settings.floatingBar)
    .barFloatingStyle(this.floatingTabBarStyle())
    .barBackgroundColor(this.tabBarBackgroundColor())
    .barBackgroundBlurStyle(BlurStyle.NONE)
    .divider(null)
    .fadingEdge(false)
    .scrollable(false)
    .animationDuration(240)
    .width('100%')
    .height('100%')
    .onChange((index: number) => {
      if (this.selectedTab !== index) {
        this.selectedTab = index;
        if (index !== TAB_DASHBOARD) {
          this.dashboardEditing = false;
        }
      }
    })
  }

  @Builder
  private SortSheetBuilder(): void {
    Column({ space: 12 }) {
      Row() {
        Text(t('profiles.sortHint'))
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .layoutWeight(1)
      }
      .width('100%')

      List({ space: 10 }) {
        ForEach(this.profiles, (item: ProfileInfo, index: number) => {
          ListItem() {
            Row({ space: 12 }) {
              FlGlyph({
                name: GlyphName.Profiles,
                glyphSize: 19,
                color: item.current ? this.palette.primary : this.palette.onSurfaceVariant,
              })
              Column({ space: 2 }) {
                Text(item.name)
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.onSurface)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                if (item.current) {
                  Text(t('profiles.currentBadge'))
                    .fontSize(11)
                    .fontColor(this.palette.primary)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Stack({ alignContent: Alignment.Center }) {
                FlGlyph({
                  name: GlyphName.ChevronUp,
                  glyphSize: 16,
                  color: index > 0 ? this.palette.onSurface : this.palette.dockInactive,
                })
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.palette.block)
              .opacity(index > 0 ? 1 : 0.35)
              .onClick(() => {
                if (index > 0) {
                  this.store.moveProfile(item.id, -1);
                }
              })

              Stack({ alignContent: Alignment.Center }) {
                FlGlyph({
                  name: GlyphName.ChevronDown,
                  glyphSize: 16,
                  color: index < this.profiles.length - 1 ? this.palette.onSurface : this.palette.dockInactive,
                })
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.palette.block)
              .opacity(index < this.profiles.length - 1 ? 1 : 0.35)
              .onClick(() => {
                if (index < this.profiles.length - 1) {
                  this.store.moveProfile(item.id, 1);
                }
              })
            }
            .width('100%')
            .padding({ left: 14, right: 12, top: 12, bottom: 12 })
            .backgroundColor(this.palette.card)
            .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
            .borderRadius(20)
          }
        }, (item: ProfileInfo) => item.id)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 24 })
  }

  @Builder
  private PageMap(name: string): void {
    ToolsSubPageHost({
      route: name,
      settings: this.settings,
      palette: this.palette,
      connections: this.connections,
      logs: this.logs,
      providers: this.providers,
      rules: this.rules,
      profiles: this.profiles,
      memory: this.memory,
      version: this.version,
      onPop: () => {
        this.pageStack.pop();
      },
    })
  }

  build() {
    Stack() {
      if (this.appReady) {
        Navigation(this.pageStack) {
          Stack() {
            Column() {
              this.TopBar()
              Column() {
                this.TabPages()
              }
              .width('100%')
              .layoutWeight(1)
            }
            .width('100%')
            .height('100%')
            .backgroundColor(this.palette.page)
            .bindSheet($$this.showProfileSortSheet, this.SortSheetBuilder(), {
              detents: [SheetSize.MEDIUM, SheetSize.LARGE],
              backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
              systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
              dragBar: true,
              showClose: true,
              title: { title: t('profiles.sortTitle') },
            })
          }
          .width('100%')
          .height('100%')
          .backgroundColor(this.palette.page)
        }
        .mode(NavigationMode.Stack)
        .hideTitleBar(true)
        .navDestination(this.PageMap)
        .width('100%')
        .height('100%')
        .backgroundColor(this.palette.page)
      }

      if (this.showSplash) {
        SplashOverlay({
          exiting: this.splashExiting,
          onFinished: () => {
            this.showSplash = false;
            this.syncStatusBarWithPage();
          },
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.appReady ? this.palette.page : '#FFF7F7FA')
  }
}
