import { useLogger } from 'evlog'
import { sysMenuRepo, type SysMenuRow } from './SysMenuRepo'
import type { Context } from '#admin/server/trpc/context';
import { AppError } from '#admin/server/utils/appError'
import type { OrmPageResp } from '#admin/server/utils/ApiResp'
import type { SysMenuAddDTO, SysMenuDto, SysMenuPageQueryDTO, SysMenuQueryDTO, SysMenuUpdateDTO } from "#admin/shared/system/menu";
import { randomUuid } from "#admin/shared/utils/uuid";
import type { RbacFlatMenu } from '#admin/shared/auth'
import { rbacCacheService } from '#admin/server/sys-router/storage/cache/RbacCacheService'

function toRbacFlatMenu(menu: SysMenuRow): RbacFlatMenu {
    return {
        id: menu.id,
        parentId: menu.parentId ?? null,
        name: menu.name,
        i18nKey: menu.i18nKey ?? null,
        code: menu.code,
        type: menu.type,
        path: menu.path ?? null,
        component: menu.component ?? null,
        externalLink: menu.externalLink ?? null,
        routeQuery: menu.routeQuery ?? null,
        icon: menu.icon ?? null,
        sortOrder: menu.sortOrder ?? 0,
        visible: menu.visible ?? 0
    }
}

/**
 * 菜单的多语言 key：优先配置的 i18nKey，未配置时按 code 推导。
 * 推导规则与 SQL 回填一致：`:` 与 `/` 换成 `_`、去首尾 `_`、前缀 `menu.`。
 */
function resolveMenuI18nKey(i18nKey?: string | null, code?: string | null) {
    const explicit = i18nKey?.trim()
    if (explicit) {
        return explicit
    }

    const normalized = (code ?? '').trim().replace(/[:/]/g, '_').replace(/^_+|_+$/g, '')
    return normalized ? `menu.${normalized}` : ''
}

/**
 * 按 `.` 拆分 key 写入嵌套对象，返回是否写入成功。
 *
 * 菜单的 i18n_key 是层级路径（`menu.system.user`），但同一个节点也可能自带词条
 * （目录 `menu.system` = "系统管理"）。JSON 里一个键不能既是字符串又是对象，
 * 因此冲突时把自身词条放进 `<path>.title`：
 *
 * ```json
 * { "menu": { "system": { "title": "系统管理", "user": "用户管理" } } }
 * ```
 *
 * 运行时 `localizeMenuName` 会按 `key` → `key.title` 依次查找，所以目录 `menu.system`
 * 仍能取到 "系统管理"，子菜单 `menu.system.user` 也保留层级。
 */
function setNestedI18nValue(root: Record<string, unknown>, key: string, value: string) {
    const parts = key.split('.').filter(Boolean)
    if (parts.length === 0) {
        return false
    }

    let node = root
    for (let i = 0; i < parts.length - 1; i++) {
        const part = parts[i]!
        const current = node[part]
        if (typeof current === 'string') {
            // 该节点先以字符串写入（目录/菜单自身词条），现在要展开子级 → 自身词条降级到 title
            node[part] = { title: current }
        } else if (typeof current !== 'object' || current === null) {
            node[part] = {}
        }
        node = node[part] as Record<string, unknown>
    }

    const last = parts[parts.length - 1]!
    const existing = node[last]
    if (typeof existing === 'string') {
        return false
    }
    if (typeof existing === 'object' && existing !== null) {
        // 该节点已有子级（先作为父节点写入）→ 自身词条放进 title，避免覆盖子级
        const target = existing as Record<string, unknown>
        if (typeof target.title === 'string') {
            return false
        }
        target.title = value
        return true
    }
    if (existing !== undefined) {
        return false
    }

    node[last] = value
    return true
}

export function sysMenuService(ctx: Context) {
    const repo = sysMenuRepo(ctx)
    const rbacCache = rbacCacheService()
    // evlog 宽事件：只记动作与标识（id / 条数），不打印完整入参出参
    const log = useLogger(ctx.event, 'server/sys-router/menu')

    return {
        async create(data: SysMenuAddDTO): Promise<string> {
            const uuid = randomUuid()
            const pojo = { ...data, id: uuid }
            await repo.create(pojo)
            await Promise.all([rbacCache.invalidateAllRoles(), rbacCache.invalidateAdmin()])
            log.info('menu created', { menu: { action: 'create', id: uuid } })
            return uuid
        },
        async remove(id: string): Promise<boolean> {
            const ids = await repo.listSelfAndDescendantIds([id])
            await repo.batchRemove(ids)
            await Promise.all([rbacCache.invalidateAllRoles(), rbacCache.invalidateAdmin()])
            log.info('menu removed', { menu: { action: 'remove', id } })
            return true
        },
        async batchRemove(ids: string[]): Promise<number> {
            if (ids.length === 0) {
                return 0
            }

            const deleteIds = await repo.listSelfAndDescendantIds(ids)
            await repo.batchRemove(deleteIds)
            await Promise.all([rbacCache.invalidateAllRoles(), rbacCache.invalidateAdmin()])
            log.info('menu batch removed', { menu: { action: 'batchRemove', count: ids.length } })
            return deleteIds.length
        },
        async updateById(id: string, data: SysMenuUpdateDTO): Promise<boolean> {
            await repo.updateById(id, data)
            await Promise.all([rbacCache.invalidateAllRoles(), rbacCache.invalidateAdmin()])
            log.info('menu updated', { menu: { action: 'update', id } })
            return true
        },
        async getOne(req: SysMenuQueryDTO): Promise<SysMenuDto> {
            const pojo = await repo.getOne(req)
            if (!pojo) throw new AppError('common.notExist')
            log.info('menu fetched', { menu: { action: 'getOne' } })
            return pojo
        },
        async getById(id: string): Promise<SysMenuDto> {
            const pojo = await repo.getById(id)
            if (!pojo) throw new AppError('common.notExist')
            log.info('menu fetched', { menu: { action: 'getById', id } })
            return pojo
        },
        async page(req: SysMenuPageQueryDTO): Promise<OrmPageResp> {
            const { page, pageSize, parentId, ...dto } = req

            const result = await repo.pageByParent(page, pageSize, dto, parentId)
            log.info('menu page queried', { menu: { action: 'page', page, pageSize, total: result.total } })
            return result
        },
        async list(dto: any): Promise<SysMenuDto[]> {
            const list = await repo.list(dto)
            log.info('menu listed', { menu: { action: 'list', count: list.length } })
            return list
        },
        /**
         * 导出多语言字典（不分页）：只包含目录（type=0）与菜单（type=1），不含按钮。
         *
         * 返回可直接粘贴进 locales 的嵌套对象，如：
         * `{ "menu": { "system": "系统管理", "system_user": "用户管理" } }`。
         *
         * key 优先取菜单配置的 i18nKey；未配置时按 code 推导（与 SQL 回填规则一致：
         * `:` 与 `/` 换成 `_`、去首尾 `_`、前缀 `menu.`）。未补 i18nKey 的菜单只会得到
         * 候选 key，需要在菜单编辑里填上 i18nKey 才会在运行时生效。
         */
        async i18nDictionary(): Promise<Record<string, unknown>> {
            const list = await repo.listSort()
            const root: Record<string, unknown> = {}
            let count = 0

            for (const menu of list) {
                if (menu.type !== 0 && menu.type !== 1) {
                    continue
                }

                const key = resolveMenuI18nKey(menu.i18nKey, menu.code)
                const name = menu.name?.trim() || ''
                if (!key || !name) {
                    continue
                }

                if (setNestedI18nValue(root, key, name)) {
                    count += 1
                }
            }

            log.info('menu i18n dictionary exported', {
                menu: { action: 'i18nDictionary', rows: list.length, entries: count }
            })
            return root
        },
        /**
         * List all enabled menu/permission records for an admin user.
         * Visibility and menu type are filtered later by the RBAC tree builder.
         */
        async listEnabledForAdmin(): Promise<RbacFlatMenu[]> {
            const menus = await repo.listEnabledRows()
            log.info('menu listed', { menu: { action: 'listEnabledForAdmin', count: menus.length } })

            return menus.map(toRbacFlatMenu)
        },
        /**
         * List enabled menu/permission records granted by the provided role ids.
         * This returns flat records so callers can derive both permission codes and menu trees.
         */
        async listEnabledByRoleIds(roleIds: string[]): Promise<RbacFlatMenu[]> {
            const menus = await repo.listEnabledRowsByRoleIds(roleIds)
            log.info('menu listed', { menu: { action: 'listEnabledByRoleIds', count: menus.length } })

            return menus.map(toRbacFlatMenu)
        },
    }
}
