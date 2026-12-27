import { getCookie, type H3Event } from 'h3'
import { serverTranslations } from '#server-i18n-translations'
import { createMessageTranslator, type MessageTranslator, type MessageTree } from './serverI18nDictionary'

const translations = serverTranslations as Record<string, MessageTree>
const defaultLocale = 'en'

function normalizeLocale(locale?: string | null) {
  return locale?.toLowerCase().split(',')[0]?.trim().split('-')[0]
}

function resolveLocaleTranslation(locale?: string | null): MessageTree {
  const normalized = normalizeLocale(locale)
  const messages = normalized ? translations[normalized] : undefined

  return messages ?? translations[defaultLocale] ?? Object.values(translations)[0] ?? {}
}

/**
 * 创建服务端翻译函数。
 *
 * 字典由 `modules/server-i18n.ts` 在构建期按 layer 合并：
 * 基座默认字典 < 业务层 < 宿主，普通对象递归合并、同名叶子后层覆盖。
 * 请求语言优先从 `i18n_locale` cookie 读取，取不到时回落英文。
 */
export function createServerT(event: H3Event): MessageTranslator {
  const cookie = getCookie(event, 'i18n_locale')
  const messages = resolveLocaleTranslation(cookie)

  return createMessageTranslator(messages)
}

/**
 * 根据语言代码直接获取翻译函数（无需 event）。
 * 未配置或未命中的语言回落英文；未命中的 key 原样返回。
 */
export function createLocaleT(locale: string = 'en'): MessageTranslator {
  return createMessageTranslator(resolveLocaleTranslation(locale))
}

/** 当前服务端合并字典中包含的 locale（供错误格式化做语言白名单判断）。 */
export function getServerI18nLocales(): string[] {
  return Object.keys(translations)
}
