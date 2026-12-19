import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import { FlTheme, ThemePalette } from '../common/FlTheme';
import { AppSettings } from '../model/Models';
import { getLanguage, languageName, t } from '../common/I18n';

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
      ? t('tools.themeDark')
      : this.settings.themeMode === 'light'
        ? t('tools.themeLight')
        : t('tools.themeSystem');
    return this.settings.liquidGlass ? t('tools.liquidGlassSuffix', modeLabel) : modeLabel;
  }

  private accessControlSummary(): string {
    if (!this.settings.accessControlEnable) {
      return t('tools.off');
    }
    return this.settings.accessControlMode === 'whitelist' ? t('tools.whitelistMode') : t('tools.blacklistMode');
  }

  private dnsModeSummary(): string {
    return this.settings.dnsMode === 'fake-ip' ? t('adv.fakeIp') : t('adv.redirHost');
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
          this.SectionTitle(t('tools.sectionMore'))
          Column() {
            this.ToolRow(
              GlyphName.Requests,
              t('tools.requests'),
              t('tools.requestsSubtitle'),
              this.activeConnectionsCount > 0 ? `${this.activeConnectionsCount}` : '',
              'requests',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Resources,
              t('tools.resources'),
              t('tools.resourcesSubtitle'),
              '',
              'resources',
            )
            if (this.settings.openLogs) {
              this.GroupDivider()
              this.ToolRow(
                GlyphName.Logs,
                t('tools.logs'),
                t('tools.logsSubtitle'),
                '',
                'logs',
              )
            }
          }
          .width('100%')
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(FlTheme.radiusListGroup)
          .shadow({ radius: 14, color: this.palette.shadowColor, offsetX: 0, offsetY: 4 })
        }
        .width('100%')

        Column() {
          this.SectionTitle(t('tools.sectionSettings'))
          Column() {
            this.ToolRow(
              GlyphName.Language,
              t('tools.language'),
              t('tools.languageSubtitle'),
              languageName(getLanguage()),
              'language',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Paintbrush,
              t('tools.theme'),
              t('tools.themeSubtitle'),
              this.themeSummary(),
              'theme',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.AppsList,
              t('tools.accessControl'),
              t('tools.accessControlSubtitle'),
              this.accessControlSummary(),
              'accessControl',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.CloudSync,
              t('tools.backup'),
              t('tools.backupSubtitle'),
              '',
              'backup',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Wrench,
              t('tools.advanced'),
              t('tools.advancedSubtitle'),
              this.dnsModeSummary(),
              'advancedConfig',
            )
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Settings,
              t('tools.general'),
              t('tools.generalSubtitle'),
              `:${this.settings.mixedPort}`,
              'generalConfig',
            )
          }
          .width('100%')
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(FlTheme.radiusListGroup)
          .shadow({ radius: 14, color: this.palette.shadowColor, offsetX: 0, offsetY: 4 })
        }
        .width('100%')

        Column() {
          this.SectionTitle(t('tools.sectionOther'))
          Column() {
            this.ToolRow(
              GlyphName.Gavel,
              t('tools.disclaimer'),
              t('tools.disclaimerSubtitle'),
              '',
              'disclaimer',
            )
            if (this.settings.developerMode) {
              this.GroupDivider()
              this.ToolRow(
                GlyphName.Cpu,
                t('tools.developer'),
                t('tools.developerSubtitle'),
                t('tools.on'),
                'developer',
              )
            }
            this.GroupDivider()
            this.ToolRow(
              GlyphName.Info,
              t('tools.about'),
              t('tools.aboutSubtitle'),
              this.version.length > 0 ? this.version : '',
              'about',
            )
          }
          .width('100%')
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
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
