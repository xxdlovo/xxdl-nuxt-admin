import type { H3Event } from 'h3'

type SessionSecretRuntimeConfig = {
    appSecret?: string
    session?: {
        password?: string
    }
}

/**
 * 读取 session 加密密钥。
 *
 * Nuxt 4.6+ / nuxt-auth-utils 0.6+ 使用 `appSecret`（由 `NUXT_APP_SECRET` 注入）。
 * 旧版本的 `NUXT_SESSION_PASSWORD` 仅作为兼容 fallback 保留。
 *
 * 验证码签名、「记住我」加密、代码生成 AI 短期令牌都派生自这个密钥，
 * 这里统一读取 appSecret，同时兼容旧 `NUXT_SESSION_PASSWORD`。
 */
export function getSessionSecret(event?: H3Event): string {
    const config = (event ? useRuntimeConfig(event) : useRuntimeConfig()) as SessionSecretRuntimeConfig
    const appSecret = typeof config.appSecret === 'string' ? config.appSecret.trim() : ''
    const envAppSecret = process.env.NUXT_APP_SECRET?.trim() || ''

    return appSecret
        || envAppSecret
        || config.session?.password
        || process.env.NUXT_SESSION_PASSWORD
        || ''
}
