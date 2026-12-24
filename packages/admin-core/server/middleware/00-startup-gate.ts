import { getHeader, getMethod, getRequestURL, send, setHeader, setResponseStatus } from 'h3'
import { isStartupBlocked } from '#admin/server/utils/startupProgress'
import { renderStartupPage } from '#admin/server/utils/startupPage'

const STARTUP_API_PATHS = new Set([
    '/api/system/startup/status',
    '/api/system/startup/detail'
])

const STATIC_PATHS = ['/_nuxt/', '/__nuxt/', '/favicon.ico', '/icon.svg']

function isStaticPath(pathname: string) {
    return STATIC_PATHS.some(item => item.endsWith('/') ? pathname.startsWith(item) : pathname === item)
}

/**
 * 启动门禁：服务启动/迁移检查与执行期间，所有业务请求都先落到升级加载页或 503。
 *
 * - 公开状态/运维详情接口放行（详情自身做后端鉴权）
 * - 浏览器文档请求返回独立加载页（内联 CSS/JS，不依赖 Nuxt 资源），普通用户只看到通用提示
 * - 其它 API/请求返回 503 通用 JSON，不返回任何细节
 * - 预渲染阶段直接跳过（构建期不需要这个门禁）
 */
export default defineEventHandler(async (event) => {
    if (import.meta.preset === 'nitro-prerender' || !isStartupBlocked()) {
        return
    }

    const pathname = getRequestURL(event).pathname

    if (STARTUP_API_PATHS.has(pathname) || isStaticPath(pathname)) {
        return
    }

    setHeader(event, 'cache-control', 'no-store')
    setHeader(event, 'retry-after', 5)

    const method = getMethod(event)
    const accept = getHeader(event, 'accept') ?? ''
    const wantsHtml = (method === 'GET' || method === 'HEAD') && accept.includes('text/html')

    if (wantsHtml) {
        const config = useRuntimeConfig(event) as {
            public?: { appName?: string }
            startupGate?: { title?: string, message?: string }
        }
        const html = renderStartupPage({
            appName: config.public?.appName,
            title: config.startupGate?.title,
            message: config.startupGate?.message
        })
        setResponseStatus(event, 503)
        setHeader(event, 'content-type', 'text/html; charset=utf-8')
        await send(event, html, 'text/html')
        return
    }

    setResponseStatus(event, 503)
    setHeader(event, 'content-type', 'application/json; charset=utf-8')
    await send(event, JSON.stringify({
        code: 'system.upgrading',
        message: 'System is upgrading, please wait for auto-refresh'
    }), 'application/json')
})
