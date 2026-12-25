let startupReloading = false

/**
 * 检测到服务升级/重启时跳到服务端加载页或刷新当前页。
 * 当前没有后台轮询：仅在业务请求收到 503 system.upgrading 时触发一次。
 * 同一页面生命周期只触发一次，避免并发请求重复 reload。
 */
export function triggerStartupReload() {
    if (typeof window === 'undefined' || startupReloading) {
        return
    }
    startupReloading = true
    window.location.reload()
}
