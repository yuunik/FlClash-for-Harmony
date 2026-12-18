export enum GlyphName {
  Dashboard = 'dashboard',
  Proxies = 'proxies',
  Profiles = 'profiles',
  Requests = 'requests',
  Resources = 'resources',
  Logs = 'logs',
  Tools = 'tools',
  Status = 'status',
  Speed = 'speed',
  Split = 'split',
  Rules = 'rules',
  Target = 'target',
  Radar = 'radar',
  NodeGroup = 'nodeGroup',
  Connections = 'connections',
  Devices = 'devices',
  Memory = 'memory',
  Vpn = 'vpn',
  Bolt = 'bolt',
  Locate = 'locate',
  Search = 'search',
  Sync = 'sync',
  Sort = 'sort',
  Filter = 'filter',
  Add = 'add',
  AddCircle = 'addCircle',
  Check = 'check',
  CheckCircle = 'checkCircle',
  Close = 'close',
  ChevronForward = 'chevronForward',
  ChevronDown = 'chevronDown',
  ChevronUp = 'chevronUp',
  ChevronBack = 'chevronBack',
  ArrowUp = 'arrowUp',
  ArrowDown = 'arrowDown',
  Edit = 'edit',
  Delete = 'delete',
  Copy = 'copy',
  Export = 'export',
  More = 'more',
  Language = 'language',
  Paintbrush = 'paintbrush',
  Palette = 'palette',
  Sun = 'sun',
  AppsList = 'appsList',
  CloudSync = 'cloudSync',
  CloudDownload = 'cloudDownload',
  Wrench = 'wrench',
  Settings = 'settings',
  Gavel = 'gavel',
  Info = 'info',
  Cpu = 'cpu',
  Dns = 'dns',
  Key = 'key',
  Code = 'code',
  Broom = 'broom',
  Wifi = 'wifi',
  Swap = 'swap',
  Play = 'play',
  Pause = 'pause',
  OpenExternal = 'openExternal',
  Sliders = 'sliders',
}

export const SERVICE_SVG_PATHS: Record<string, string> = {
  'google': 'M12.48 10.92v3.28h7.84c-.24 1.84-.853 3.187-1.787 4.133-1.147 1.147-2.933 2.4-6.053 2.4-4.827 0-8.6-3.893-8.6-8.72s3.773-8.72 8.6-8.72c2.6 0 4.507 1.027 5.907 2.347l2.307-2.307C18.747 1.44 16.133 0 12.48 0 5.867 0 .307 5.387.307 12s5.56 12 12.173 12c3.573 0 6.267-1.173 8.373-3.36 2.16-2.16 2.84-5.213 2.84-7.667 0-.76-.053-1.467-.173-2.053H12.48z',
  'github': 'M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 .405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12',
  'youtube': 'M23.498 6.186a3.016 3.016 0 0 0-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 0 0 .502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 0 0 2.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 0 0 2.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814zM9.545 15.568V8.432L15.818 12l-6.273 3.568z',
  'openai': 'M22.2819 9.8211a5.9847 5.9847 0 0 0-.5157-4.9108 6.0462 6.0462 0 0 0-6.5098-2.9A6.0651 6.0651 0 0 0 4.9807 4.1818a5.9847 5.9847 0 0 0-3.9977 2.9 6.0462 6.0462 0 0 0 .7427 7.0966 5.98 5.98 0 0 0 .511 4.9107 6.051 6.051 0 0 0 6.5146 2.9001A5.9847 5.9847 0 0 0 13.2599 24a6.0557 6.0557 0 0 0 5.7718-4.2058 5.9894 5.9894 0 0 0 3.9977-2.9001 6.0557 6.0557 0 0 0-.7475-7.0729zm-9.022 12.6081a4.4755 4.4755 0 0 1-2.8764-1.0408l.1419-.0804 4.7783-2.7582a.7948.7948 0 0 0 .3927-.6813v-6.7369l2.02 1.1686a.071.071 0 0 1 .038.052v5.5826a4.504 4.504 0 0 1-4.4945 4.4944zm-9.6607-4.1254a4.4708 4.4708 0 0 1-.5346-3.0137l.142.0852 4.783 2.7582a.7712.7712 0 0 0 .7806 0l5.8428-3.3685v2.3324a.0804.0804 0 0 1-.0332.0615L9.74 19.9502a4.4992 4.4992 0 0 1-6.1408-1.6464zM2.3408 7.8956a4.485 4.485 0 0 1 2.3655-1.9728V11.6a.7664.7664 0 0 0 .3879.6765l5.8144 3.3543-2.0201 1.1685a.0757.0757 0 0 1-.071 0l-4.8303-2.7865A4.504 4.504 0 0 1 2.3408 7.872zm16.5963 3.8558L13.1038 8.364 15.1192 7.2a.0757.0757 0 0 1 .071 0l4.8303 2.7913a4.4944 4.4944 0 0 1-.6765 8.1042v-5.6772a.79.79 0 0 0-.407-.667zm2.0107-3.0231l-.142-.0852-4.7735-2.7818a.7759.7759 0 0 0-.7854 0L9.409 9.2297V6.8974a.0662.0662 0 0 1 .0284-.0615l4.8303-2.7866a4.4992 4.4992 0 0 1 6.6802 4.66zM8.3065 12.863l-2.02-1.1638a.0804.0804 0 0 1-.038-.0567V6.0742a4.4992 4.4992 0 0 1 7.3757-3.4537l-.142.0805L8.704 5.459a.7948.7948 0 0 0-.3927.6813zm1.0976-2.3654l2.602-1.4998 2.6069 1.4998v2.9994l-2.5974 1.4997-2.6067-1.4997Z',
  'gemini': 'M11.04 19.32Q12 21.51 12 24q0-2.49.93-4.68.96-2.19 2.58-3.81t3.81-2.55Q21.51 12 24 12q-2.49 0-4.68-.93a12.3 12.3 0 0 1-3.81-2.58 12.3 12.3 0 0 1-2.58-3.81Q12 2.49 12 0q0 2.49-.96 4.68-.93 2.19-2.55 3.81a12.3 12.3 0 0 1-3.81 2.58Q2.49 12 0 12q2.49 0 4.68.96 2.19.93 3.81 2.55t2.55 3.81',
  'claude': 'M11.5 2h1v6.8h-1zM16.6 3.1l.9.5-3 6.2-.9-.5zM20.8 6.6l.5.9-6.3 3.4-.5-.9zM22 11.5v1h-7v-1zM20.8 16.6l-.5.9-6.2-3 .5-.9zM17.4 20.8l-.9.5-3.4-6.3.9-.5zM12.5 22h-1v-7h1zM7.4 20.8l-.9-.5 3-6.2.9.5zM3.2 17.4l-.5-.9 6.3-3.4.5.9zM2 12.5v-1h7v1zM3.2 7.4l.5-.9 6.2 3-.5.9zM6.6 3.2l.9-.5 3.4 6.3-.9.5zM12 8.5A3.5 3.5 0 1 1 8.5 12 3.5 3.5 0 0 1 12 8.5z',
  'netflix': 'M5.398 0v.006c3.028 8.556 5.37 15.175 8.348 23.596 2.344.058 4.85.398 4.854.398-2.8-7.924-5.923-16.747-8.487-24zm8.489 0v9.63L18.6 22.951c-.043-7.86-.004-15.913.002-22.95zM5.398 1.05V24c1.873-.225 2.81-.312 4.715-.398v-9.22z',
  'disneyplus': 'M3.6 4.2h10.8a2.4 2.4 0 0 1 2.4 2.4v10.8a2.4 2.4 0 0 1-2.4 2.4H3.6a2.4 2.4 0 0 1-2.4-2.4V6.6a2.4 2.4 0 0 1 2.4-2.4Zm3 4.2v7.2l6-3.6-6-3.6ZM19.2 8.4h1.8v2.7h2.7v1.8h-2.7v2.7h-1.8v-2.7h-2.7v-1.8h2.7V8.4Z',
  'primevideo': 'M3 8.5h18v2.2H3zm2.5 5.2c3.8 2.6 9.2 2.6 13 0l.9 1.4c-4.4 3.1-10.4 3.1-14.8 0zm12.2-1.1 2.8.4-.7 2.7-1.1-.4.4-1.5-1.6-.2z',
  'spotify': 'M12 0C5.4 0 0 5.4 0 12s5.4 12 12 12 12-5.4 12-12S18.66 0 12 0zm5.521 17.34c-.24.359-.66.48-1.021.24-2.82-1.74-6.36-2.101-10.561-1.141-.418.122-.779-.179-.899-.539-.12-.421.18-.78.54-.9 4.56-1.021 8.52-.6 11.64 1.32.42.18.479.659.301 1.02zm1.44-3.3c-.301.42-.841.6-1.262.3-3.239-1.98-8.159-2.58-11.939-1.38-.479.12-1.02-.12-1.14-.6-.12-.48.12-1.021.6-1.141C9.6 9.9 15 10.561 18.72 12.84c.361.181.54.78.241 1.2zm.12-3.36C15.24 8.4 8.82 8.16 5.16 9.301c-.6.179-1.2-.181-1.38-.721-.18-.601.18-1.2.72-1.381 4.26-1.26 11.28-1.02 15.721 1.621.539.3.719 1.02.419 1.56-.299.421-1.02.599-1.559.3z',
  'tiktok': 'M12.525.02c1.31-.02 2.61-.01 3.91-.02.08 1.53.63 3.09 1.75 4.17 1.12 1.11 2.7 1.62 4.24 1.79v4.03c-1.44-.05-2.89-.35-4.2-.97-.57-.26-1.1-.59-1.62-.93-.01 2.92.01 5.84-.02 8.75-.08 1.4-.54 2.79-1.35 3.94-1.31 1.92-3.58 3.17-5.91 3.21-1.43.08-2.86-.31-4.08-1.03-2.02-1.19-3.44-3.37-3.65-5.71-.02-.5-.03-1-.01-1.49.18-1.9 1.12-3.72 2.58-4.96 1.66-1.44 3.98-2.13 6.15-1.72.02 1.48-.04 2.96-.04 4.44-.99-.32-2.15-.23-3.02.37-.63.41-1.11 1.04-1.36 1.75-.21.51-.15 1.07-.14 1.61.24 1.64 1.82 3.02 3.5 2.87 1.12-.01 2.19-.66 2.77-1.61.19-.33.4-.67.41-1.06.1-1.79.06-3.57.07-5.36.01-4.03-.01-8.05.02-12.07z',
  'discord': 'M20.317 4.3698a19.7913 19.7913 0 00-4.8851-1.5152.0741.0741 0 00-.0785.0371c-.211.3753-.4447.8648-.6083 1.2495-1.8447-.2762-3.68-.2762-5.4868 0-.1636-.3933-.4058-.8742-.6177-1.2495a.077.077 0 00-.0785-.037 19.7363 19.7363 0 00-4.8852 1.515.0699.0699 0 00-.0321.0277C.5334 9.0458-.319 13.5799.0992 18.0578a.0824.0824 0 00.0312.0561c2.0528 1.5076 4.0413 2.4228 5.9929 3.0294a.0777.0777 0 00.0842-.0276c.4616-.6304.8731-1.2952 1.226-1.9942a.076.076 0 00-.0416-.1057c-.6528-.2476-1.2743-.5495-1.8722-.8923a.077.077 0 01-.0076-.1277c.1258-.0943.2517-.1923.3718-.2914a.0743.0743 0 01.0776-.0105c3.9278 1.7933 8.18 1.7933 12.0614 0a.0739.0739 0 01.0785.0095c.1202.099.246.1981.3728.2924a.077.077 0 01-.0066.1276 12.2986 12.2986 0 01-1.873.8914.0766.0766 0 00-.0407.1067c.3604.698.7719 1.3628 1.225 1.9932a.076.076 0 00.0842.0286c1.961-.6067 3.9495-1.5219 6.0023-3.0294a.077.077 0 00.0313-.0552c.5004-5.177-.8382-9.6739-3.5485-13.6604a.061.061 0 00-.0312-.0286zM8.02 15.3312c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9555-2.4189 2.157-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.9555 2.4189-2.1569 2.4189zm7.9748 0c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9554-2.4189 2.1569-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.946 2.4189-2.1568 2.4189Z',
  'bilibili': 'M17.813 4.653h.854c1.51.054 2.769.578 3.773 1.574 1.004.995 1.524 2.249 1.56 3.76v7.36c-.036 1.51-.556 2.769-1.56 3.773s-2.262 1.524-3.773 1.56H5.333c-1.51-.036-2.769-.556-3.773-1.56S.036 18.858 0 17.347v-7.36c.036-1.511.556-2.765 1.56-3.76 1.004-.996 2.262-1.52 3.773-1.574h.774l-1.174-1.12a1.234 1.234 0 0 1-.373-.906c0-.356.124-.658.373-.907l.027-.027c.267-.249.573-.373.92-.373.347 0 .653.124.92.373L9.653 4.44c.071.071.134.142.187.213h4.267a.836.836 0 0 1 .16-.213l2.853-2.747c.267-.249.573-.373.92-.373.347 0 .662.151.929.4.267.249.391.551.391.907 0 .355-.124.657-.373.906zM5.333 7.24c-.746.018-1.373.276-1.88.773-.506.498-.769 1.13-.786 1.894v7.52c.017.764.28 1.395.786 1.893.507.498 1.134.756 1.88.773h13.334c.746-.017 1.373-.275 1.88-.773.506-.498.769-1.129.786-1.893v-7.52c-.017-.765-.28-1.396-.786-1.894-.507-.497-1.134-.755-1.88-.773zM8 11.107c.373 0 .684.124.933.373.25.249.383.569.4.96v1.173c-.017.391-.15.711-.4.96-.249.25-.56.374-.933.374s-.684-.125-.933-.374c-.25-.249-.383-.569-.4-.96V12.44c0-.373.129-.689.386-.947.258-.257.574-.386.947-.386zm8 0c.373 0 .684.124.933.373.25.249.383.569.4.96v1.173c-.017.391-.15.711-.4.96-.249.25-.56.374-.933.374s-.684-.125-.933-.374c-.25-.249-.383-.569-.4-.96V12.44c.017-.391.15-.711.4-.96.249-.249.56-.373.933-.373Z',
};

const ROLE_BODY: number = 0;
const ROLE_LINE: number = 1;
const ROLE_DETAIL: number = 2;
const FILLED_LINE_WIDTH: number = 2.2;
const GLYPH_LINE_WIDTH: number = 1.8;


function traceSvgArc(
  ctx: CanvasRenderingContext2D,
  x1: number,
  y1: number,
  rxIn: number,
  ryIn: number,
  rotationDeg: number,
  largeArc: number,
  sweep: number,
  x2: number,
  y2: number,
): void {
  let rx = Math.abs(rxIn);
  let ry = Math.abs(ryIn);
  if (rx === 0 || ry === 0) {
    ctx.lineTo(x2, y2);
    return;
  }
  const phi = rotationDeg * Math.PI / 180;
  const cosPhi = Math.cos(phi);
  const sinPhi = Math.sin(phi);
  const dx = (x1 - x2) / 2;
  const dy = (y1 - y2) / 2;
  const x1p = cosPhi * dx + sinPhi * dy;
  const y1p = -sinPhi * dx + cosPhi * dy;
  const lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
  if (lambda > 1) {
    const factor = Math.sqrt(lambda);
    rx *= factor;
    ry *= factor;
  }
  const rx2 = rx * rx;
  const ry2 = ry * ry;
  const x1p2 = x1p * x1p;
  const y1p2 = y1p * y1p;
  const numerator = rx2 * ry2 - rx2 * y1p2 - ry2 * x1p2;
  const denominator = rx2 * y1p2 + ry2 * x1p2;
  let coef = denominator === 0 ? 0 : Math.sqrt(Math.max(0, numerator / denominator));
  if ((largeArc !== 0) === (sweep !== 0)) {
    coef = -coef;
  }
  const cxp = coef * (rx * y1p / ry);
  const cyp = coef * (-ry * x1p / rx);
  const cx = cosPhi * cxp - sinPhi * cyp + (x1 + x2) / 2;
  const cy = sinPhi * cxp + cosPhi * cyp + (y1 + y2) / 2;
  const ux = (x1p - cxp) / rx;
  const uy = (y1p - cyp) / ry;
  const vx = (-x1p - cxp) / rx;
  const vy = (-y1p - cyp) / ry;
  const theta1 = Math.atan2(uy, ux);
  let dtheta = Math.atan2(ux * vy - uy * vx, ux * vx + uy * vy);
  if (sweep === 0 && dtheta > 0) {
    dtheta -= Math.PI * 2;
  } else if (sweep !== 0 && dtheta < 0) {
    dtheta += Math.PI * 2;
  }
  ctx.ellipse(cx, cy, rx, ry, phi, theta1, theta1 + dtheta, dtheta < 0);
}

function traceSvgPath(ctx: CanvasRenderingContext2D, data: string): void {
  const len = data.length;
  let idx = 0;
  let cmd = '';
  let cx = 0;
  let cy = 0;
  let sx = 0;
  let sy = 0;
  let lastCtrlX = 0;
  let lastCtrlY = 0;
  let prevUpper = '';

  const isCommandChar = (ch: string): boolean => {
    const code = ch.charCodeAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  };
  const isDigitChar = (ch: string): boolean => {
    const code = ch.charCodeAt(0);
    return code >= 48 && code <= 57;
  };
  const skipSeparators = (): void => {
    while (idx < len) {
      const ch = data.charAt(idx);
      if (ch === ' ' || ch === ',' || ch === '\t' || ch === '\n' || ch === '\r' || ch === '\f') {
        idx++;
      } else {
        break;
      }
    }
  };
  const readNumber = (): number => {
    skipSeparators();
    const start = idx;
    if (idx < len) {
      const sign = data.charAt(idx);
      if (sign === '+' || sign === '-') {
        idx++;
      }
    }
    while (idx < len && isDigitChar(data.charAt(idx))) {
      idx++;
    }
    if (idx < len && data.charAt(idx) === '.') {
      idx++;
      while (idx < len && isDigitChar(data.charAt(idx))) {
        idx++;
      }
    }
    if (idx < len) {
      const exp = data.charAt(idx);
      if (exp === 'e' || exp === 'E') {
        const save = idx;
        idx++;
        if (idx < len) {
          const sign = data.charAt(idx);
          if (sign === '+' || sign === '-') {
            idx++;
          }
        }
        if (idx < len && isDigitChar(data.charAt(idx))) {
          while (idx < len && isDigitChar(data.charAt(idx))) {
            idx++;
          }
        } else {
          idx = save;
        }
      }
    }
    if (idx === start) {
      return 0;
    }
    const value = Number(data.substring(start, idx));
    return isNaN(value) ? 0 : value;
  };
  const readFlag = (): number => {
    skipSeparators();
    if (idx < len) {
      const ch = data.charAt(idx);
      if (ch === '0' || ch === '1') {
        idx++;
        return ch === '1' ? 1 : 0;
      }
    }
    return readNumber();
  };

  while (idx < len) {
    skipSeparators();
    if (idx >= len) {
      break;
    }
    const head = data.charAt(idx);
    if (isCommandChar(head)) {
      cmd = head;
      idx++;
      if (cmd === 'Z' || cmd === 'z') {
        ctx.closePath();
        cx = sx;
        cy = sy;
        prevUpper = 'Z';
        cmd = '';
        continue;
      }
    }
    if (cmd === '') {
      idx++;
      continue;
    }
    const before = idx;
    const upper = cmd.toUpperCase();
    const rel = cmd !== upper;
    let x = 0;
    let y = 0;
    let x1 = 0;
    let y1 = 0;
    let x2 = 0;
    let y2 = 0;
    switch (upper) {
      case 'M':
        x = readNumber();
        y = readNumber();
        if (rel) {
          x += cx;
          y += cy;
        }
        ctx.moveTo(x, y);
        cx = x;
        cy = y;
        sx = x;
        sy = y;
        cmd = rel ? 'l' : 'L';
        break;
      case 'L':
        x = readNumber();
        y = readNumber();
        if (rel) {
          x += cx;
          y += cy;
        }
        ctx.lineTo(x, y);
        cx = x;
        cy = y;
        break;
      case 'H':
        x = readNumber();
        if (rel) {
          x += cx;
        }
        ctx.lineTo(x, cy);
        cx = x;
        break;
      case 'V':
        y = readNumber();
        if (rel) {
          y += cy;
        }
        ctx.lineTo(cx, y);
        cy = y;
        break;
      case 'Q':
        x1 = readNumber();
        y1 = readNumber();
        x = readNumber();
        y = readNumber();
        if (rel) {
          x1 += cx;
          y1 += cy;
          x += cx;
          y += cy;
        }
        ctx.quadraticCurveTo(x1, y1, x, y);
        lastCtrlX = x1;
        lastCtrlY = y1;
        cx = x;
        cy = y;
        break;
      case 'T':
        x = readNumber();
        y = readNumber();
        if (rel) {
          x += cx;
          y += cy;
        }
        if (prevUpper === 'Q' || prevUpper === 'T') {
          x1 = 2 * cx - lastCtrlX;
          y1 = 2 * cy - lastCtrlY;
        } else {
          x1 = cx;
          y1 = cy;
        }
        ctx.quadraticCurveTo(x1, y1, x, y);
        lastCtrlX = x1;
        lastCtrlY = y1;
        cx = x;
        cy = y;
        break;
      case 'C':
        x1 = readNumber();
        y1 = readNumber();
        x2 = readNumber();
        y2 = readNumber();
        x = readNumber();
        y = readNumber();
        if (rel) {
          x1 += cx;
          y1 += cy;
          x2 += cx;
          y2 += cy;
          x += cx;
          y += cy;
        }
        ctx.bezierCurveTo(x1, y1, x2, y2, x, y);
        lastCtrlX = x2;
        lastCtrlY = y2;
        cx = x;
        cy = y;
        break;
      case 'S':
        x1 = readNumber();
        y1 = readNumber();
        x = readNumber();
        y = readNumber();
        if (rel) {
          x1 += cx;
          y1 += cy;
          x += cx;
          y += cy;
        }
        if (prevUpper === 'C' || prevUpper === 'S') {
          x2 = 2 * cx - lastCtrlX;
          y2 = 2 * cy - lastCtrlY;
        } else {
          x2 = cx;
          y2 = cy;
        }
        ctx.bezierCurveTo(x2, y2, x1, y1, x, y);
        lastCtrlX = x1;
        lastCtrlY = y1;
        cx = x;
        cy = y;
        break;
      case 'A': {
        const rx = readNumber();
        const ry = readNumber();
        const rotation = readNumber();
        const largeArc = readFlag();
        const sweep = readFlag();
        x = readNumber();
        y = readNumber();
        if (rel) {
          x += cx;
          y += cy;
        }
        traceSvgArc(ctx, cx, cy, rx, ry, rotation, largeArc, sweep, x, y);
        cx = x;
        cy = y;
        break;
      }
      default:
        cmd = '';
        break;
    }
    prevUpper = upper;
    if (idx === before) {
      idx++;
    }
  }
}


class GlyphDraw {
  ctx: CanvasRenderingContext2D;
  color: string;
  filled: boolean;
  strokeWeight: number;
  pass: number = 2;

  constructor(ctx: CanvasRenderingContext2D, color: string, filled: boolean, strokeWeight: number) {
    this.ctx = ctx;
    this.color = color;
    this.filled = filled;
    this.strokeWeight = strokeWeight;
  }

  private mode(role: number, solid: boolean): number {
    const c = this.ctx;
    if (this.pass === 0) {
      if (!this.filled || role !== ROLE_BODY || solid) {
        return 0;
      }
      c.globalCompositeOperation = 'source-over';
      c.fillStyle = this.color;
      return 1;
    }
    if (this.pass === 1) {
      if (role !== ROLE_DETAIL) {
        return 0;
      }
      c.globalCompositeOperation = this.filled ? 'destination-out' : 'source-over';
      c.fillStyle = this.color;
      c.strokeStyle = this.color;
      c.lineWidth = this.strokeWeight;
      return solid ? 1 : 2;
    }
    if (role === ROLE_DETAIL) {
      return 0;
    }
    c.globalCompositeOperation = 'source-over';
    c.fillStyle = this.color;
    c.strokeStyle = this.color;
    if (solid) {
      return 1;
    }
    c.lineWidth = role === ROLE_LINE && this.filled ? FILLED_LINE_WIDTH : this.strokeWeight;
    return 2;
  }

  box(x1: number, y1: number, x2: number, y2: number, r: number, role: number = ROLE_BODY): void {
    const m = this.mode(role, false);
    if (m === 0) {
      return;
    }
    const c = this.ctx;
    const rad = Math.max(0, Math.min(r, Math.min(x2 - x1, y2 - y1) / 2));
    c.beginPath();
    c.moveTo(x1 + rad, y1);
    c.lineTo(x2 - rad, y1);
    c.quadraticCurveTo(x2, y1, x2, y1 + rad);
    c.lineTo(x2, y2 - rad);
    c.quadraticCurveTo(x2, y2, x2 - rad, y2);
    c.lineTo(x1 + rad, y2);
    c.quadraticCurveTo(x1, y2, x1, y2 - rad);
    c.lineTo(x1, y1 + rad);
    c.quadraticCurveTo(x1, y1, x1 + rad, y1);
    c.closePath();
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }

  circle(x: number, y: number, r: number, role: number = ROLE_BODY, solid: boolean = false): void {
    const m = this.mode(role, solid);
    if (m === 0) {
      return;
    }
    const c = this.ctx;
    let radius = r;
    if (solid && role === ROLE_LINE && this.filled && this.pass === 2) {
      radius *= FILLED_LINE_WIDTH / GLYPH_LINE_WIDTH;
    }
    c.beginPath();
    c.arc(x, y, radius, 0, Math.PI * 2, false);
    c.closePath();
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }

  oval(x1: number, y1: number, x2: number, y2: number, role: number = ROLE_BODY): void {
    const m = this.mode(role, false);
    if (m === 0) {
      return;
    }
    const c = this.ctx;
    c.beginPath();
    c.ellipse((x1 + x2) / 2, (y1 + y2) / 2, (x2 - x1) / 2, (y2 - y1) / 2, 0, 0, Math.PI * 2, false);
    c.closePath();
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }

  arc(x: number, y: number, r: number, start: number, sweep: number, role: number = ROLE_BODY): void {
    const m = this.mode(role, false);
    if (m === 0) {
      return;
    }
    const c = this.ctx;
    c.beginPath();
    c.arc(x, y, r, start, start + sweep, false);
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }

  private corner(pts: number[][], index: number, enter: number[], exit: number[]): void {
    const count = pts.length;
    const v = pts[index];
    const prev = pts[(index - 1 + count) % count];
    const next = pts[(index + 1) % count];
    const radius = v.length > 2 ? v[2] : 0;
    if (radius <= 0) {
      enter[0] = v[0];
      enter[1] = v[1];
      exit[0] = v[0];
      exit[1] = v[1];
      return;
    }
    const pdx = prev[0] - v[0];
    const pdy = prev[1] - v[1];
    const ndx = next[0] - v[0];
    const ndy = next[1] - v[1];
    const plen = Math.sqrt(pdx * pdx + pdy * pdy);
    const nlen = Math.sqrt(ndx * ndx + ndy * ndy);
    const pt = plen === 0 ? 0 : Math.min(radius, plen / 2);
    const nt = nlen === 0 ? 0 : Math.min(radius, nlen / 2);
    enter[0] = v[0] + (plen === 0 ? 0 : pdx / plen * pt);
    enter[1] = v[1] + (plen === 0 ? 0 : pdy / plen * pt);
    exit[0] = v[0] + (nlen === 0 ? 0 : ndx / nlen * nt);
    exit[1] = v[1] + (nlen === 0 ? 0 : ndy / nlen * nt);
  }

  poly(pts: number[][], closed: boolean = false, role: number = ROLE_BODY): void {
    const m = this.mode(role, false);
    if (m === 0 || pts.length === 0) {
      return;
    }
    const c = this.ctx;
    const count = pts.length;
    const enter: number[] = [0, 0];
    const exit: number[] = [0, 0];
    c.beginPath();
    if (closed) {
      this.corner(pts, 0, enter, exit);
      c.moveTo(exit[0], exit[1]);
      for (let i = 1; i <= count; i++) {
        const vi = i % count;
        this.corner(pts, vi, enter, exit);
        c.lineTo(enter[0], enter[1]);
        c.quadraticCurveTo(pts[vi][0], pts[vi][1], exit[0], exit[1]);
      }
      c.closePath();
    } else {
      c.moveTo(pts[0][0], pts[0][1]);
      const last = count - 1;
      for (let i = 1; i <= last; i++) {
        if (i === last) {
          c.lineTo(pts[i][0], pts[i][1]);
          break;
        }
        this.corner(pts, i, enter, exit);
        c.lineTo(enter[0], enter[1]);
        c.quadraticCurveTo(pts[i][0], pts[i][1], exit[0], exit[1]);
      }
    }
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }

  path(data: string, role: number = ROLE_BODY): void {
    const m = this.mode(role, false);
    if (m === 0) {
      return;
    }
    const c = this.ctx;
    c.beginPath();
    traceSvgPath(c, data);
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }

  link(x1: number, y1: number, x2: number, y2: number, radius: number): void {
    const m = this.mode(ROLE_LINE, false);
    if (m === 0) {
      return;
    }
    const c = this.ctx;
    const dx = x2 - x1;
    const dy = y2 - y1;
    const len = Math.sqrt(dx * dx + dy * dy);
    if (len === 0) {
      return;
    }
    const inset = radius + this.strokeWeight;
    const ux = dx / len;
    const uy = dy / len;
    c.beginPath();
    c.moveTo(x1 + ux * inset, y1 + uy * inset);
    c.lineTo(x2 - ux * inset, y2 - uy * inset);
    if (m === 1) {
      c.fill();
    } else {
      c.stroke();
    }
  }
}

const CLOUD_PATH: string = 'M7 19.4A4.2 4.2 0 0 1 5.06 11.47A6 6 0 1 1 16.95 9.83A4.8 4.8 0 0 1 16.4 19.4Z';
const WRENCH_PATH: string = 'M3.58 17.59L10.1 11.07A1.2 1.2 0 0 0 10.41 9.89' +
  'A5.4 5.4 0 0 1 16.36 3.05A0.9 0.9 0 0 1 16.87 4.58L14.04 7.41' +
  'A1.8 1.8 0 0 0 16.59 9.96L19.42 7.13A0.9 0.9 0 0 1 20.95 7.64' +
  'A5.4 5.4 0 0 1 14.11 13.59A1.2 1.2 0 0 0 12.93 13.9L6.41 20.42' +
  'A2 2 0 0 1 3.58 17.59Z';
const PALETTE_PATH: string = 'M20.59 13.9A8.8 8.8 0 1 0 13.9 20.59A1.2 1.2 0 0 0 14.83 19.28' +
  'A4 4 0 0 1 19.28 14.83A1.2 1.2 0 0 0 20.59 13.9Z';
const SPEED_PATH: string = 'M6.759 19.057 Q5.259 19.057 4.396 17.83 A8.8 8.8 0 1 1 19.604 17.83 ' +
  'Q18.741 19.057 17.241 19.057 Z';

function drawGlyphShapes(d: GlyphDraw, name: GlyphName): void {
  switch (name) {
    case GlyphName.Dashboard:
      d.box(3.5, 3.5, 10.5, 11.5, 2);
      d.box(13.5, 3.5, 20.5, 9.5, 2);
      d.box(3.5, 14.5, 10.5, 20.5, 2);
      d.box(13.5, 12.5, 20.5, 20.5, 2);
      break;

    case GlyphName.Proxies:
      d.circle(12, 12, 8.8);
      d.oval(8.2, 3.2, 15.8, 20.8, ROLE_DETAIL);
      d.poly([[3.2, 12], [20.8, 12]], false, ROLE_DETAIL);
      break;

    case GlyphName.Profiles:
      d.poly([[5, 3, 2.5], [13.5, 3, 1], [19, 8.5, 1], [19, 21, 2.5], [5, 21, 2.5]], true);
      d.poly([[13.5, 3.2], [13.5, 8.5, 1.5], [18.8, 8.5]], false, ROLE_DETAIL);
      d.poly([[8.5, 12.5], [15.5, 12.5]], false, ROLE_DETAIL);
      d.poly([[8.5, 16], [13, 16]], false, ROLE_DETAIL);
      break;

    case GlyphName.Requests:
      d.box(3.5, 3.5, 20.5, 20.5, 5);
      d.poly([[9, 16.5], [9, 7.8]], false, ROLE_DETAIL);
      d.poly([[6.4, 10.4], [9, 7.8, 0.4], [11.6, 10.4]], false, ROLE_DETAIL);
      d.poly([[15, 7.5], [15, 16.2]], false, ROLE_DETAIL);
      d.poly([[12.4, 13.6], [15, 16.2, 0.4], [17.6, 13.6]], false, ROLE_DETAIL);
      break;

    case GlyphName.Resources:
      d.box(3, 3.5, 21, 8.5, 1.8);
      d.box(4.5, 10.8, 19.5, 20.5, 2.2);
      d.poly([[10, 14.2], [14, 14.2]], false, ROLE_DETAIL);
      break;

    case GlyphName.Logs:
      d.box(3, 4.5, 21, 19.5, 3.5);
      d.poly([[7.3, 9.3], [9.9, 11.9, 0.4], [7.3, 14.5]], false, ROLE_DETAIL);
      d.poly([[12.2, 14.5], [16.2, 14.5]], false, ROLE_DETAIL);
      break;

    case GlyphName.Tools:
      d.box(3, 7, 21, 20, 2.8);
      d.poly([[9, 7], [9, 4.6, 1.4], [15, 4.6, 1.4], [15, 7]], false, ROLE_LINE);
      d.poly([[3.2, 12.6], [9.6, 12.6]], false, ROLE_DETAIL);
      d.poly([[14.4, 12.6], [20.8, 12.6]], false, ROLE_DETAIL);
      d.box(10.4, 11, 13.6, 14.4, 1, ROLE_DETAIL);
      break;

    case GlyphName.Status:
      d.box(3, 4.2, 21, 19.8, 4.5);
      d.poly([[6.4, 12.3], [8.8, 12.3, 0.5], [10.4, 8.2, 0.5], [13.4, 16.4, 0.5], [15, 12.3, 0.5], [17.6, 12.3]],
        false, ROLE_DETAIL);
      break;

    case GlyphName.Speed:
      d.path(SPEED_PATH);
      d.circle(12, 13.4, 1.4, ROLE_DETAIL, true);
      d.poly([[12, 13.4], [15.47, 9.26]], false, ROLE_DETAIL);
      break;

    case GlyphName.Split:
      d.poly([[4.5, 4], [12, 11.5, 2.5], [12, 20.5]], false, ROLE_LINE);
      d.poly([[19.5, 4], [12, 11.5, 2.5], [12, 20.5]], false, ROLE_LINE);
      d.poly([[4.5, 9.5], [4.5, 4, 0.5], [10, 4]], false, ROLE_LINE);
      d.poly([[14, 4], [19.5, 4, 0.5], [19.5, 9.5]], false, ROLE_LINE);
      break;

    case GlyphName.Rules:
      d.box(3, 4, 21, 20, 3);
      d.circle(7, 8, 1.1, ROLE_DETAIL, true);
      d.poly([[10.8, 8], [17.2, 8]], false, ROLE_DETAIL);
      d.circle(7, 12, 1.1, ROLE_DETAIL, true);
      d.poly([[10.8, 12], [17.2, 12]], false, ROLE_DETAIL);
      d.circle(7, 16, 1.1, ROLE_DETAIL, true);
      d.poly([[10.8, 16], [17.2, 16]], false, ROLE_DETAIL);
      break;

    case GlyphName.Target:
      d.arc(12, 12, 8.8, Math.PI * -0.93, Math.PI * 0.86, ROLE_LINE);
      d.arc(12, 12, 8.8, Math.PI * 0.07, Math.PI * 0.86, ROLE_LINE);
      d.circle(12, 12, 2);
      break;

    case GlyphName.Radar:
      d.circle(12, 12, 8.6);
      d.circle(12, 12, 4.4, ROLE_LINE);
      d.poly([[12, 12], [18.1, 5.9]], false, ROLE_LINE);
      d.circle(15.2, 15.6, 1.1, ROLE_BODY, true);
      break;

    case GlyphName.NodeGroup:
      d.circle(12, 5.4, 2.3);
      d.circle(4.8, 18, 2.3);
      d.circle(19.2, 18, 2.3);
      d.link(12, 5.4, 4.8, 18, 2.3);
      d.link(12, 5.4, 19.2, 18, 2.3);
      d.link(4.8, 18, 19.2, 18, 2.3);
      break;

    case GlyphName.Connections:
      d.circle(12, 5.2, 2.4);
      d.circle(5.2, 17.6, 2.4);
      d.circle(18.8, 17.6, 2.4);
      d.link(12, 5.2, 5.2, 17.6, 2.4);
      d.link(12, 5.2, 18.8, 17.6, 2.4);
      d.link(5.2, 17.6, 18.8, 17.6, 2.4);
      break;

    case GlyphName.Devices:
      d.poly([[11.4, 14.5], [4, 14.5, 2], [4, 4, 2], [18.8, 4, 2], [18.8, 6.4]], false, ROLE_LINE);
      d.poly([[2.9, 18.2], [11.4, 18.2]], false, ROLE_LINE);
      d.box(15, 10, 20.8, 20.5, 2);
      break;

    case GlyphName.Memory:
      d.box(3.5, 7.2, 20.5, 16.8, 2.5);
      d.poly([[8, 7.2], [8, 3.8]], false, ROLE_LINE);
      d.poly([[12, 7.2], [12, 3.8]], false, ROLE_LINE);
      d.poly([[16, 7.2], [16, 3.8]], false, ROLE_LINE);
      d.poly([[8, 16.8], [8, 20.2]], false, ROLE_LINE);
      d.poly([[12, 16.8], [12, 20.2]], false, ROLE_LINE);
      d.poly([[16, 16.8], [16, 20.2]], false, ROLE_LINE);
      break;

    case GlyphName.Vpn:
      d.poly([[12, 2.9, 1.5], [19.6, 5.5, 2], [19.6, 12.5, 5], [12, 21.1, 2.5], [4.4, 12.5, 5], [4.4, 5.5, 2]],
        true);
      d.circle(12, 10.2, 1.6, ROLE_DETAIL, true);
      d.poly([[12, 11], [12, 14.6]], false, ROLE_DETAIL);
      break;

    case GlyphName.Bolt:
      d.poly([[8.4, 2.8, 2], [16.8, 2.8, 2], [13.8, 9.4, 1.2], [19.2, 9.4, 2.2], [9.4, 21.2, 4.2],
        [11, 13.6, 1.2], [5.2, 13.6, 2.2]], true);
      break;

    case GlyphName.Locate:
      d.circle(12, 12, 6.2);
      d.circle(12, 12, 1.8, ROLE_DETAIL, true);
      d.poly([[12, 2.9], [12, 5.8]], false, ROLE_LINE);
      d.poly([[12, 18.2], [12, 21.1]], false, ROLE_LINE);
      d.poly([[2.9, 12], [5.8, 12]], false, ROLE_LINE);
      d.poly([[18.2, 12], [21.1, 12]], false, ROLE_LINE);
      break;

    case GlyphName.Search:
      d.circle(10.3, 10.3, 6.9, ROLE_LINE);
      d.poly([[15.18, 15.18], [20.6, 20.6]], false, ROLE_LINE);
      break;

    case GlyphName.Sync:
      d.arc(12, 12, 7.78, Math.PI * 1.144, Math.PI * 0.889, ROLE_LINE);
      d.poly([[5, 5], [5, 8.6, 0.4], [8.6, 8.6]], false, ROLE_LINE);
      d.arc(12, 12, 7.78, Math.PI * 0.144, Math.PI * 0.889, ROLE_LINE);
      d.poly([[19, 19], [19, 15.4, 0.4], [15.4, 15.4]], false, ROLE_LINE);
      break;

    case GlyphName.Sort:
      d.poly([[4, 7], [20, 7]], false, ROLE_LINE);
      d.poly([[4, 12], [15, 12]], false, ROLE_LINE);
      d.poly([[4, 17], [10, 17]], false, ROLE_LINE);
      break;

    case GlyphName.Filter:
      d.poly([[4, 7], [20, 7]], false, ROLE_LINE);
      d.poly([[7, 12], [17, 12]], false, ROLE_LINE);
      d.poly([[10, 17], [14, 17]], false, ROLE_LINE);
      break;

    case GlyphName.Add:
      d.poly([[12, 5], [12, 19]], false, ROLE_LINE);
      d.poly([[5, 12], [19, 12]], false, ROLE_LINE);
      break;

    case GlyphName.AddCircle:
      d.circle(12, 12, 8.8, ROLE_LINE);
      d.poly([[12, 7.8], [12, 16.2]], false, ROLE_LINE);
      d.poly([[7.8, 12], [16.2, 12]], false, ROLE_LINE);
      break;

    case GlyphName.Check:
      d.poly([[4.8, 12.5], [9.6, 17.3], [19.4, 6.7]], false, ROLE_LINE);
      break;

    case GlyphName.CheckCircle:
      d.circle(12, 12, 8.8);
      d.poly([[7.59, 12.3], [10.49, 15.2], [16.41, 8.79]], false, ROLE_DETAIL);
      break;

    case GlyphName.Close:
      d.poly([[6, 6], [18, 18]], false, ROLE_LINE);
      d.poly([[18, 6], [6, 18]], false, ROLE_LINE);
      break;

    case GlyphName.ChevronForward:
      d.poly([[8.75, 5.5], [15.25, 12, 0.4], [8.75, 18.5]], false, ROLE_LINE);
      break;

    case GlyphName.ChevronBack:
      d.poly([[15.25, 5.5], [8.75, 12, 0.4], [15.25, 18.5]], false, ROLE_LINE);
      break;

    case GlyphName.ChevronDown:
      d.poly([[5.5, 8.75], [12, 15.25, 0.4], [18.5, 8.75]], false, ROLE_LINE);
      break;

    case GlyphName.ChevronUp:
      d.poly([[5.5, 15.25], [12, 8.75, 0.4], [18.5, 15.25]], false, ROLE_LINE);
      break;

    case GlyphName.ArrowUp:
      d.poly([[12, 5], [12, 19]], false, ROLE_LINE);
      d.poly([[5.5, 11.5], [12, 5, 0.4], [18.5, 11.5]], false, ROLE_LINE);
      break;

    case GlyphName.ArrowDown:
      d.poly([[12, 5], [12, 19]], false, ROLE_LINE);
      d.poly([[5.5, 12.5], [12, 19, 0.4], [18.5, 12.5]], false, ROLE_LINE);
      break;

    case GlyphName.Edit:
      d.poly([[4, 20, 1], [8.75, 18.75, 1], [20.25, 7.25, 1.5], [16.75, 3.75, 1.5], [5.25, 15.25, 1]], true);
      d.poly([[13.25, 7.25], [16.75, 10.75]], false, ROLE_DETAIL);
      break;

    case GlyphName.Delete:
      d.poly([[5.8, 6.8], [18.2, 6.8], [17.2, 21, 2.5], [6.8, 21, 2.5]], true);
      d.poly([[10, 10.5], [10, 17.5]], false, ROLE_DETAIL);
      d.poly([[14, 10.5], [14, 17.5]], false, ROLE_DETAIL);
      d.poly([[3.8, 6.8], [20.2, 6.8]], false, ROLE_LINE);
      d.poly([[9, 6.8], [9, 3.2, 1.4], [15, 3.2, 1.4], [15, 6.8]], false, ROLE_LINE);
      break;

    case GlyphName.Copy:
      d.box(8.5, 7.5, 20.5, 21, 2.5);
      d.poly([[4, 16.5], [4, 3, 2.5], [16, 3]], false, ROLE_LINE);
      break;

    case GlyphName.Export:
      d.poly([[8.4, 10.5], [5, 10.5, 1.5], [5, 21, 2.8], [19, 21, 2.8], [19, 10.5, 1.5], [15.6, 10.5]],
        false, ROLE_LINE);
      d.poly([[12, 15.6], [12, 3]], false, ROLE_LINE);
      d.poly([[8.2, 6.8], [12, 3, 0.4], [15.8, 6.8]], false, ROLE_LINE);
      break;

    case GlyphName.More:
      d.circle(12, 4.2, 1.65, ROLE_LINE, true);
      d.circle(12, 12, 1.65, ROLE_LINE, true);
      d.circle(12, 19.8, 1.65, ROLE_LINE, true);
      break;

    case GlyphName.Language:
      d.poly([[3.2, 3.9, 3], [20.8, 3.9, 3], [20.8, 17.5, 3], [10, 17.5, 0.8], [6.2, 21, 0.6],
        [6.2, 17.5, 0.6], [3.2, 17.5, 3]], true);
      d.poly([[8.6, 14.1], [12, 7.3, 0.4], [15.4, 14.1]], false, ROLE_DETAIL);
      d.poly([[9.85, 11.6], [14.15, 11.6]], false, ROLE_DETAIL);
      break;

    case GlyphName.Paintbrush:
      d.poly([[9.1, 10.51, 1.2], [13.49, 14.9, 1.2], [9.95, 18.43, 3.6], [4.08, 20.2, 1],
        [5.57, 14.05, 3.6]], true);
      d.poly([[12.64, 8.96, 0.6], [15.04, 11.36, 0.6], [21.4, 5, 1.7], [19, 2.6, 1.7]], true);
      break;

    case GlyphName.Palette:
      d.path(PALETTE_PATH);
      d.circle(7.54, 13.89, 1.4, ROLE_DETAIL, true);
      d.circle(7.96, 9.32, 1.4, ROLE_DETAIL, true);
      d.circle(12, 7.15, 1.4, ROLE_DETAIL, true);
      d.circle(16.04, 9.32, 1.4, ROLE_DETAIL, true);
      break;

    case GlyphName.Sun:
      d.circle(12, 12, 4);
      d.poly([[12, 2.9], [12, 4.4]], false, ROLE_LINE);
      d.poly([[12, 19.6], [12, 21.1]], false, ROLE_LINE);
      d.poly([[2.9, 12], [4.4, 12]], false, ROLE_LINE);
      d.poly([[19.6, 12], [21.1, 12]], false, ROLE_LINE);
      d.poly([[5.57, 5.57], [6.63, 6.63]], false, ROLE_LINE);
      d.poly([[18.43, 5.57], [17.37, 6.63]], false, ROLE_LINE);
      d.poly([[5.57, 18.43], [6.63, 17.37]], false, ROLE_LINE);
      d.poly([[18.43, 18.43], [17.37, 17.37]], false, ROLE_LINE);
      break;

    case GlyphName.AppsList:
      d.box(3.5, 3.3, 6.9, 6.7, 1);
      d.box(3.5, 10.3, 6.9, 13.7, 1);
      d.box(3.5, 17.3, 6.9, 20.7, 1);
      d.poly([[10.5, 5], [20.5, 5]], false, ROLE_LINE);
      d.poly([[10.5, 12], [20.5, 12]], false, ROLE_LINE);
      d.poly([[10.5, 19], [20.5, 19]], false, ROLE_LINE);
      break;

    case GlyphName.CloudSync:
      d.path(CLOUD_PATH);
      d.arc(11, 13.2, 3, Math.PI * 0.1944, Math.PI * 1.5, ROLE_DETAIL);
      d.poly([[12.72, 10.74], [13.46, 11.26]], false, ROLE_DETAIL);
      d.poly([[13.01, 8.7], [13.46, 11.26, 0.4], [10.9, 11.71]], false, ROLE_DETAIL);
      break;

    case GlyphName.CloudDownload:
      d.path(CLOUD_PATH);
      d.poly([[12, 8.4], [12, 16]], false, ROLE_DETAIL);
      d.poly([[9, 13], [12, 16, 0.4], [15, 13]], false, ROLE_DETAIL);
      break;

    case GlyphName.Wrench:
      d.path(WRENCH_PATH);
      break;

    case GlyphName.Settings:
      d.poly([[9.87, 5.44, 0.6], [10.09, 3, 0.9], [13.91, 3, 0.9], [14.13, 5.44, 0.6],
        [16.62, 6.87, 0.6], [18.84, 5.84, 0.9], [20.75, 9.16, 0.9], [18.75, 10.57, 0.6],
        [18.75, 13.43, 0.6], [20.75, 14.84, 0.9], [18.84, 18.16, 0.9], [16.62, 17.13, 0.6],
        [14.13, 18.56, 0.6], [13.91, 21, 0.9], [10.09, 21, 0.9], [9.87, 18.56, 0.6],
        [7.38, 17.13, 0.6], [5.16, 18.16, 0.9], [3.25, 14.84, 0.9], [5.25, 13.43, 0.6],
        [5.25, 10.57, 0.6], [3.25, 9.16, 0.9], [5.16, 5.84, 0.9], [7.38, 6.87, 0.6]], true);
      d.circle(12, 12, 3, ROLE_DETAIL);
      break;

    case GlyphName.Gavel:
      d.poly([[14.93, 7.15, 1.5], [11.25, 3.47, 1.5], [3.47, 11.25, 1.5], [7.15, 14.93, 1.5]], true);
      d.poly([[11.04, 11.04], [19.8, 19.8]], false, ROLE_LINE);
      d.poly([[3.2, 20.5], [11.5, 20.5]], false, ROLE_LINE);
      break;

    case GlyphName.Info:
      d.circle(12, 12, 8.8);
      d.circle(12, 7.5, 1.4, ROLE_DETAIL, true);
      d.poly([[12, 11.8], [12, 16.7]], false, ROLE_DETAIL);
      break;

    case GlyphName.Cpu:
      d.box(5.5, 5.5, 18.5, 18.5, 2.2);
      d.box(9.2, 9.2, 14.8, 14.8, 1.2, ROLE_DETAIL);
      d.poly([[8.4, 5.5], [8.4, 2.9]], false, ROLE_LINE);
      d.poly([[12, 5.5], [12, 2.9]], false, ROLE_LINE);
      d.poly([[15.6, 5.5], [15.6, 2.9]], false, ROLE_LINE);
      d.poly([[8.4, 18.5], [8.4, 21.1]], false, ROLE_LINE);
      d.poly([[12, 18.5], [12, 21.1]], false, ROLE_LINE);
      d.poly([[15.6, 18.5], [15.6, 21.1]], false, ROLE_LINE);
      d.poly([[5.5, 8.4], [2.9, 8.4]], false, ROLE_LINE);
      d.poly([[5.5, 12], [2.9, 12]], false, ROLE_LINE);
      d.poly([[5.5, 15.6], [2.9, 15.6]], false, ROLE_LINE);
      d.poly([[18.5, 8.4], [21.1, 8.4]], false, ROLE_LINE);
      d.poly([[18.5, 12], [21.1, 12]], false, ROLE_LINE);
      d.poly([[18.5, 15.6], [21.1, 15.6]], false, ROLE_LINE);
      break;

    case GlyphName.Dns:
      d.box(3.5, 3.5, 20.5, 10.5, 2.5);
      d.box(3.5, 13.5, 20.5, 20.5, 2.5);
      d.circle(7.2, 7, 1.1, ROLE_DETAIL, true);
      d.circle(7.2, 17, 1.1, ROLE_DETAIL, true);
      break;

    case GlyphName.Key:
      d.circle(9.27, 7.99, 5);
      d.circle(9.27, 7.99, 1.4, ROLE_DETAIL, true);
      d.poly([[12.8, 11.53], [19.73, 18.46, 0.8], [17.19, 21.01]], false, ROLE_LINE);
      d.poly([[17.19, 15.91], [15.07, 18.04]], false, ROLE_LINE);
      break;

    case GlyphName.Code:
      d.poly([[7.5, 7.5], [3, 12, 0.5], [7.5, 16.5]], false, ROLE_LINE);
      d.poly([[16.5, 7.5], [21, 12, 0.5], [16.5, 16.5]], false, ROLE_LINE);
      d.poly([[13.8, 5], [10.2, 19]], false, ROLE_LINE);
      break;

    case GlyphName.Broom:
      d.poly([[20.1, 3.9], [13.6, 10.4]], false, ROLE_LINE);
      d.poly([[15.44, 12.24, 1], [11.76, 8.56, 1], [9.78, 10.54], [13.46, 14.22]], true);
      d.poly([[14.02, 14.78, 1], [9.22, 9.98, 1], [3.28, 13.09, 1.5], [10.91, 20.72, 1.5]], true);
      break;

    case GlyphName.Wifi:
      d.path('M3.32 9.56 A13.5 13.5 0 0 1 20.68 9.56', ROLE_LINE);
      d.path('M6.54 13.39 A8.5 8.5 0 0 1 17.46 13.39', ROLE_LINE);
      d.circle(12, 18.6, 1.7, ROLE_LINE, true);
      break;

    case GlyphName.Swap:
      d.poly([[3.5, 8], [20.5, 8]], false, ROLE_LINE);
      d.poly([[17.5, 5], [20.5, 8, 0.4], [17.5, 11]], false, ROLE_LINE);
      d.poly([[20.5, 16], [3.5, 16]], false, ROLE_LINE);
      d.poly([[6.5, 13], [3.5, 16, 0.4], [6.5, 19]], false, ROLE_LINE);
      break;

    case GlyphName.Play:
      d.poly([[8.3, 5.6, 1.2], [18.8, 12, 1.2], [8.3, 18.4, 1.2]], false);
      break;

    case GlyphName.Pause:
      d.poly([[9.1, 5.9, 1.2], [9.1, 18.1, 1.2], [6.9, 18.1, 1.2], [6.9, 5.9, 1.2]], false);
      d.poly([[17.1, 5.9, 1.2], [17.1, 18.1, 1.2], [14.9, 18.1, 1.2], [14.9, 5.9, 1.2]], false);
      break;

    case GlyphName.OpenExternal:
      d.box(3, 3, 21, 21, 3);
      d.poly([[7.6, 16.4], [16.4, 7.6]], false, ROLE_DETAIL);
      d.poly([[11, 7.6], [16.4, 7.6, 0.4], [16.4, 13]], false, ROLE_DETAIL);
      break;

    case GlyphName.Sliders:
      d.poly([[3.2, 5.5], [10.4, 5.5]], false, ROLE_LINE);
      d.poly([[18.6, 5.5], [20.8, 5.5]], false, ROLE_LINE);
      d.circle(14.5, 5.5, 2.5);
      d.poly([[3.2, 12], [4.4, 12]], false, ROLE_LINE);
      d.poly([[12.6, 12], [20.8, 12]], false, ROLE_LINE);
      d.circle(8.5, 12, 2.5);
      d.poly([[3.2, 18.5], [11.4, 18.5]], false, ROLE_LINE);
      d.poly([[19.6, 18.5], [20.8, 18.5]], false, ROLE_LINE);
      d.circle(15.5, 18.5, 2.5);
      break;

    default:
      break;
  }
}

export function drawAppGlyph(
  ctx: CanvasRenderingContext2D,
  name: GlyphName,
  size: number,
  color: string,
  filled: boolean = false,
  strokeWeight: number = GLYPH_LINE_WIDTH,
): void {
  ctx.clearRect(0, 0, size, size);
  ctx.save();
  const scale = size / 24;
  ctx.scale(scale, scale);
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  const d = new GlyphDraw(ctx, color, filled, strokeWeight);
  if (filled) {
    d.pass = 0;
    drawGlyphShapes(d, name);
  }
  d.pass = 1;
  drawGlyphShapes(d, name);
  d.pass = 2;
  drawGlyphShapes(d, name);
  ctx.globalCompositeOperation = 'source-over';
  ctx.restore();
}

export function drawLobedShape(
  ctx: CanvasRenderingContext2D,
  size: number,
  lobes: number,
  depth: number,
  color: string,
  progress: number = 1,
  rotationRad: number = 0,
): void {
  ctx.clearRect(0, 0, size, size);
  ctx.save();
  const cx = size / 2;
  const cy = size / 2;
  const baseR = (size / 2) * (1 - depth * progress);
  const amp = (size / 2) * depth * progress;
  ctx.translate(cx, cy);
  ctx.rotate(rotationRad);
  ctx.beginPath();
  const steps = 144;
  for (let i = 0; i <= steps; i++) {
    const theta = (i / steps) * Math.PI * 2;
    const r = baseR + amp * Math.cos(lobes * theta);
    const x = r * Math.cos(theta);
    const y = r * Math.sin(theta);
    if (i === 0) {
      ctx.moveTo(x, y);
    } else {
      ctx.lineTo(x, y);
    }
  }
  ctx.closePath();
  ctx.fillStyle = color;
  ctx.fill();
  ctx.restore();
}

@Component
export struct FlGlyph {
  @Prop name: GlyphName = GlyphName.Dashboard;
  @Prop glyphSize: number = 22;
  @Prop @Watch('repaint') color: string = '#FF18181B';
  @Prop @Watch('repaint') filled: boolean = false;
  @Prop strokeWeight: number = 1.8;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  private repaint(): void {
    if (!this.ready) {
      return;
    }
    drawAppGlyph(this.ctx, this.name, this.glyphSize, this.color, this.filled, this.strokeWeight);
  }

  build() {
    Canvas(this.ctx)
      .width(this.glyphSize)
      .height(this.glyphSize)
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => {
        this.ready = true;
        this.repaint();
      })
  }
}

@Component
export struct ServiceLogoGlyph {
  @Prop icon: string = 'google';
  @Prop glyphSize: number = 18;
  @Prop @Watch('repaint') color: string = '#FF71717A';

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  private repaint(): void {
    if (!this.ready) {
      return;
    }
    const d = SERVICE_SVG_PATHS[this.icon] ?? SERVICE_SVG_PATHS['google'];
    this.ctx.clearRect(0, 0, this.glyphSize, this.glyphSize);
    this.ctx.save();
    const s = this.glyphSize / 24;
    this.ctx.scale(s, s);
    this.ctx.fillStyle = this.color;
    this.ctx.beginPath();
    traceSvgPath(this.ctx, d);
    this.ctx.fill();
    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.glyphSize)
      .height(this.glyphSize)
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => {
        this.ready = true;
        this.repaint();
      })
  }
}

@Component
export struct ShapeBadgeCanvas {
  @Prop lobes: number = 9;
  @Prop badgeSize: number = 48;
  @Prop depth: number = 0.085;
  @Prop @Watch('repaint') color: string = '#FF007AFF';
  @Prop @Watch('repaint') morphProgress: number = 1;
  @Prop @Watch('repaint') rotationDeg: number = 0;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  private repaint(): void {
    if (!this.ready) {
      return;
    }
    drawLobedShape(
      this.ctx,
      this.badgeSize,
      this.lobes,
      this.depth,
      this.color,
      this.morphProgress,
      (this.rotationDeg * Math.PI) / 180,
    );
  }

  build() {
    Canvas(this.ctx)
      .width(this.badgeSize)
      .height(this.badgeSize)
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => {
        this.ready = true;
        this.repaint();
      })
  }
}

@Component
export struct SpeedSparkline {
  @Prop @Watch('repaint') samples: number[] = [];
  @Prop @Watch('repaint') lineColor: string = '#FF007AFF';
  @Prop chartHeight: number = 64;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private canvasWidth: number = 140;

  private repaint(): void {
    if (!this.ready || this.canvasWidth <= 0) {
      return;
    }
    const w = this.canvasWidth;
    const h = this.chartHeight;
    this.ctx.clearRect(0, 0, w, h);
    if (this.samples.length < 2) {
      return;
    }
    let maxVal = 8192;
    for (const v of this.samples) {
      if (v > maxVal) {
        maxVal = v;
      }
    }
    const count = this.samples.length;
    const step = w / Math.max(1, count - 1);
    this.ctx.save();
    this.ctx.beginPath();
    for (let i = 0; i < count; i++) {
      const x = i * step;
      const y = h - 2 - (Math.min(this.samples[i], maxVal) / maxVal) * (h - 8);
      if (i === 0) {
        this.ctx.moveTo(x, y);
      } else {
        const prevX = (i - 1) * step;
        const prevY = h - 2 - (Math.min(this.samples[i - 1], maxVal) / maxVal) * (h - 8);
        const midX = (prevX + x) / 2;
        this.ctx.quadraticCurveTo(prevX, prevY, midX, (prevY + y) / 2);
        if (i === count - 1) {
          this.ctx.lineTo(x, y);
        }
      }
    }
    this.ctx.strokeStyle = this.lineColor;
    this.ctx.lineWidth = 2;
    this.ctx.lineCap = 'round';
    this.ctx.stroke();

    this.ctx.lineTo(w, h);
    this.ctx.lineTo(0, h);
    this.ctx.closePath();
    const grad = this.ctx.createLinearGradient(0, 0, 0, h);
    const clean = this.lineColor.replace('#', '');
    const rgb = clean.length === 8 ? clean.substring(2) : clean;
    grad.addColorStop(0, `#38${rgb}`);
    grad.addColorStop(1, `#00${rgb}`);
    this.ctx.fillStyle = grad;
    this.ctx.fill();
    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .hitTestBehavior(HitTestMode.None)
      .onAreaChange((_oldArea: Area, newArea: Area) => {
        this.canvasWidth = Number(newArea.width);
        this.repaint();
      })
      .onReady(() => {
        this.ready = true;
        this.repaint();
      })
  }
}
