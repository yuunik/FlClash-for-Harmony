import { i18n } from '@kit.LocalizationKit';
import { EN } from './i18n/StringsEn';
import { ZH } from './i18n/StringsZh';
import { JA } from './i18n/StringsJa';
import { KO } from './i18n/StringsKo';

/**
 * 支持的界面语言。系统语言不在其中时统一回退英文。
 */
export type AppLanguage = 'zh' | 'en' | 'ja' | 'ko';

const SUPPORTED: AppLanguage[] = ['zh', 'en', 'ja', 'ko'];

let current: AppLanguage = 'en';
let initialized: boolean = false;

function normalizeTag(tag: string): AppLanguage {
  const lower: string = tag.toLowerCase();
  if (lower.startsWith('zh')) {
    return 'zh';
  }
  if (lower.startsWith('ja')) {
    return 'ja';
  }
  if (lower.startsWith('ko')) {
    return 'ko';
  }
  if (lower.startsWith('en')) {
    return 'en';
  }
  // 非中英日韩：统一英文
  return 'en';
}

function detectFromSystem(): AppLanguage {
  try {
    const language: string = i18n.System.getSystemLanguage();
    if (language !== undefined && language !== null && language.length > 0) {
      return normalizeTag(language);
    }
  } catch (err) {
    // 系统接口不可用时按英文处理
  }
  try {
    const preferred: string[] = i18n.System.getPreferredLanguageList();
    if (preferred.length > 0) {
      return normalizeTag(preferred[0]);
    }
  } catch (err) {
    // 忽略，使用英文兜底
  }
  return 'en';
}

/** 当前生效的界面语言（懒加载系统语言）。 */
export function getLanguage(): AppLanguage {
  if (!initialized) {
    current = detectFromSystem();
    initialized = true;
  }
  return current;
}

/** 是否属于受支持的语言。 */
export function isSupportedLanguage(lang: AppLanguage): boolean {
  return SUPPORTED.indexOf(lang) >= 0;
}

/**
 * 用 Ability 的 Configuration.language（如 zh-Hans、en-US）刷新界面语言。
 * 不传或为空时回退读取系统语言。
 */
export function syncLanguage(tag?: string): void {
  if (tag !== undefined && tag !== null && tag.length > 0) {
    current = normalizeTag(tag);
  } else {
    current = detectFromSystem();
  }
  initialized = true;
}

/** 语言的自称，用于语言页与工具页展示，任何界面语言下都保持一致。 */
export function languageName(lang: AppLanguage): string {
  switch (lang) {
    case 'zh':
      return '简体中文';
    case 'ja':
      return '日本語';
    case 'ko':
      return '한국어';
    default:
      return 'English';
  }
}

function dictionaryFor(lang: AppLanguage): Record<string, string> {
  switch (lang) {
    case 'zh':
      return ZH;
    case 'ja':
      return JA;
    case 'ko':
      return KO;
    default:
      return EN;
  }
}

function applyArgs(template: string, args: (string | number | undefined)[]): string {
  let text: string = template;
  for (let i = 0; i < args.length; i++) {
    const value = args[i];
    if (value === undefined) {
      continue;
    }
    text = text.replace(`{${i}}`, `${value}`);
  }
  return text;
}

/**
 * 取当前语言的文案。key 不存在时依次回退英文、key 本身，保证界面不出现空白。
 * 支持 {0} ~ {3} 四个占位符。
 */
export function t(key: string,
  a?: string | number,
  b?: string | number,
  c?: string | number,
  d?: string | number): string {
  const dict = dictionaryFor(getLanguage());
  const text: string | undefined = dict[key];
  if (text !== undefined) {
    return applyArgs(text, [a, b, c, d]);
  }
  const fallback: string | undefined = EN[key];
  if (fallback !== undefined) {
    return applyArgs(fallback, [a, b, c, d]);
  }
  return key;
}

/** 一次性翻译一组 key，用于免责声明等成段文案。 */
export function tList(keys: string[]): string[] {
  return keys.map((key: string) => t(key));
}
