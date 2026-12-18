import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import { FlTheme, ThemePalette } from '../common/FlTheme';
import { AppSettings } from '../model/Models';

@Component
export struct ToolsView {
  @Prop settings: AppSettings;
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop version: string = '';
  @Prop activeConnectionsCount: number = 0;
  @Prop bottomInset: number = 104;

  onNavigate: (route: string) => void = () => {};

  private themeSummary(): string {
    const modeLabel = this.settings.themeMode === 'dark'
      ? '深色'
      : this.settings.themeMode === 'light'
        ? '浅色'
        : '跟随系统';
    return this.settings.liquidGlass ? `${modeLabel} · 液态玻璃` : modeLabel;
  }

  private accessControlSummary(): string {
    if (!this.settings.accessControlEnable) {
      return '未开启';
    }
    return this.settings.accessControlMode === 'whitelist' ? '白名单模式' : '黑名单模式';
  }

  @Builder
  private SectionTitle(title: string): void {
    Text(title)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.palette.onSurfaceVariant)
      .width('100%')
      .padding({ left: 16, bottom: 6, top: 6 })
  }

  @Builder
  private GroupDivider(): void {
    Divider()
      .color(this.palette.divider)
      .strokeWidth(0.6)
      .margin({ left: 54, right: 16 })
  }

  @Builder
  private ToolRow(
    glyph: GlyphName,
    title: string,
    subtitle: string,
    trailing: string,
    route: string,
  ): void {
    Row({ space: 14 }) {
      FlGlyph({
        name: glyph,
        glyphSize: 22,
        color: this.palette.primary,
      })

      Column({ space: 2 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.onSurface)
        if (subtitle.length > 0) {
          Text(subtitle)
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (trailing.length > 0) {
        Text(trailing)
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .maxLines(1)
      }

      FlGlyph({
        name: GlyphName.ChevronForward,
        glyphSize: 16,
        color: this.palette.onSurfaceVariant,
      })
    }
    .width('100%')
    .constraintSize({ minHeight: subtitle.length > 0 ? 60 : 53 })
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .onClick(() => {
      this.onNavigate(route);
    })
  }

  build() {
    Scroll() {
      Column({ space: 10 }) {
        Column() {
          this.SectionTitle('更多')
          Column() {
            this.ToolRow(
              GlyphName.Requests,
              '请求',
              '实时连接追踪、命中规则与连接管理',
              this.activeConnectionsCount > 0 ? `${this.activeConnectionsCount}` : '',
              'requests',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Resources,
              '资源',
              'GEOIP / GEOSITE 数据库与外部规则集',
              '',
              'resources',
            )
            if (this.settings.openLogs) {
              this.GroupDivider()
              this.ToolRow(
                GlyphName.Logs,
                '日志',
                '核心运行日志实时查看与级别过滤',
                '',
                'logs',
              )
            }
          }
          .width('100%')
          .backgroundColor(this.palette.card)
          .borderRadius(FlTheme.radiusListGroup)
          .shadow({ radius: 14, color: this.palette.shadowColor, offsetX: 0, offsetY: 4 })
        }
        .width('100%')

        Column() {
          this.SectionTitle('设置')
          Column() {
            this.ToolRow(
              GlyphName.Language,
              '语言',
              '界面显示语言偏好',
              '简体中文',
              'language',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Paintbrush,
              '主题',
              '深浅色、纯黑模式、主题色与 HarmonyOS 7 材质',
              this.themeSummary(),
              'theme',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.AppsList,
              '访问控制',
              '基于鸿蒙 VpnConfig 的分应用代理黑白名单',
              this.accessControlSummary(),
              'accessControl',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.CloudSync,
              '备份与还原',
              '导出或恢复本地全量配置与节点选择',
              '',
              'backup',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Wrench,
              '高级配置',
              '网络栈参数、Fake-IP DNS 与自定义附加规则',
              this.settings.dnsMode,
              'advancedConfig',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Settings,
              '常规',
              '混合端口、测速地址、连接策略与日志开关',
              `:${this.settings.mixedPort}`,
              'generalConfig',
            )
          }
          .width('100%')
          .backgroundColor(this.palette.card)
          .borderRadius(FlTheme.radiusListGroup)
          .shadow({ radius: 14, color: this.palette.shadowColor, offsetX: 0, offsetY: 4 })
        }
        .width('100%')

        Column() {
          this.SectionTitle('其他')
          Column() {
            this.ToolRow(
              GlyphName.Gavel,
              '免责声明',
              '软件使用条款与网络安全合规说明',
              '',
              'disclaimer',
            )
            if (this.settings.developerMode) {
              this.GroupDivider()
              this.ToolRow(
                GlyphName.Cpu,
                '开发者模式',
                '核心运行时诊断、GC 回收与出口探测',
                '已开启',
                'developer',
              )
            }
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Info,
              '关于',
              '版本信息、开源协议与 ClashMeta 核心状态',
              this.version.length > 0 ? this.version : '',
              'about',
            )
          }
          .width('100%')
          .backgroundColor(this.palette.card)
          .borderRadius(FlTheme.radiusListGroup)
          .shadow({ radius: 14, color: this.palette.shadowColor, offsetX: 0, offsetY: 4 })
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 6, bottom: this.bottomInset })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
