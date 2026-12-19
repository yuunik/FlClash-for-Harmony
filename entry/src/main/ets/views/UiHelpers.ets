import { pasteboard } from '@kit.BasicServicesKit';
import { UIContext } from '@kit.ArkUI';
import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import { FlTheme, OutboundMode, ThemePalette } from '../common/FlTheme';
import { t } from '../common/I18n';

export type ChipTone = 'idle' | 'ok' | 'warn' | 'err';

export function formatBytes(bytes: number): string {
  if (bytes <= 0 || isNaN(bytes)) {
    return '0 B';
  }
  const units: string[] = ['B', 'KB', 'MB', 'GB', 'TB'];
  let val = bytes;
  let idx = 0;
  while (val >= 1024 && idx < units.length - 1) {
    val = val / 1024;
    idx++;
  }
  const digits = idx === 0 ? 0 : val >= 100 ? 0 : 1;
  return `${val.toFixed(digits)} ${units[idx]}`;
}

export function formatSpeed(bytesPerSec: number): string {
  return `${formatBytes(bytesPerSec)}/s`;
}

export function formatDurationHms(startedAtMs: number, nowMs: number): string {
  if (startedAtMs <= 0 || nowMs <= startedAtMs) {
    return '00:00:00';
  }
  const totalSec = Math.floor((nowMs - startedAtMs) / 1000);
  const h = Math.floor(totalSec / 3600);
  const m = Math.floor((totalSec % 3600) / 60);
  const s = totalSec % 60;
  const pad = (n: number): string => (n < 10 ? `0${n}` : `${n}`);
  return `${pad(h)}:${pad(m)}:${pad(s)}`;
}

export function formatRelativeTime(timestampMs: number): string {
  if (timestampMs <= 0) {
    return t('common.unknownTime');
  }
  const diffSec = Math.max(0, Math.floor((Date.now() - timestampMs) / 1000));
  if (diffSec < 60) {
    return t('time.justNow');
  }
  if (diffSec < 3600) {
    return t('time.minutesAgo', Math.floor(diffSec / 60));
  }
  if (diffSec < 86400) {
    return t('time.hoursAgo', Math.floor(diffSec / 3600));
  }
  return t('time.daysAgo', Math.floor(diffSec / 86400));
}

export function maskIpAddress(ip: string, hide: boolean): string {
  if (ip.length === 0) {
    return '';
  }
  if (!hide) {
    return ip;
  }
  if (ip.includes(':')) {
    const parts = ip.split(':');
    return `${parts[0]}:••••:••••:${parts[parts.length - 1]}`;
  }
  const segs = ip.split('.');
  if (segs.length === 4) {
    return `${segs[0]}.•••.•••.${segs[3]}`;
  }
  return '•••.•••.•••.•••';
}

export function sourceTypeLabel(sourceType: string): string {
  if (sourceType === 'url') {
    return t('source.url');
  }
  if (sourceType === 'file') {
    return t('source.file');
  }
  return t('source.text');
}

export function outboundModeLabel(mode: OutboundMode): string {
  if (mode === 'global') {
    return t('mode.global');
  }
  if (mode === 'direct') {
    return t('mode.direct');
  }
  return t('mode.rule');
}

export function dashboardCardTitle(cardId: string): string {
  switch (cardId) {
    case 'currentOutbound':
      return t('card.currentOutbound');
    case 'networkSpeed':
      return t('card.networkSpeed');
    case 'outboundMode':
      return t('card.outboundMode');
    case 'vpnButton':
      return t('card.vpn');
    case 'serviceStatus':
      return t('card.serviceStatus');
    case 'profiles':
      return t('card.profiles');
    case 'proxyGroups':
      return t('card.proxyGroups');
    case 'connectionStats':
      return t('card.connectionStats');
    case 'intranetIp':
      return t('card.intranetIp');
    case 'memoryInfo':
      return t('card.memoryInfo');
    default:
      return cardId;
  }
}

export function showToast(uiContext: UIContext, message: string, duration: number = 1800): void {
  try {
    uiContext.getPromptAction().showToast({ message, duration });
  } catch (_err) {
  }
}

export function copyTextToClipboard(uiContext: UIContext, text: string, toastMsg?: string): void {
  const successMessage: string = toastMsg !== undefined && toastMsg.length > 0 ? toastMsg : t('toast.copied');
  try {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    const sysBoard = pasteboard.getSystemPasteboard();
    sysBoard.setData(data).then(() => {
      showToast(uiContext, successMessage);
    }).catch(() => {
      showToast(uiContext, t('toast.copyFailed'));
    });
  } catch (_err) {
    showToast(uiContext, t('toast.clipboardUnavailable'));
  }
}

interface ClipboardReader {
  hasData(): Promise<boolean>;
  getData(): Promise<pasteboard.PasteData>;
}

export async function readTextFromClipboard(): Promise<string> {
  try {
    const sysBoard = pasteboard.getSystemPasteboard() as ClipboardReader;
    const has = await sysBoard.hasData();
    if (!has) {
      return '';
    }
    const data = await sysBoard.getData();
    const primary = data.getPrimaryText();
    return typeof primary === 'string' ? primary.trim() : '';
  } catch (_err) {
    return '';
  }
}

@Component
export struct DashboardChip {
  @Prop label: string = '';
  @Prop tone: ChipTone = 'idle';
  @Prop showDot: boolean = false;
  @Prop palette: ThemePalette = FlTheme.palette(false);

  private bgColor(): string {
    if (this.tone === 'ok') {
      return this.palette.successContainer;
    }
    if (this.tone === 'warn') {
      return this.palette.warningContainer;
    }
    if (this.tone === 'err') {
      return this.palette.errorContainer;
    }
    return this.palette.block;
  }

  private fgColor(): string {
    if (this.tone === 'ok') {
      return this.palette.onSuccessContainer;
    }
    if (this.tone === 'warn') {
      return this.palette.onWarningContainer;
    }
    if (this.tone === 'err') {
      return this.palette.onErrorContainer;
    }
    return this.palette.onSurfaceVariant;
  }

  private dotColor(): string {
    if (this.tone === 'ok') {
      return this.palette.success;
    }
    if (this.tone === 'warn') {
      return this.palette.warning;
    }
    if (this.tone === 'err') {
      return this.palette.error;
    }
    return this.palette.onSurfaceVariant;
  }

  build() {
    Row({ space: 5 }) {
      if (this.showDot) {
        Circle()
          .width(6)
          .height(6)
          .fill(this.dotColor())
      }
      Text(this.label)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.fgColor())
        .maxLines(1)
    }
    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
    .backgroundColor(this.bgColor())
    .borderRadius(FlTheme.radiusPill)
  }
}

@Component
export struct SelectionBadge {
  @Prop badgeSize: number = 22;
  @Prop color: string = '#FF007AFF';
  @Prop fgColor: string = '#FFFFFFFF';

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Circle()
        .width(this.badgeSize)
        .height(this.badgeSize)
        .fill(this.color)
      FlGlyph({
        name: GlyphName.Check,
        glyphSize: Math.round(this.badgeSize * 0.62),
        color: this.fgColor,
        strokeWeight: 2.3,
      })
    }
    .width(this.badgeSize)
    .height(this.badgeSize)
  }
}

@Component
export struct TopActionIcon {
  @Prop glyph: GlyphName = GlyphName.More;
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop active: boolean = false;
  @Prop btnSize: number = 36;
  @Prop glass: boolean = false;
  onTap: () => void = () => {};

  build() {
    Stack({ alignContent: Alignment.Center }) {
      FlGlyph({
        name: this.glyph,
        glyphSize: 19,
        color: this.active ? this.palette.onPrimary : this.palette.onSurface,
      })
    }
    .width(this.btnSize)
    .height(this.btnSize)
    .borderRadius(this.btnSize / 2)
    .backgroundColor(this.active ? this.palette.primary : this.glass ? Color.Transparent : this.palette.card)
    .systemMaterial(FlTheme.controlMaterial(this.glass && !this.active))
    .onClick(() => {
      this.onTap();
    })
  }
}

@Component
export struct NullStatusView {
  @Prop glyph: GlyphName = GlyphName.Profiles;
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop actionLabel: string = '';
  @Prop palette: ThemePalette = FlTheme.palette(false);
  onAction: () => void = () => {};

  build() {
    Column({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        FlGlyph({
          name: this.glyph,
          glyphSize: 30,
          color: this.palette.primary,
        })
      }
      .width(68)
      .height(68)
      .borderRadius(22)
      .backgroundColor(this.palette.primarySoft)

      Text(this.title.length > 0 ? this.title : t('null.default'))
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.onSurface)

      if (this.subtitle.length > 0) {
        Text(this.subtitle)
          .fontSize(13)
          .fontColor(this.palette.onSurfaceVariant)
          .textAlign(TextAlign.Center)
          .lineHeight(19)
          .padding({ left: 28, right: 28 })
      }

      if (this.actionLabel.length > 0) {
        Row({ space: 6 }) {
          FlGlyph({
            name: GlyphName.Add,
            glyphSize: 16,
            color: this.palette.onPrimary,
          })
          Text(this.actionLabel)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.onPrimary)
        }
        .height(40)
        .padding({ left: 18, right: 20 })
        .backgroundColor(this.palette.primary)
        .borderRadius(FlTheme.radiusPill)
        .margin({ top: 6 })
        .onClick(() => {
          this.onAction();
        })
      }
    }
    .width('100%')
    .padding({ top: 64, bottom: 64 })
    .alignItems(HorizontalAlign.Center)
  }
}
