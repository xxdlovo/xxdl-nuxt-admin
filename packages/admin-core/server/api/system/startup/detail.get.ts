import { setHeader } from 'h3'
import { assertStartupDetailAccess } from '#admin/server/utils/startupAccess'
import { getStartupDetail } from '#admin/server/utils/startupProgress'

/**
 * 启动/升级详情（仅运维）。
 *
 * 后端强制鉴权：管理员或拥有 system:startup:detail 权限码的已登录用户；
 * 未授权返回 401/403 通用错误，不包含任何任务信息。
 */
export default defineEventHandler(async (event) => {
    await assertStartupDetailAccess(event)
    setHeader(event, 'cache-control', 'no-store')
    return getStartupDetail()
})
