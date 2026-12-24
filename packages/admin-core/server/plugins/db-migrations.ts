import type { DbConfigSource } from '#admin/server/drizzle/db'
import {
    beginStartupCheck,
    getStartupDetail,
    markStartupFailed
} from '#admin/server/utils/startupProgress'
import {
    logSqlMigration,
    runSqlMigrations,
    type SqlMigrationsRuntimeConfig
} from '#admin/server/utils/sqlMigrations'

/**
 * 输出失败信息（使用 console.error，保留 Nuxt dev/consola 的红色错误格式）。
 * 不终止进程：保持加载页/本地与运维详情、日志可访问，业务请求由门禁挡住。
 */
function printFailureToTerminal(error: unknown) {
    const detail = getStartupDetail()
    const errorText = error instanceof Error ? (error.stack || error.message) : String(error)
    const lines = [
        `[sql-migrations] Pre-start migration check failed`,
        errorText
    ]

    if (detail.logs.length > 0) {
        lines.push('--- Startup logs ---')
        for (const entry of detail.logs) {
            lines.push(`[${new Date(entry.time).toISOString()}] [${entry.level}] ${entry.message}`)
        }
    }

    console.error(lines.join('\n'))
}

/**
 * 服务端启动前的模块 SQL 迁移检查。
 *
 * 行为：
 * - 每个模块在自己的 nuxt.config.ts 里通过 runtimeConfig.sqlMigrations.modules 登记自己的 sql 目录；
 * - 执行器按 dependsOn 拓扑排序后逐模块执行未执行的 `NNNname.sql`；
 * - 首次引导（__drizzle_migrations 不存在）要求当前数据库没有任何表，否则直接报错；
 * - 任一失败都会记录错误并进入失败状态，但不会自动退出进程：加载页、本地/运维详情和日志仍可访问，
 *   业务请求由门禁挡住；修复问题后重启进程重试。
 *
 * 注意：Nitro 的 plugins 初始化时不会 await 异步插件，所以这里只同步启动检查，
 * 实际门禁由 server/middleware/00-startup-gate.ts 根据进度状态统一执行。
 */
export default defineNitroPlugin(() => {
    // 构建期预渲染也会加载 Nitro 插件；预渲染阶段不应连接数据库执行迁移。
    // Nitro 会把 import.meta.preset 替换成构建期字面量（prerender 阶段为 nitro-prerender）。
    if (import.meta.preset === 'nitro-prerender') {
        return
    }

    beginStartupCheck()
    logSqlMigration('Starting pre-start migration check')

    try {
        void runSqlMigrations(
            useRuntimeConfig() as unknown as SqlMigrationsRuntimeConfig & DbConfigSource
        ).catch((error) => {
            markStartupFailed(error)
            printFailureToTerminal(error)
        })
    } catch (error) {
        markStartupFailed(error)
        printFailureToTerminal(error)
    }
})
