import type { DbConfigSource } from '#admin/server/drizzle/db'
import {
    runSqlMigrations,
    type SqlMigrationsRuntimeConfig
} from '#admin/server/utils/sqlMigrations'

/**
 * 服务端启动前的模块 SQL 迁移检查。
 *
 * 行为：
 * - 每个模块在自己的 nuxt.config.ts 里通过 runtimeConfig.sqlMigrations.modules 登记自己的 sql 目录；
 * - 执行器按 dependsOn 拓扑排序后逐模块执行未执行的 `NNNname.sql`；
 * - 首次引导（__drizzle_migrations 不存在）要求当前数据库没有任何表，否则直接报错阻止启动；
 * - 失败时直接退出进程（进程退出码 1），避免带着半初始化结构对外提供服务。
 *
 * 注意：Nitro 的 plugins 在初始化时不会 await 异步插件，所以这里把检查结果保存为
 * `migrationReady`，并在每个请求进入前 await 它，确保没有请求会在迁移完成前被处理。
 */
let migrationReady: Promise<void> | null = null

export default defineNitroPlugin((nitroApp) => {
    // 构建期预渲染也会加载 Nitro 插件；预渲染阶段不应连接数据库执行迁移。
    // Nitro 会把 import.meta.preset 替换成构建期字面量（prerender 阶段为 nitro-prerender）。
    if (import.meta.preset === 'nitro-prerender') {
        return
    }

    migrationReady = runSqlMigrations(
        useRuntimeConfig() as unknown as SqlMigrationsRuntimeConfig & DbConfigSource
    ).catch((error) => {
        console.error('[sql-migrations] 启动前迁移检查失败，服务将退出：')
        console.error(error)
        process.exit(1)
        throw error
    })

    nitroApp.hooks.hook('request', async () => {
        if (migrationReady) {
            await migrationReady
        }
    })
})
