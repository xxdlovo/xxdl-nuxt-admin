import type { RbacMenu } from '#admin/shared/auth'
import type { DropdownMenuItem, NavigationMenuItem } from '@nuxt/ui'

export type NavigationMeta = {
  title?: string
  icon?: string | null
}

export function normalizeNavigationIcon(icon?: string | null) {
  const normalizedIcon = icon?.trim()

  if (!normalizedIcon) {
    return undefined
  }

  if (normalizedIcon.startsWith('i-') && !normalizedIcon.includes(':')) {
    return normalizedIcon
  }

  const iconifyMatch = normalizedIcon.match(/^(?:i-)?([\w-]+):([\w-]+)$/)
  if (iconifyMatch) {
    return `i-${iconifyMatch[1]}-${iconifyMatch[2]}`
  }

  return normalizedIcon
}

export function normalizeMenuIcon(icon?: string | null) {
    return normalizeNavigationIcon(icon) || 'i-lucide-circle'
}

/**
 * 菜单显示名：有 i18nKey 且翻译命中时用翻译，否则回退 menu.name。
 *
 * 两层查找：
 * 1. 先查 `i18nKey` 本身（如 `menu.system.user`）；
 * 2. 查不到（或该路径在 locales 里是对象，`$ts` 会返回 `'[object Object]'`）再查
 *    `${i18nKey}.title` —— 目录/菜单自身词条与子级 key 前缀冲突时，导出/维护约定
 *    把自身标题放在 `.title` 下。
 *
 * nuxt-i18n-micro 的 `$ts` 未命中时会返回 key 本身（或空串），这里显式判断并回退，
 * 避免界面上出现 `menu.xxx` 这种裸 key 或 `[object Object]`。
 */
export function localizeMenuName(
    menu: { name: string, i18nKey?: string | null },
    t: (key: string) => string
) {
    const key = menu.i18nKey?.trim()
    if (!key) {
        return menu.name
    }

    for (const candidate of [key, `${key}.title`]) {
        let translated: string | undefined

        try {
            translated = t(candidate)
        } catch {
            continue
        }

        if (typeof translated === 'string' && translated && translated !== candidate && translated !== '[object Object]') {
            return translated
        }
    }

    return menu.name
}

/** 递归本地化菜单树（不修改原对象）。 */
export function localizeMenus(menus: RbacMenu[], t: (key: string) => string): RbacMenu[] {
    return menus.map(menu => ({
        ...menu,
        name: localizeMenuName(menu, t),
        children: localizeMenus(menu.children ?? [], t)
    }))
}

export function isRenderableMenu(menu: RbacMenu) {
  return menu.type !== 2
}

export function isClickableMenu(menu: RbacMenu) {
  return menu.type !== 0 && Boolean(menu.path || menu.externalLink)
}

function menuTarget(menu: RbacMenu) {
  const externalLink = menu.externalLink?.trim()

  if (externalLink) {
    return {
      to: externalLink,
      target: '_blank',
      external: true
    }
  }

  if (!menu.path) {
    return { to: undefined, target: undefined, external: false }
  }

  const query = menu.routeQuery?.trim().replace(/^\?/, '')

  return {
    to: query ? `${menu.path}?${query}` : menu.path,
    target: undefined,
    external: false
  }
}

export function findMenuByPath(menus: RbacMenu[], path: string): RbacMenu | null {
  for (const menu of menus) {
    if (menu.path === path) {
      return menu
    }

    const child = findMenuByPath(menu.children, path)
    if (child) {
      return child
    }
  }

  return null
}

export function findMenuTrail(menus: RbacMenu[], path: string): RbacMenu[] | null {
  for (const menu of menus) {
    if (menu.path === path) {
      return [menu]
    }

    const childTrail = findMenuTrail(menu.children, path)
    if (childTrail) {
      return [menu, ...childTrail]
    }
  }

  return null
}

export function getRenderableMenus(menus: RbacMenu[]) {
  return menus.filter(isRenderableMenu)
}

export function findFirstPath(menu?: RbacMenu | null): string | undefined {
  if (!menu) {
    return undefined
  }

  if (isClickableMenu(menu)) {
    return menu.path || undefined
  }

  for (const child of getRenderableMenus(menu.children)) {
    const path = findFirstPath(child)
    if (path) {
      return path
    }
  }

  return undefined
}

export function resolveActiveTrail(menus: RbacMenu[], path: string) {
  const trail = findMenuTrail(menus, path)
  if (trail) {
    return trail
  }

  const first = getRenderableMenus(menus)[0]
  return first ? [first] : []
}

export function toNavigationItem(menu: RbacMenu, onSelect?: (menu: RbacMenu) => void): NavigationMenuItem {
  const children = getRenderableMenus(menu.children).map(child => toNavigationItem(child, onSelect))
  const clickable = isClickableMenu(menu)
  const target = menuTarget(menu)
  const item: NavigationMenuItem = {
    label: menu.name,
    icon: normalizeMenuIcon(menu.icon),
    to: clickable ? target.to : undefined,
    target: target.target,
    external: target.external,
    exact: clickable,
    children: children.length > 0 ? children : undefined
  }

  if (onSelect) {
    item.onSelect = () => onSelect(menu)
  }

  return item
}

export function toNavigationItems(menus: RbacMenu[], onSelect?: (menu: RbacMenu) => void) {
  return getRenderableMenus(menus).map(menu => toNavigationItem(menu, onSelect))
}

export function toDropdownMenuItem(menu: RbacMenu, onSelect?: (menu: RbacMenu) => void): DropdownMenuItem {
  const children = getRenderableMenus(menu.children).map(child => toDropdownMenuItem(child, onSelect))
  const clickable = isClickableMenu(menu)
  const target = menuTarget(menu)
  const item: DropdownMenuItem = {
    label: menu.name,
    icon: normalizeMenuIcon(menu.icon),
    to: clickable ? target.to : undefined,
    target: target.target,
    external: target.external,
    exact: clickable,
    children: children.length > 0 ? children : undefined
  }

  if (onSelect && clickable) {
    item.onSelect = () => onSelect(menu)
  }

  return item
}

export function toDropdownMenuItems(menus: RbacMenu[], onSelect?: (menu: RbacMenu) => void) {
  return getRenderableMenus(menus).map(menu => toDropdownMenuItem(menu, onSelect))
}

export function resolveNavigationMeta(
    menus: RbacMenu[],
    path: string,
    meta: NavigationMeta = {},
    fallbackTitle = path
) {
    const menu = findMenuByPath(menus, path)

    return {
        // 菜单名优先：调用方传入的菜单已是本地化结果，页面 definePageMeta 的中文标题
        // 只作为「不在菜单里的页面」的兜底。
        title: menu?.name || meta.title || fallbackTitle,
        icon: normalizeNavigationIcon(menu?.icon)
    }
}
