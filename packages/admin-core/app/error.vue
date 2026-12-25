<script setup lang="ts">
const props = defineProps<{
  error: {
    statusCode?: number
    statusMessage?: string
    message?: string
  }
}>()

useSeoMeta({
  title: () => `${props.error.statusCode || 500} - ${props.error.statusMessage || 'Error'}`,
  robots: 'noindex, nofollow'
})

function goHome() {
  clearError({ redirect: '/' })
}
</script>

<template>
  <UApp>
    <main class="flex min-h-screen items-center justify-center bg-default p-6 text-default">
      <div class="w-full max-w-md text-center">
        <p class="text-6xl font-bold text-highlighted">
          {{ error.statusCode || 500 }}
        </p>
        <h1 class="mt-3 text-xl font-semibold">
          {{ error.statusMessage || '页面不存在' }}
        </h1>
        <p class="mt-2 text-sm text-muted">
          {{ error.message || '请求的页面不存在或已移动。' }}
        </p>
        <UButton class="mt-6" @click="goHome">
          返回首页
        </UButton>
      </div>
    </main>
  </UApp>
</template>
