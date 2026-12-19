import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import {
  FlTheme,
  ProxiesSortType,
  ProxiesViewType,
  ProxyCardSize,
  ThemePalette,
} from '../common/FlTheme';
import { AppSettings, ProxyGroup, ProxyNode, UNTESTED_PROXY_DELAY } from '../model/Models';
import { t } from '../common/I18n';
import { AppStateStore } from '../store/AppStateStore';
import { NullStatusView, SelectionBadge, showToast } from './UiHelpers';

@Component
export struct ProxiesView {
  private store: AppStateStore = AppStateStore.getInstance();
  private gridScroller: Scroller = new Scroller();
  private groupTabScroller: Scroller = new Scroller();

  @Prop groups: ProxyGroup[] = [];
  @Prop testingNodes: Record<string, boolean> = {};
  @Prop settings: AppSettings;
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop searchOpen: boolean = false;
  @Prop @Watch('onLocateTriggered') locateTick: number = 0;
  @Prop @Watch('onBoltTriggered') boltTick: number = 0;
  @Prop bottomInset: number = 104;
  @Link showDisplaySheet: boolean;

  onJumpToProfiles: () => void = () => {};

  @State private selectedGroupIndex: number = 0;
  @State private expandedGroupName: string = '';
  @State private searchQuery: string = '';
  @State private groupTestingName: string = '';
  @State private pullRefreshing: boolean = false;

  private visibleGroups(): ProxyGroup[] {
    return this.groups.filter((g: ProxyGroup) => g.hidden !== true);
  }

  private clampedGroupIndex(): number {
    const list = this.visibleGroups();
    if (list.length === 0) {
      return 0;
    }
    if (this.selectedGroupIndex >= list.length) {
      return 0;
    }
    return Math.max(0, this.selectedGroupIndex);
  }

  private currentGroup(): ProxyGroup | undefined {
    const list = this.visibleGroups();
    if (list.length === 0) {
      return undefined;
    }
    return list[this.clampedGroupIndex()];
  }

  private filteredNodes(group: ProxyGroup): ProxyNode[] {
    const q = this.searchQuery.trim().toLowerCase();
    let list = group.nodes.filter((n: ProxyNode) => {
      if (this.settings.hideTimeoutProxies && n.delay <= 0 && n.delay !== UNTESTED_PROXY_DELAY) {
        return false;
      }
      if (q.length > 0) {
        return n.name.toLowerCase().includes(q) || n.type.toLowerCase().includes(q);
      }
      return true;
    });

    if (this.settings.proxiesSortType === 'delay') {
      list = list.slice().sort((a: ProxyNode, b: ProxyNode): number => {
        const da = a.delay > 0 ? a.delay : 999999;
        const db = b.delay > 0 ? b.delay : 999999;
        return da - db;
      });
    } else if (this.settings.proxiesSortType === 'name') {
      list = list.slice().sort((a: ProxyNode, b: ProxyNode): number => a.name.localeCompare(b.name));
    }
    return list;
  }

  private onLocateTriggered(): void {
    if (this.locateTick <= 0) {
      return;
    }
    const g = this.currentGroup();
    if (g === undefined) {
      return;
    }
    const nodes = this.filteredNodes(g);
    const idx = nodes.findIndex((n: ProxyNode) => n.selected || n.name === g.now);
    if (idx >= 0) {
      this.gridScroller.scrollToIndex(idx, true, ScrollAlign.CENTER);
      showToast(this.getUIContext(), t('toast.locatedTo', nodes[idx].name), 1400);
    }
  }

  private onBoltTriggered(): void {
    if (this.boltTick <= 0) {
      return;
    }
    const g = this.currentGroup();
    if (g !== undefined) {
      this.runGroupTest(g.name);
    }
  }

  private async runGroupTest(groupName: string): Promise<void> {
    if (this.groupTestingName.length > 0) {
      return;
    }
    this.groupTestingName = groupName;
    try {
      await this.store.testGroupDelays(groupName);
    } finally {
      this.groupTestingName = '';
    }
  }

  private pullTargetGroup(): string {
    if (this.settings.proxiesViewType === 'list') {
      return this.expandedGroupName;
    }
    const g = this.currentGroup();
    return g !== undefined ? g.name : '';
  }

  private async onPullRefresh(): Promise<void> {
    const target = this.pullTargetGroup();
    try {
      if (target.length > 0) {
        await this.runGroupTest(target);
      } else {
        showToast(this.getUIContext(), t('proxy.pullHint'), 1400);
      }
    } finally {
      this.pullRefreshing = false;
    }
  }

  private delaySummary(group: ProxyGroup): string {
    let ok = 0;
    let timeout = 0;
    let fastest = 0;
    for (const n of group.nodes) {
      if (n.delay > 0) {
        ok++;
        fastest = fastest === 0 ? n.delay : Math.min(fastest, n.delay);
      } else if (n.delay <= 0 && n.delay !== UNTESTED_PROXY_DELAY) {
        timeout++;
      }
    }
    if (ok === 0 && timeout === 0) {
      return t('proxy.untestedSummary', group.nodes.length);
    }
    const parts: string[] = [t('proxy.availableRatio', ok, group.nodes.length)];
    if (fastest > 0) {
      parts.push(t('proxy.fastest', fastest));
    }
    if (timeout > 0) {
      parts.push(t('proxy.timeoutCount', timeout));
    }
    return parts.join(' · ');
  }

  private cardHeight(): number {
    if (this.settings.proxyCardSize === 'loose') {
      return 96;
    }
    if (this.settings.proxyCardSize === 'compact') {
      return 68;
    }
    return 82;
  }

  private isNodeSelected(group: ProxyGroup, node: ProxyNode): boolean {
    return node.selected || group.now === node.name;
  }

  @Builder
  private SearchHeader(): void {
    Row({ space: 8 }) {
      FlGlyph({ name: GlyphName.Search, glyphSize: 17, color: this.palette.onSurfaceVariant })
      TextInput({ placeholder: t('proxy.searchPlaceholder'), text: this.searchQuery })
        .layoutWeight(1)
        .height(38)
        .fontSize(14)
        .fontColor(this.palette.onSurface)
        .placeholderColor(this.palette.onSurfaceVariant)
        .backgroundColor(Color.Transparent)
        .padding({ left: 4, right: 4 })
        .onChange((val: string) => {
          this.searchQuery = val;
        })
      if (this.searchQuery.length > 0) {
        Stack({ alignContent: Alignment.Center }) {
          FlGlyph({ name: GlyphName.Close, glyphSize: 14, color: this.palette.onSurfaceVariant })
        }
        .width(24)
        .height(24)
        .borderRadius(12)
        .backgroundColor(this.palette.block)
        .onClick(() => {
          this.searchQuery = '';
        })
      }
    }
    .width('100%')
    .padding({ left: 14, right: 10 })
    .backgroundColor(this.palette.card)
    .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
    .borderRadius(20)
  }

  @Builder
  private NodeCard(group: ProxyGroup, node: ProxyNode): void {
    Column() {
      Row({ space: 6 }) {
        Text(node.name)
          .fontSize(this.settings.proxyCardSize === 'compact' ? 13 : 14)
          .fontWeight(this.isNodeSelected(group, node) ? FontWeight.Bold : FontWeight.Medium)
          .fontColor(this.isNodeSelected(group, node) ? this.palette.primary : this.palette.onSurface)
          .maxLines(this.settings.proxyCardSize === 'compact' ? 1 : 2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)

        if (this.isNodeSelected(group, node)) {
          SelectionBadge({
            badgeSize: 20,
            color: this.palette.primary,
            fgColor: this.palette.onPrimary,
          })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Blank()

      Row() {
        Text(node.type)
          .fontSize(11)
          .fontColor(this.palette.onSurfaceVariant)
          .maxLines(1)

        Blank()

        Row({ space: 4 }) {
          if (this.testingNodes[node.name] === true) {
            LoadingProgress()
              .width(15)
              .height(15)
              .color(this.palette.primary)
          } else if (node.delay > 0) {
            Text(`${node.delay} ms`)
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(FlTheme.delayColor(node.delay, this.palette))
          } else if (node.delay === UNTESTED_PROXY_DELAY) {
            FlGlyph({
              name: GlyphName.Bolt,
              glyphSize: 14,
              color: this.palette.onSurfaceVariant,
            })
          } else {
            Text(t('proxy.timeout'))
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.error)
          }
        }
        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        .backgroundColor(this.palette.block)
        .borderRadius(FlTheme.radiusPill)
        .onClick(() => {
          this.store.testNodeDelay(node.name);
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height(this.cardHeight())
    .padding({ left: 13, right: 12, top: 11, bottom: 10 })
    .backgroundColor(this.isNodeSelected(group, node) ? this.palette.primarySoft : this.palette.card)
    .borderRadius(18)
    .onClick(() => {
      this.store.changeProxy(group.name, node.name);
    })
  }

  @Builder
  private TabModeContent(): void {
    Column({ space: 10 }) {
      Scroll(this.groupTabScroller) {
        Row({ space: 8 }) {
          ForEach(this.visibleGroups(), (group: ProxyGroup, idx: number) => {
            Row({ space: 6 }) {
              Text(group.name)
                .fontSize(13)
                .fontWeight(this.clampedGroupIndex() === idx ? FontWeight.Bold : FontWeight.Medium)
                .fontColor(this.clampedGroupIndex() === idx ? this.palette.onPrimary : this.palette.onSurface)
                .maxLines(1)
            }
            .height(36)
            .padding({ left: 15, right: 15 })
            .backgroundColor(this.clampedGroupIndex() === idx ? this.palette.primary : this.palette.card)
            .borderRadius(FlTheme.radiusPill)
            .onClick(() => {
              this.selectedGroupIndex = idx;
              this.groupTabScroller.scrollToIndex(idx, true, ScrollAlign.CENTER);
            })
          }, (group: ProxyGroup) => group.name)
        }
        .padding({ left: 16, right: 16 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      if (this.currentGroup() !== undefined) {
        Row({ space: 8 }) {
          Text(this.currentGroup()!.type)
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.primary)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(this.palette.primarySoft)
            .borderRadius(FlTheme.radiusPill)

          Text(t('proxy.current', this.currentGroup()!.now))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)

          Text(this.delaySummary(this.currentGroup()!))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .maxLines(1)
        }
        .width('100%')
        .padding({ left: 18, right: 18 })

        Refresh({ refreshing: $$this.pullRefreshing, promptText: t('proxy.releaseTest') }) {
          Grid(this.gridScroller) {
            ForEach(
              this.filteredNodes(this.currentGroup()!),
              (node: ProxyNode) => {
                GridItem() {
                  this.NodeCard(this.currentGroup()!, node)
                }
              },
              (node: ProxyNode) => `${this.currentGroup()!.name}_${node.name}_${node.selected}_${node.delay}`,
            )
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
          .height('100%')
          .padding({ left: 16, right: 16, bottom: this.bottomInset })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
        }
        .width('100%')
        .layoutWeight(1)
        .onRefreshing(() => {
          this.onPullRefresh();
        })
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  private ListModeContent(): void {
    Refresh({ refreshing: $$this.pullRefreshing, promptText: t('proxy.releaseTestGroup') }) {
      this.GroupList()
    }
    .width('100%')
    .layoutWeight(1)
    .onRefreshing(() => {
      this.onPullRefresh();
    })
  }

  @Builder
  private GroupList(): void {
    List({ space: 12 }) {
      ForEach(this.visibleGroups(), (group: ProxyGroup) => {
        ListItem() {
          Column({ space: 12 }) {
            Row({ space: 12 }) {
              Stack({ alignContent: Alignment.Center }) {
                Text(group.name.substring(0, 1).toUpperCase())
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.palette.primary)
              }
              .width(42)
              .height(42)
              .borderRadius(14)
              .backgroundColor(this.palette.primarySoft)

              Column({ space: 3 }) {
                Row({ space: 6 }) {
                  Text(group.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.palette.onSurface)
                    .maxLines(1)
                  Text(group.type)
                    .fontSize(10)
                    .fontColor(this.palette.onSurfaceVariant)
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor(this.palette.block)
                    .borderRadius(8)
                }
                Text(group.now)
                  .fontSize(12)
                  .fontColor(this.palette.primary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.delaySummary(group))
                  .fontSize(11)
                  .fontColor(this.palette.onSurfaceVariant)
                  .maxLines(1)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Stack({ alignContent: Alignment.Center }) {
                if (this.groupTestingName === group.name) {
                  LoadingProgress().width(16).height(16).color(this.palette.primary)
                } else {
                  FlGlyph({ name: GlyphName.Bolt, glyphSize: 16, color: this.palette.primary })
                }
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.palette.primarySoft)
              .onClick(() => {
                this.runGroupTest(group.name);
              })

              FlGlyph({
                name: this.expandedGroupName === group.name ? GlyphName.ChevronUp : GlyphName.ChevronDown,
                glyphSize: 17,
                color: this.palette.onSurfaceVariant,
              })
            }
            .width('100%')
            .onClick(() => {
              this.expandedGroupName = this.expandedGroupName === group.name ? '' : group.name;
            })

            if (this.expandedGroupName === group.name) {
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                ForEach(
                  this.filteredNodes(group),
                  (node: ProxyNode) => {
                    Column() {
                      this.NodeCard(group, node)
                    }
                    .width('48.5%')
                    .margin({ bottom: 8 })
                  },
                  (node: ProxyNode) => `${group.name}_${node.name}_${node.selected}_${node.delay}`,
                )
              }
              .width('100%')
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(FlTheme.radiusListGroup)
        }
      }, (group: ProxyGroup) => group.name)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, bottom: this.bottomInset })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
  }

  @Builder
  private OptionPill(label: string, selected: boolean, onSelect: () => void): void {
    Text(label)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(selected ? this.palette.onPrimary : this.palette.onSurface)
      .textAlign(TextAlign.Center)
      .layoutWeight(1)
      .height(38)
      .backgroundColor(selected ? this.palette.primary : this.palette.block)
      .borderRadius(14)
      .onClick(() => {
        onSelect();
      })
  }

  @Builder
  private DisplaySettingsSheetBuilder(): void {
    Column({ space: 16 }) {
      Column({ space: 8 }) {
        Text(t('proxy.layout'))
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .width('100%')
        Row({ space: 8 }) {
          this.OptionPill(t('proxy.tabs'), this.settings.proxiesViewType === 'tab', () => {
            const next: ProxiesViewType = 'tab';
            this.store.updateSettings({ proxiesViewType: next });
          })
          this.OptionPill(t('proxy.list'), this.settings.proxiesViewType === 'list', () => {
            const next: ProxiesViewType = 'list';
            this.store.updateSettings({ proxiesViewType: next });
          })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
      .borderRadius(22)

      Column({ space: 8 }) {
        Text(t('proxy.sort'))
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .width('100%')
        Row({ space: 8 }) {
          this.OptionPill(t('proxy.defaultOrder'), this.settings.proxiesSortType === 'none', () => {
            const next: ProxiesSortType = 'none';
            this.store.updateSettings({ proxiesSortType: next });
          })
          this.OptionPill(t('proxy.byDelay'), this.settings.proxiesSortType === 'delay', () => {
            const next: ProxiesSortType = 'delay';
            this.store.updateSettings({ proxiesSortType: next });
          })
          this.OptionPill(t('proxy.byName'), this.settings.proxiesSortType === 'name', () => {
            const next: ProxiesSortType = 'name';
            this.store.updateSettings({ proxiesSortType: next });
          })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
      .borderRadius(22)

      Column({ space: 8 }) {
        Text(t('proxy.cardSize'))
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .width('100%')
        Row({ space: 8 }) {
          this.OptionPill(t('proxy.loose'), this.settings.proxyCardSize === 'loose', () => {
            const next: ProxyCardSize = 'loose';
            this.store.updateSettings({ proxyCardSize: next });
          })
          this.OptionPill(t('proxy.standard'), this.settings.proxyCardSize === 'standard', () => {
            const next: ProxyCardSize = 'standard';
            this.store.updateSettings({ proxyCardSize: next });
          })
          this.OptionPill(t('proxy.compact'), this.settings.proxyCardSize === 'compact', () => {
            const next: ProxyCardSize = 'compact';
            this.store.updateSettings({ proxyCardSize: next });
          })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
      .borderRadius(22)

      Row() {
        Column({ space: 2 }) {
          Text(t('proxy.hideTimeout'))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onSurface)
          Text(t('proxy.hideTimeoutDesc'))
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.settings.hideTimeoutProxies })
          .selectedColor(this.palette.primary)
          .onChange((val: boolean) => {
            if (val !== this.settings.hideTimeoutProxies) {
              this.store.updateSettings({ hideTimeoutProxies: val });
            }
          })
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.palette.card)
      .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
      .borderRadius(22)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 24 })
  }

  build() {
    Column({ space: 10 }) {
      if (this.searchOpen) {
        Column() {
          this.SearchHeader()
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 4 })
      }

      if (this.visibleGroups().length === 0) {
        NullStatusView({
          glyph: GlyphName.Proxies,
          title: t('proxies.emptyTitle'),
          subtitle: t('proxies.emptySubtitle'),
          actionLabel: t('common.goProfiles'),
          palette: this.palette,
          onAction: () => {
            this.onJumpToProfiles();
          },
        })
      } else if (this.settings.proxiesViewType === 'list') {
        this.ListModeContent()
      } else {
        this.TabModeContent()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: 6 })
    .bindSheet($$this.showDisplaySheet, this.DisplaySettingsSheetBuilder(), {
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
      systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
      dragBar: true,
      showClose: true,
      title: { title: t('proxy.displaySheetTitle') },
    })
  }
}
