import { storeToRefs } from 'pinia'
import type { RbacMenu } from '#admin/shared/auth'
import { useRbacProfileStore } from '#admin/app/stores/rbacProfile'
import { localizeMenus } from '#admin/app/utils/navigation'

/**
 * 本地化后的当前用户菜单树。
 *
 * 侧边栏、顶部菜单、移动抽屉、面包屑、标签页统一读这里，菜单名随语言切换更新：
 * - 菜单配置了 `i18nKey` 且词条存在 → 显示翻译；
 * - 未配置或词条缺失 → 回退菜单的原始 `name`。
 *
 * 响应式：nuxt-i18n-micro 把当前语言存在 `useState('i18n-locale')` 里，
 * `$ts` 内部读取它；这里显式读一次 `localeState` 以保证语言切换时 computed 重算。
 */
export function useLocalizedMenus() {
    const { profile } = storeToRefs(useRbacProfileStore())
    const i18n = useI18n()
    const localeState = useState<string | null>('i18n-locale', () => null)

    return computed<RbacMenu[]>(() => {
        void localeState.value
        return localizeMenus(profile.value?.menus ?? [], i18n.$ts)
    })
}
