export enum FailureKind {
  Config = 'config',
  Software = 'software',
  Permission = 'permission',
  Network = 'network',
  User = 'user',
}

export interface Failure {
  kind: FailureKind;
  reason: string;
  detail: string;
}

export interface CoreResult {
  ok: boolean;
  failure?: Failure;
}

export function configFailure(reason: string, detail: string = ''): Failure {
  return { kind: FailureKind.Config, reason: reason, detail: detail };
}

export function softwareFailure(reason: string, detail: string = ''): Failure {
  return { kind: FailureKind.Software, reason: reason, detail: detail };
}

export function permissionFailure(reason: string, detail: string = ''): Failure {
  return { kind: FailureKind.Permission, reason: reason, detail: detail };
}

export function networkFailure(reason: string, detail: string = ''): Failure {
  return { kind: FailureKind.Network, reason: reason, detail: detail };
}

export function userFailure(reason: string, detail: string = ''): Failure {
  return { kind: FailureKind.User, reason: reason, detail: detail };
}

function prefix(kind: FailureKind): string {
  switch (kind) {
    case FailureKind.Config:
      return '配置问题：';
    case FailureKind.Software:
      return '软件出错：';
    case FailureKind.Permission:
      return '权限问题：';
    case FailureKind.Network:
      return '网络问题：';
    default:
      return '';
  }
}

export function formatFailure(failure: Failure): string {
  const detail = failure.detail.length > 0 ? `（${failure.detail}）` : '';
  return `${prefix(failure.kind)}${failure.reason}${detail}`;
}

export function shortFailure(failure: Failure): string {
  return failure.reason;
}

function looksLikeConfigError(error: string): boolean {
  const text = error.toLowerCase();
  return text.includes('yaml') || text.includes('unmarshal') ||
    text.includes('subscription') || text.includes('proxy') ||
    text.includes('rule') || text.includes('parse') ||
    text.includes('format');
}

export function failureFromCore(kind: string | undefined, error: string | undefined): Failure {
  const reason = error === undefined || error.length === 0 ? '核心未提供错误详情' : error;
  if (kind === 'config' || (kind === undefined && looksLikeConfigError(reason))) {
    return configFailure(reason);
  }
  return softwareFailure(reason);
}

export function failureFromStatus(message: string, kind: FailureKind | ''): Failure {
  const resolved = kind === '' ? FailureKind.Software : kind;
  const label = prefix(resolved);
  const reason = message.startsWith(label) ? message.substring(label.length) : message;
  return { kind: resolved, reason: reason, detail: '' };
}

export function failureFromException(error: Object, context: string = ''): Failure {
  let reason: string;
  if (error instanceof Error) {
    reason = error.message;
  } else {
    try {
      reason = JSON.stringify(error);
    } catch (_ignored) {
      reason = '未知异常';
    }
  }
  const detail = reason.length > 0 ? reason : '未知异常';
  return context.length > 0 ? softwareFailure(context, detail) : softwareFailure(detail);
}
