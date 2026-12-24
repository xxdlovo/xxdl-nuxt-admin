//#admin/server/sys-router/menu
import { router, proc } from '#admin/server/trpc/init'
import { sysMenuService } from './SysMenuService'
import z from 'zod'
import { SysMenuAddSchema, SysMenuUpdateSchema, SysMenuQuerySchema, SysMenuPageQuerySchema } from '#admin/shared/system/menu'

const listProc = proc({ permission: 'system:menu:list' })
const addProc = proc({ permission: 'system:menu:add' })
const editProc = proc({ permission: 'system:menu:edit' })
const delProc = proc({ permission: 'system:menu:del' })

export const sysMenuRouter = router({
    create: addProc.input(SysMenuAddSchema)
        .mutation(async ({ ctx, input }) => {
            return sysMenuService(ctx).create(input)
        }),
    remove: delProc.input(z.string())
        .mutation(async ({ ctx, input }) => {
            return sysMenuService(ctx).remove(input)
        }),
    batchDelete: delProc.input(z.array(z.string()))
        .mutation(async ({ ctx, input }) => {
            return sysMenuService(ctx).batchRemove(input)
        }),
    update: editProc.input(SysMenuUpdateSchema)
        .mutation(async ({ ctx, input }) => {
            return sysMenuService(ctx).updateById(input.id, input)
        }),
    getOne: listProc.input(SysMenuQuerySchema)
        .query(async ({ ctx, input }) => {
            return sysMenuService(ctx).getOne(input)
        }),
    getById: listProc.input(z.string())
        .query(async ({ ctx, input }) => {
            return sysMenuService(ctx).getById(input)
        }),
    list: listProc.input(SysMenuQuerySchema)
        .query(async ({ ctx, input }) => {
            return sysMenuService(ctx).list(input)
        }),
    /**
     * 导出菜单多语言字典（不分页、全量）：
     * 只含目录（type=0）与菜单（type=1），返回 `{ menu: { key: 名称 } }` 嵌套对象。
     * 权限沿用列表权限 `system:menu:list`。
     */
    i18nDictionary: listProc
        .query(async ({ ctx }) => {
            return sysMenuService(ctx).i18nDictionary()
        }),
    page: listProc.input(SysMenuPageQuerySchema)
        .query(async ({ ctx, input }) => {
            return sysMenuService(ctx).page(input)
        })
})
