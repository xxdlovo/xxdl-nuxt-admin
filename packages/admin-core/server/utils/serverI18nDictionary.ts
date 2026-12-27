/**
 * 服务端翻译字典的纯函数工具。
 *
 * 这里不依赖 Nuxt / Nitro 运行时，便于单测；真正的字典由构建期生成的
 * `#build/server-i18n-translations` 提供（按 Layer 合并宿主/业务层 `app/locales`）。
 */

export type MessageTree = Record<string, unknown>
export type MessageTranslator = (key: string, params?: Record<string, unknown>) => string

const UNSAFE_KEYS = new Set(['__proto__', 'constructor', 'prototype'])

export function isPlainObject(value: unknown): value is MessageTree {
    return value !== null && typeof value === 'object' && !Array.isArray(value)
}

/**
 * 深合并翻译字典：普通对象递归合并，其余值（字符串、数组、null 等）由后层覆盖。
 *
 * 不修改入参；跳过原型链污染相关 key。
 * 与 `nuxt-i18n-micro` 的层级合并语义保持一致：基座在底、业务层次之、宿主最高，
 * 后层只覆盖自己声明的叶子 key，未声明的基座同级 key 会保留。
 */
export function deepMergeMessages(base: MessageTree, override: MessageTree): MessageTree {
    const result: MessageTree = { ...base }

    for (const key of Object.keys(override)) {
        if (UNSAFE_KEYS.has(key)) {
            continue
        }

        const next = override[key]
        const current = result[key]

        if (isPlainObject(current) && isPlainObject(next)) {
            result[key] = deepMergeMessages(current, next)
        }
        else if (isPlainObject(next)) {
            result[key] = deepMergeMessages({}, next)
        }
        else {
            result[key] = next
        }
    }

    return result
}

/**
 * 解析嵌套 key，如 "form.userName.required" → "请输入用户名"。
 * 命中的值不是字符串时返回 undefined。
 */
export function resolveNestedKey(messages: MessageTree, key: string): string | undefined {
    if (!key) {
        return undefined
    }

    let current: unknown = messages

    for (const segment of key.split('.')) {
        if (UNSAFE_KEYS.has(segment) || !isPlainObject(current) || !Object.prototype.hasOwnProperty.call(current, segment)) {
            return undefined
        }
        current = current[segment]
    }

    return typeof current === 'string' ? current : undefined
}

/**
 * 替换 `{name}` 占位符；未提供的参数保持原样，便于发现漏传。
 */
export function interpolate(text: string, params?: Record<string, unknown>): string {
    if (!params) {
        return text
    }

    return text.replace(/\{(\w+)\}/g, (matched, name: string) => {
        const value = params[name]

        return value === undefined || value === null ? matched : String(value)
    })
}

export function lookupMessage(
    messages: MessageTree,
    key: string,
    params?: Record<string, unknown>
): string {
    const translation = resolveNestedKey(messages, key)
    return translation === undefined ? key : interpolate(translation, params)
}

/** 基于一份字典创建翻译函数；未命中的 key 原样返回。 */
export function createMessageTranslator(messages: MessageTree): MessageTranslator {
    return (key: string, params?: Record<string, unknown>) => lookupMessage(messages, key, params)
}
