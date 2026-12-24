import { setHeader } from 'h3'
import { getPublicStartupStatus } from '#admin/server/utils/startupProgress'

/**
 * 启动/升级状态（公开）。
 *
 * 只返回 `{ ready }`，不暴露阶段、模块、文件、数量或错误信息；
 * 普通用户据此等待自动刷新，运维详情走带后端鉴权的 detail 接口。
 */
export default defineEventHandler((event) => {
    setHeader(event, 'cache-control', 'no-store')
    return getPublicStartupStatus()
})
