import type { H3Event } from 'h3'
import { createError } from 'h3'
import { createContext } from '#admin/server/trpc/context'
import { authService } from '#admin/server/sys-router/auth/AuthService'
import { customPermissionCode } from '#admin/shared/auth'

/**
 * 启动详情接口权限码。
 *
 * 管理员（isAdmin === 1）始终可看；其它用户需要在 RBAC 中拥有此权限码
 * （可在「菜单管理」新增按钮权限 system:startup:detail 并分配给运维角色）。
 * 未在 sys_menu 登记该权限码时，只有管理员能看详情——与 openapi guard 的约定一致。
 */
export const STARTUP_DETAIL_PERMISSION_CODE = customPermissionCode('system:startup', 'detail')

/**
 * 本地启动环境（开发/本地运行）允许直接查看启动详情与日志，不依赖登录会话。
 *
 * `import.meta.dev` 在 Nuxt dev 构建中为 true；同时兼容以非 production 方式
 * 本地启动 `node .output/server/index.mjs` 的场景。生产镜像通过
 * `NODE_ENV=production` 关闭该放行。
 */
export function isLocalStartupEnvironment() {
    const meta = import.meta as ImportMeta & { dev?: boolean }
    if (meta.dev === true) {
        return true
    }
    return typeof process !== 'undefined' && process.env.NODE_ENV !== 'production'
}

function getErrorStatusCode(error: unknown): number | undefined {
    if (error && typeof error === 'object' && 'statusCode' in error) {
        return Number((error as { statusCode?: unknown }).statusCode)
    }
    return undefined
}

function unauthorized() {
    return createError({ statusCode: 401, statusMessage: 'Unauthorized', message: 'Unauthorized' })
}

function forbidden() {
    return createError({ statusCode: 403, statusMessage: 'Forbidden', message: 'Forbidden' })
}

/**
 * 启动详情访问校验（后端强制）。
 *
 * - 先读 nuxt-auth-utils 签名会话；没有会话直接 401；
 * - 优先走现有会话守卫 + RBAC 权限校验；
 * - 数据库配置缺失/不可用时：管理员仍可根据签名会话中的 isAdmin 放行（便于查看启动失败原因），
 *   其它用户失败关闭（403）。
 */
export async function assertStartupDetailAccess(event: H3Event): Promise<void> {
    if (isLocalStartupEnvironment()) {
        return
    }

    let session: Awaited<ReturnType<typeof getUserSession>>
    try {
        session = await getUserSession(event)
    } catch {
        // 会话密钥未配置/会话无法解密时，按未登录处理，不返回 500 及内部错误信息
        throw unauthorized()
    }
    const sessionUser = session.user ?? null

    if (!sessionUser) {
        throw unauthorized()
    }

    try {
        const ctx = await createContext(event)
        const user = ctx.user

        if (!user) {
            throw unauthorized()
        }

        if (user.isAdmin === 1) {
            return
        }

        let permissionCodes: string[]
        try {
            permissionCodes = await authService(ctx).listPermissionCodes(user)
        } catch {
            throw forbidden()
        }

        if (!permissionCodes.includes(STARTUP_DETAIL_PERMISSION_CODE)) {
            throw forbidden()
        }
    } catch (error) {
        const statusCode = getErrorStatusCode(error)
        if (statusCode === 401 || statusCode === 403) {
            throw error
        }

        // 数据库不可用/未配置：已签名的管理员会话仍可查看启动失败原因；其它用户失败关闭
        if (sessionUser.isAdmin === 1) {
            return
        }

        throw forbidden()
    }
}
