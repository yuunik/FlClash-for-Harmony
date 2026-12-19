import { uiMaterial } from '@kit.ArkUI';

export type ThemeModeOption = 'system' | 'light' | 'dark';
export type ProxiesViewType = 'tab' | 'list';
export type ProxiesSortType = 'none' | 'delay' | 'name';
export type ProxyCardSize = 'loose' | 'standard' | 'compact';
export type OutboundMode = 'rule' | 'global' | 'direct';
export type DnsEnhancedMode = 'fake-ip' | 'normal';

export interface ThemePalette {
  isDark: boolean;
  primary: string;
  onPrimary: string;
  primarySoft: string;
  series2: string;
  page: string;
  card: string;
  block: string;
  inset: string;
  floating: string;
  onSurface: string;
  onSurfaceVariant: string;
  dockInactive: string;
  divider: string;
  success: string;
  successContainer: string;
  onSuccessContainer: string;
  warning: string;
  warningContainer: string;
  onWarningContainer: string;
  error: string;
  errorContainer: string;
  onErrorContainer: string;
  shadowColor: string;
}

export const PRESET_PRIMARY_COLORS: string[] = [
  '#FF007AFF',
  '#FF5856D6',
  '#FFAF52DE',
  '#FFFF2D55',
  '#FFFF9500',
  '#FF34C759',
  '#FF00C7BE',
  '#FF32ADE6',
];

function hexToRgb(hex: string): number[] {
  const clean = hex.replace('#', '');
  const offset = clean.length === 8 ? 2 : 0;
  const r = parseInt(clean.substring(offset, offset + 2), 16);
  const g = parseInt(clean.substring(offset + 2, offset + 4), 16);
  const b = parseInt(clean.substring(offset + 4, offset + 6), 16);
  return [isNaN(r) ? 0 : r, isNaN(g) ? 122 : g, isNaN(b) ? 255 : b];
}

function toHexByte(v: number): string {
  const clamped = Math.max(0, Math.min(255, Math.round(v)));
  const str = clamped.toString(16).toUpperCase();
  return str.length < 2 ? `0${str}` : str;
}

function blendColor(fgHex: string, bgHex: string, alpha: number): string {
  const fg = hexToRgb(fgHex);
  const bg = hexToRgb(bgHex);
  const r = fg[0] * alpha + bg[0] * (1 - alpha);
  const g = fg[1] * alpha + bg[1] * (1 - alpha);
  const b = fg[2] * alpha + bg[2] * (1 - alpha);
  return `#FF${toHexByte(r)}${toHexByte(g)}${toHexByte(b)}`;
}

function alphaColor(hex: string, alphaHex: string): string {
  const clean = hex.replace('#', '');
  const body = clean.length === 8 ? clean.substring(2) : clean;
  return `#${alphaHex}${body}`;
}

export class FlTheme {
  static readonly primary: string = '#FF007AFF';
  static readonly onPrimary: string = '#FFFFFFFF';
  static readonly success: string = '#FF34C759';
  static readonly warning: string = '#FFFF9F0A';
  static readonly error: string = '#FFFF3B30';

  static readonly page: string = '#FFF2F3F7';
  static readonly card: string = '#FFFCFCFE';
  static readonly block: string = '#FFEFEFF4';
  static readonly inset: string = '#FFE4E4EA';

  static readonly onSurface: string = '#FF1C1C1E';
  static readonly onSurfaceVariant: string = '#FF767680';
  static readonly dockInactive: string = '#FF6C6C74';
  static readonly divider: string = '#241C1C1E';

  static readonly radiusDashboardCard: number = 34;
  static readonly radiusDashboardBlock: number = 22;
  static readonly radiusDashboardTab: number = 16;
  static readonly radiusDashboardBadge: number = 14;
  static readonly radiusListGroup: number = 26;
  static readonly radiusXl: number = 22;
  static readonly radiusLg: number = 16;
  static readonly radiusMd: number = 12;
  static readonly radiusCard: number = 22;
  static readonly radiusPill: number = 999;

  static palette(isDark: boolean, pureBlack: boolean = false, primarySeed: string = '#FF007AFF'): ThemePalette {
    const seed = primarySeed.length >= 7 ? primarySeed : '#FF007AFF';
    if (!isDark) {
      const card = '#FFFCFCFE';
      return {
        isDark: false,
        primary: seed,
        onPrimary: '#FFFFFFFF',
        primarySoft: alphaColor(seed, '1F'),
        series2: blendColor(seed, card, 0.45),
        page: '#FFF2F3F7',
        card: card,
        block: '#FFEFEFF4',
        inset: '#FFE4E4EA',
        floating: '#FFFCFCFE',
        onSurface: '#FF18181B',
        onSurfaceVariant: '#FF71717A',
        dockInactive: '#FF686873',
        divider: '#2218181B',
        success: '#FF248A3D',
        successContainer: '#FFDDF5E3',
        onSuccessContainer: '#FF135323',
        warning: '#FFB25000',
        warningContainer: '#FFFFECD9',
        onWarningContainer: '#FF6E3000',
        error: '#FFD70015',
        errorContainer: '#FFFFE5E7',
        onErrorContainer: '#FF7D000C',
        shadowColor: '#12000000',
      };
    }
    const page = pureBlack ? '#FF000000' : '#FF0F0F12';
    const card = pureBlack ? '#FF161619' : '#FF1E1E23';
    const block = pureBlack ? '#FF222227' : '#FF2B2B32';
    const inset = pureBlack ? '#FF2E2E35' : '#FF383841';
    return {
      isDark: true,
      primary: blendColor('#FFFFFFFF', seed, 0.14),
      onPrimary: '#FFFFFFFF',
      primarySoft: alphaColor(seed, '33'),
      series2: blendColor(seed, card, 0.48),
      page: page,
      card: card,
      block: block,
      inset: inset,
      floating: block,
      onSurface: '#FFF4F4F7',
      onSurfaceVariant: '#FF9A9AA6',
      dockInactive: '#FF8E8E9A',
      divider: '#26F4F4F7',
      success: '#FF4CD964',
      successContainer: '#FF193D22',
      onSuccessContainer: '#FF9BF0AC',
      warning: '#FFFFB340',
      warningContainer: '#FF422C0E',
      onWarningContainer: '#FFFFD494',
      error: '#FFFF6961',
      errorContainer: '#FF47181A',
      onErrorContainer: '#FFFFB3AF',
      shadowColor: '#55000000',
    };
  }

  private static immersiveSupport: number = -1;

  static immersiveSupported(): boolean {
    if (FlTheme.immersiveSupport < 0) {
      try {
        FlTheme.immersiveSupport = uiMaterial.isImmersiveMaterialSupported() ? 1 : 0;
      } catch (_err) {
        FlTheme.immersiveSupport = 0;
      }
    }
    return FlTheme.immersiveSupport === 1;
  }

  static glassEnabled(enabled: boolean): boolean {
    return enabled && FlTheme.immersiveSupported();
  }

  static controlMaterial(enableGlass: boolean = true, lightColor: string = '#66FFFFFF'): uiMaterial.Material {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return uiMaterial.Material.empty;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.REGULAR,
      colorInvert: false,
      interactive: true,
      applyShadow: true,
      lightEffect: { color: lightColor },
    });
  }

  /** 卡片级材质：常规厚度并带系统投影，用于页面主卡片。 */
  static cardMaterial(enableGlass: boolean): uiMaterial.Material {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return uiMaterial.Material.empty;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.REGULAR,
      colorInvert: false,
      interactive: false,
      applyShadow: true,
    });
  }

  /** 次级块材质：更薄且不带投影，用于卡片内的分组块、输入框与标签。 */
  static blockMaterial(enableGlass: boolean): uiMaterial.Material {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return uiMaterial.Material.empty;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      colorInvert: false,
      interactive: false,
      applyShadow: false,
    });
  }

  /** 可点按胶囊材质：薄材质 + 交互形变 + 光感按压反馈。 */
  static chipMaterial(enableGlass: boolean, lightColor: string = '#66FFFFFF'): uiMaterial.Material {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return uiMaterial.Material.empty;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      colorInvert: false,
      interactive: true,
      applyShadow: false,
      lightEffect: { color: lightColor },
    });
  }

  /** 给颜色叠加透明度，用于环境光场渐变。 */
  static tint(color: string, alphaHex: string): string {
    return alphaColor(color, alphaHex);
  }

  static sheetMaterial(enableGlass: boolean = true): uiMaterial.Material | undefined {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return undefined;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.REGULAR,
      colorInvert: true,
      applyShadow: true,
    });
  }

  static tabBarMaterial(enableGlass: boolean = true): uiMaterial.ImmersiveMaterial | undefined {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return undefined;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      colorInvert: false,
      interactive: true,
      applyShadow: true,
      lightEffect: {},
    });
  }

  static barMaterial(enableGlass: boolean = true): uiMaterial.Material {
    if (!FlTheme.glassEnabled(enableGlass)) {
      return uiMaterial.Material.empty;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.ULTRA_THIN,
      colorInvert: true,
      interactive: false,
    });
  }

  static delayColor(delay: number, palette?: ThemePalette): string {
    const p = palette;
    if (delay <= 0) {
      return p !== undefined ? p.error : FlTheme.error;
    }
    if (delay < 600) {
      return p !== undefined ? p.success : FlTheme.success;
    }
    return p !== undefined ? p.warning : FlTheme.warning;
  }
}
