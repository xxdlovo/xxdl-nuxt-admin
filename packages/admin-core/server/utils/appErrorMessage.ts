import type { MessageTranslator } from './serverI18nDictionary'

export type AppErrorLike = {
    i18nKey: string
    message?: string | null
    params?: Record<string, unknown>
}

/**
 * 计算 AppError 的展示文案与错误分类。
 *
 * 回退顺序：
 * 1. 翻译 key 命中 → 返回翻译结果（`{message}` 与结构化 `params` 都支持插值）；
 * 2. 翻译缺失且 AppError 带自定义 message → 返回原始 message；
 * 3. 翻译缺失且没有自定义 message → 返回通用分类文案（系统错误分类）。
 *
 * 注意：AppError 默认会把 message 设为 i18nKey，这种情况不算“自定义 message”，
 * 否则界面会直接显示原始的 `rpa.hourlyLimitExceeded` 这类 key。
 */
export function resolveAppErrorMessage(
    appError: AppErrorLike,
    t: MessageTranslator,
    fallbackTypeKey = 'system.businessError'
): { i18nKey: string, errorType: string, message: string } {
    const i18nKey = appError.i18nKey
    const rawMessage = typeof appError.message === 'string' ? appError.message : ''
    const hasCustomMessage = Boolean(rawMessage && rawMessage !== i18nKey)
    const params = {
        ...(hasCustomMessage ? { message: rawMessage } : {}),
        ...(appError.params ?? {})
    }
    const errorType = t(fallbackTypeKey)
    const translated = t(i18nKey, params)
    const message = translated && translated !== i18nKey
        ? translated
        : hasCustomMessage
            ? rawMessage
            : errorType

    return { i18nKey, errorType, message }
}
