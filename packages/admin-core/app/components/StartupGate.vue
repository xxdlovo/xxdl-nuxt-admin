<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { triggerStartupReload } from '#admin/app/utils/startupGate'

/**
 * 已打开页面在服务重启/升级时的兜底遮罩。
 *
 * 服务端全新页面请求会直接拿到独立加载页；这里只处理「浏览器已打开后台页面，
 * 服务端随后重启/进入升级」的场景：轮询状态接口失败或返回未就绪时显示遮罩，
 * 恢复后刷新进入加载页或恢复当前页面。
 */
const runtimeConfig = useRuntimeConfig()
const appName = computed(() => {
  const publicConfig = runtimeConfig.public as { appName?: string } | undefined
  return String(publicConfig?.appName || '').trim()
})

const blocked = ref(false)
let timer: ReturnType<typeof setInterval> | null = null
let checking = false

async function checkStartup() {
  if (checking || typeof window === 'undefined' || document.visibilityState === 'hidden') {
    return
  }

  checking = true
  try {
    const response = await fetch('/api/system/startup/status', {
      credentials: 'same-origin',
      cache: 'no-store'
    })
    if (!response.ok) {
      blocked.value = true
      return
    }

    const data = await response.json().catch(() => null) as { ready?: boolean } | null
    if (data?.ready === true) {
      if (blocked.value) {
        triggerStartupReload()
        return
      }
      blocked.value = false
      return
    }

    // 服务端可达但尚未就绪（升级中）：刷新进入服务端加载页（含运维详情）。
    blocked.value = true
    triggerStartupReload()
  } catch {
    // 服务重启中不可达：先显示遮罩，继续轮询
    blocked.value = true
  } finally {
    checking = false
  }
}

function handleVisibilityChange() {
  if (document.visibilityState === 'visible') {
    void checkStartup()
  }
}

function handleFocus() {
  void checkStartup()
}

function handleOnline() {
  void checkStartup()
}

onMounted(() => {
  void checkStartup()
  timer = setInterval(() => {
    void checkStartup()
  }, 10_000)
  window.addEventListener('focus', handleFocus)
  window.addEventListener('online', handleOnline)
  document.addEventListener('visibilitychange', handleVisibilityChange)
})

onBeforeUnmount(() => {
  if (timer) {
    clearInterval(timer)
    timer = null
  }
  window.removeEventListener('focus', handleFocus)
  window.removeEventListener('online', handleOnline)
  document.removeEventListener('visibilitychange', handleVisibilityChange)
})
</script>

<template>
  <div
    v-if="blocked"
    class="fixed inset-0 z-[9999] flex items-center justify-center overflow-hidden bg-[#f4f6fb] p-6 text-center dark:bg-[#070b16]"
    role="status"
    aria-live="polite"
  >
    <div class="pointer-events-none absolute inset-0" aria-hidden="true">
      <div class="absolute -left-32 -top-32 size-[420px] rounded-full bg-blue-500/10 blur-3xl" />
      <div class="absolute -bottom-40 -right-24 size-[380px] rounded-full bg-indigo-500/10 blur-3xl" />
    </div>

    <div class="relative w-full max-w-md rounded-3xl border border-gray-200/70 bg-white/80 p-9 shadow-[0_24px_60px_rgba(15,23,42,0.12)] backdrop-blur-xl dark:border-gray-800/70 dark:bg-gray-900/80 dark:shadow-[0_24px_60px_rgba(0,0,0,0.45)]">
      <div
        v-if="appName"
        class="mb-6 flex items-center justify-center gap-2 text-xs tracking-wide text-gray-500 dark:text-gray-400"
      >
        <span class="size-2 rounded-full bg-blue-600 shadow-[0_0_0_4px_rgba(37,99,235,0.12)] dark:bg-blue-400" />
        <span>{{ appName }}</span>
      </div>

      <div class="relative mx-auto mb-6 size-14">
        <div class="absolute inset-0 rounded-full border-4 border-gray-200 dark:border-gray-700" />
        <div class="absolute inset-0 animate-spin rounded-full border-4 border-transparent border-t-blue-600 border-r-blue-600 dark:border-t-blue-400 dark:border-r-blue-400" />
      </div>

      <h1 class="mb-3 text-[22px] font-semibold tracking-tight text-gray-900 dark:text-white">
        System Upgrade
      </h1>
      <p class="mb-4 text-[15px] leading-7 text-gray-700 dark:text-gray-300">
        System is upgrading, please wait for auto-refresh
      </p>
      <div class="mx-auto mb-4 h-[3px] w-44 overflow-hidden rounded-full bg-gray-200 dark:bg-gray-700">
        <div class="h-full w-2/5 animate-pulse rounded-full bg-blue-600 dark:bg-blue-400" />
      </div>
      <p class="text-[13px] leading-6 text-gray-500 dark:text-gray-400">
        The page will refresh automatically after the upgrade completes. Please keep this page open.
      </p>
    </div>
  </div>
</template>
