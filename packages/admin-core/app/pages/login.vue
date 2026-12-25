<script setup lang="ts">
import {afterUserLogin} from "#admin/app/utils/common";
import { systemCaptchaEnum, systemOtherLoginEnum } from '#admin/shared/constants/business'
import type { SysOauthEnabledPlatformDTO } from '#admin/shared/system/oauthConfig'
import BaseIcon from '#admin/app/components/base/BaseIcon.vue'
definePageMeta({
  layout: false
})
useSeoMeta({
  robots: 'noindex, nofollow'
})
const route = useRoute()
const toast = useToast()
const { $ts } = useI18n()
const { $trpc } = useNuxtApp()
const { fetch: fetchUserSession, loggedIn } = useUserSession()
const { getConfigValue } = useConfig()
const colorMode = useColorMode()
type LoginForm = {
  username: string
  password: string
}

const loginRememberStorageKey = 'xxdl-login-remembered-account'

const runtimeConfig = useRuntimeConfig()

/**
 * 演示模式标记。
 *
 * 只在 `NUXT_DEMO_MODE=true` 时预填演示账号、展示"演示账号"快捷按钮。
 * 正式部署（默认）保持空表单 —— 否则任何人装了这个包，登录页都会
 * 默认填好一组公开的默认凭据，等于把门虚掩上。
 */
const demoMode = runtimeConfig.public.demoMode === true

const defaultLoginForm: LoginForm = demoMode
  ? { username: 'admin', password: 'adminadmin' }
  : { username: '', password: '' }

const localeCookie = useCookie<string>('i18n_locale', {
  sameSite: 'lax',
  path: '/',
  // 登录页与全局语言切换器共用同一个长期 Cookie，刷新或重启开发服务后仍保留语言。
  maxAge: 60 * 60 * 24 * 365
})
const loading = ref(false)
const showPassword = ref(false)
const rememberMe = ref(false)
// 图形验证码：由 system_captcha_enabled 控制；关闭时不渲染、不校验。
const captchaEnabled = ref(false)
const captchaCode = ref('')
const captchaUrl = ref('')
const captchaError = ref(false)
// 其他登录配置缺失时默认展示，确保历史部署尚未新增配置项时登录页功能不受影响。
const otherLoginEnabled = ref(true)
// 已启用的第三方登录方式，完全由 sys_oauth_config 表决定（图标/名称都取自配置）
const oauthPlatforms = ref<SysOauthEnabledPlatformDTO[]>([])
const form = reactive<LoginForm>({
  ...defaultLoginForm
})

const currentLocale = computed(() => localeCookie.value === 'zh' ? 'zh' : 'en')
const loginText = computed(() => {
  // Touch the cookie so this local view refreshes immediately after BaseSwitchLocal updates it.
  const locale = currentLocale.value
  const isZh = locale === 'zh'

  return {
    title:$ts('system.title'),
    aria: $ts('page.login.pwdLogin.title'),
    passwordLogin: $ts('page.login.pwdLogin.title'),
    username: $ts('page.login.common.userNamePlaceholder'),
    password: $ts('page.login.common.passwordPlaceholder'),
    rememberMe: $ts('page.login.pwdLogin.rememberMe'),
    forgetPassword: $ts('page.login.pwdLogin.forgetPassword'),
    confirm: $ts('page.login.common.confirm'),
    verificationLogin: $ts('page.login.codeLogin.title'),
    register: $ts('page.login.pwdLogin.register'),
    otherAccount: $ts('page.login.pwdLogin.otherAccountLogin'),
    loginSuccess: $ts('page.login.common.loginSuccess'),
    superAdmin: $ts('page.login.pwdLogin.superAdmin'),
    admin: $ts('page.login.pwdLogin.admin'),
    user: $ts('page.login.pwdLogin.user'),
    missingCredentials: isZh ? '请输入用户名和密码' : 'Please enter username and password',
    sessionNotReady: isZh
      ? '登录成功，但登录会话未生效，请检查 Cookie 或 HTTPS 配置'
      : 'Login succeeded, but the session was not established. Check the Cookie or HTTPS configuration.',
    showPassword: isZh ? '显示密码' : 'Show password',
    hidePassword: isZh ? '隐藏密码' : 'Hide password',
    captchaPlaceholder: $ts('page.login.common.captchaPlaceholder'),
    captchaRefresh: $ts('page.login.common.captchaRefresh'),
    captchaLoadFailed: $ts('page.login.common.captchaLoadFailed'),
    captchaRequired: isZh ? '请输入图形验证码' : 'Please enter the captcha',
    switchToLight: `${$ts('common.switch')} ${$ts('theme.themeSchema.light')}`,
    switchToDark: `${$ts('common.switch')} ${$ts('theme.themeSchema.dark')}`
  }
})
// 演示账号快捷入口：非演示模式返回空数组，模板里对应区域不渲染。
const demoAccounts = computed(() => demoMode
  ? [
      { label: loginText.value.superAdmin, username: 'admin', password: 'adminadmin' },
      { label: loginText.value.admin, username: 'admin', password: 'adminadmin' },
      { label: loginText.value.user, username: 'admin', password: 'adminadmin' }
    ]
  : [])
const isDarkMode = computed(() => colorMode.value === 'dark')
const themeToggleIcon = computed(() => isDarkMode.value ? 'i-lucide-sun' : 'i-lucide-moon')
const themeToggleLabel = computed(() => isDarkMode.value ? loginText.value.switchToLight : loginText.value.switchToDark)
const topShapeStyle = computed(() => ({ opacity: isDarkMode.value ? 0.44 : 0.94 }))
const bottomShapeStyle = computed(() => ({ opacity: isDarkMode.value ? 0.38 : 0.94 }))

/**
 * “记住我”的凭据由服务端写入 HttpOnly + AES-GCM Cookie，
 * 前端只能通过同源接口读取，避免把密码明文放进 localStorage。
 *
 * localStorage 仅保留旧版本的用户名作为降级，不再保存密码。
 */
type RememberedLogin = {
  username: string
  password: string
}

async function readRememberedLogin(): Promise<RememberedLogin | null> {
  if (!import.meta.client) {
    return null
  }

  try {
    const remembered = await $fetch<RememberedLogin | null>('/api/auth/remembered-login')
    if (remembered?.username && remembered.password) {
      return remembered
    }
  } catch {
    // 接口不可用时继续尝试旧版本用户名，保证登录页仍可使用。
  }

  const rawValue = window.localStorage.getItem(loginRememberStorageKey)
  if (!rawValue) {
    return null
  }

  try {
    const value = JSON.parse(rawValue) as { username?: unknown }
    if (typeof value.username === 'string' && value.username.trim()) {
      // 旧版本可能带着 password；读到后立即重写为只含用户名。
      window.localStorage.setItem(loginRememberStorageKey, JSON.stringify({
        username: value.username
      }))
      return { username: value.username, password: '' }
    }
  } catch {
    // Ignore malformed persisted state and fall back to the empty form.
  }

  return null
}

async function clearRememberedLogin() {
  if (!import.meta.client) {
    return
  }

  window.localStorage.removeItem(loginRememberStorageKey)

  try {
    await $fetch('/api/auth/remembered-login', { method: 'DELETE' })
  } catch {
    // Cookie 清除失败不阻断取消勾选；下次登录仍会覆盖。
  }
}

function toggleColorMode() {
  const nextMode = isDarkMode.value ? 'light' : 'dark'

  colorMode.preference = nextMode
  window.localStorage.setItem('nuxt-ui-color-mode', nextMode)
}

function fillDemoAccount(account: { username: string, password: string }) {
  form.username = account.username
  form.password = account.password
}

/** 刷新验证码：换 URL 触发浏览器重新请求 /api/captcha，并清空上一次输入。 */
function refreshCaptcha() {
  captchaError.value = false
  captchaCode.value = ''
  captchaUrl.value = `/api/captcha?t=${Date.now()}`
}

/**
 * 发起第三方 OAuth 登录。
 *
 * `/auth/{platform}` 是 server/routes 下的服务端接口，不是 Nuxt 页面路由。
 * 如果把它传给 Nuxt UI 的链接能力（例如 `to`、`href` 或内部的 NuxtLink），
 * 点击时可能会先交给 Vue Router 处理，于是出现
 * `No match found for location with path "/auth/github"`。
 *
 * 使用 `window.location.assign` 明确执行浏览器整页导航，绕过客户端路由，
 * 让请求直接进入 Nitro 的 OAuth handler，再由服务端跳转到 GitHub。
 */
function startOAuthLogin(platform: string) {
  if (!import.meta.client) {
    return
  }

  const normalizedPlatform = platform.trim().toLowerCase()
  if (!normalizedPlatform) {
    return
  }

  window.location.assign(`/auth/${encodeURIComponent(normalizedPlatform)}`)
}

onMounted(async () => {
  // 被管理员强退 / 会话过期时，tRPC 客户端会带 reason 跳回登录页；
  // 这里给出明确警告，并清掉 query 避免刷新后重复提示。
  const authNotice = route.query.reason
  if (authNotice === 'kicked' || authNotice === 'expired') {
    toast.add({
      title: $ts(authNotice === 'kicked' ? 'auth.sessionKicked' : 'auth.sessionExpired'),
      color: 'warning'
    })

    const nextQuery = { ...route.query }
    delete nextQuery.reason
    await navigateTo({ path: route.path, query: nextQuery }, { replace: true })
  }

  const rememberedLogin = await readRememberedLogin()

  if (rememberedLogin) {
    form.username = rememberedLogin.username
    form.password = rememberedLogin.password
    rememberMe.value = Boolean(rememberedLogin.password)
  }

  // 验证码开关：配置缺失时按关闭处理，避免未执行迁移的环境被锁在登录页。
  try {
    const value = await getConfigValue(systemCaptchaEnum.key, false)
    captchaEnabled.value = value === systemCaptchaEnum.enabled
    if (captchaEnabled.value) {
      refreshCaptcha()
    }
  } catch {
    captchaEnabled.value = false
  }

  // 验证码登录和演示账号属于同一组“其他登录”入口，统一由系统配置控制。
  // 配置服务返回字符串；未创建该配置项时 getConfigValue 会返回传入的布尔默认值 true。
  try {
    const value = await getConfigValue(systemOtherLoginEnum.key, true)
    otherLoginEnabled.value = value === true || value === systemOtherLoginEnum.enabled
  } catch {
    // 配置接口暂时不可用时保留 true，避免网络波动把验证码和其他账号入口错误隐藏。
    otherLoginEnabled.value = true
  }

  // 第三方登录方式从 sys_oauth_config 动态获取：表里新增/启用一行，登录页就多一个入口，
  // 无需改前端代码。接口异常时降级为空数组，不影响账号密码登录。
  try {
    oauthPlatforms.value = await $trpc.sysOauthConfig.enabledPlatforms.query()
  } catch {
    oauthPlatforms.value = []
  }

  // OAuth 回调失败时会带 oauthError 回到登录页，这里提示后清理 query，
  // 避免用户刷新页面重复弹提示。
  const oauthError = route.query.oauthError
  if (typeof oauthError === 'string' && oauthError) {
    toast.add({
      title: $ts(oauthError),
      color: 'error'
    })
    await navigateTo({ path: route.path, query: {} }, { replace: true })
  }
})

watch(rememberMe, (checked) => {
  if (checked || !import.meta.client) {
    return
  }

  void clearRememberedLogin()
})

async function handleLogin() {
  if (!form.username || !form.password) {
    toast.add({
      title: loginText.value.missingCredentials,
      color: 'warning'
    })
    return
  }

  if (captchaEnabled.value && !captchaCode.value.trim()) {
    toast.add({
      title: loginText.value.captchaRequired,
      color: 'warning'
    })
    return
  }

  loading.value = true
  try {
    await $trpc.auth.login.mutate({
      username: form.username,
      password: form.password,
      captchaCode: captchaEnabled.value ? captchaCode.value.trim() : undefined,
      rememberMe: rememberMe.value
    })
    await fetchUserSession()

    // 登录接口返回成功只代表账号密码校验通过；真正决定能否访问受保护页面的是 session Cookie。
    // 如果浏览器因 Secure Cookie、反向代理或域名配置问题没有保存该 Cookie，
    // 此时继续跳转只会被全局鉴权中间件重新带回 /login?redirect=...，形成“登录成功但不跳转”。
    // 先校验 loggedIn，给出明确提示并停止跳转，避免向用户展示误导性的登录成功流程。
    if (!loggedIn.value) {
      toast.add({
        title: loginText.value.sessionNotReady,
        color: 'warning'
      })
      return
    }

    toast.add({
      title: loginText.value.loginSuccess,
      color: 'success'
    })
    await afterUserLogin(form.username)
    await navigateTo(typeof route.query.redirect === 'string' ? route.query.redirect : '/system/home')
  } catch (error) {
    // 服务端校验后验证码 Cookie 已被消费；无论失败原因都需要换一张，避免重复提交旧答案。
    if (captchaEnabled.value) {
      refreshCaptcha()
    }
    throw error
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <main class="login-page relative min-h-screen overflow-hidden text-default">
    <div class="login-shape login-shape-top pointer-events-none absolute transition-opacity duration-200" :style="topShapeStyle" />
    <div class="login-shape login-shape-bottom pointer-events-none absolute transition-opacity duration-200" :style="bottomShapeStyle" />

    <section
        class="relative z-[1] flex min-h-screen items-center justify-center p-8 max-sm:items-start max-sm:px-4 max-sm:pt-20 max-sm:pb-10"
        :aria-label="loginText.aria"
    >
      <div class="login-card relative w-[min(100%,360px)] rounded-lg px-5 pt-4 pb-[1.15rem] backdrop-blur-[14px] max-sm:w-[min(100%,22rem)]">
        <div class="absolute top-3 right-3 flex items-center gap-0.5">
          <UButton
              type="button"
              :icon="themeToggleIcon"
              color="neutral"
              variant="ghost"
              :aria-label="themeToggleLabel"
              @click="toggleColorMode"
          />
          <BaseSwitchLocal />
        </div>

        <div class="flex min-h-[4.75rem] items-center justify-center gap-3.5 pr-8">
          <div class="login-logo flex size-12 items-center justify-center overflow-hidden rounded-xl">
            <img src="/favicon.ico" alt="" class="block size-[2.35rem] object-contain">
          </div>
          <h1 class="text-[1.45rem] leading-tight font-semibold text-primary">{{ loginText.title }}</h1>
        </div>

        <div class="mb-[1.1rem] text-[0.95rem] font-medium text-primary">
          <p>{{ loginText.passwordLogin }}</p>
        </div>

        <form class="grid gap-4" @submit.prevent="handleLogin">
          <UInput
              v-model="form.username"
              icon="i-lucide-user"
              autocomplete="username"
              :placeholder="loginText.username"
              size="lg"
              variant="outline"
              class="w-full"
          />

          <UInput
              v-model="form.password"
              icon="i-lucide-lock"
              :type="showPassword ? 'text' : 'password'"
              autocomplete="current-password"
              :placeholder="loginText.password"
              size="lg"
              variant="outline"
              class="w-full"
          >
            <template #trailing>
              <UButton
                  type="button"
                  :icon="showPassword ? 'i-lucide-eye-off' : 'i-lucide-eye'"
                  color="neutral"
                  variant="ghost"
                  size="xs"
                  square
                  :aria-label="showPassword ? loginText.hidePassword : loginText.showPassword"
                  @click="showPassword = !showPassword"
              />
            </template>
          </UInput>

          <div v-if="captchaEnabled" class="flex items-center gap-2">
            <UInput
                v-model="captchaCode"
                icon="i-lucide-shield-check"
                autocomplete="off"
                :placeholder="loginText.captchaPlaceholder"
                size="lg"
                variant="outline"
                class="min-w-0 flex-1"
                @keyup.enter="handleLogin"
            />
            <button
                type="button"
                class="h-10 w-[120px] shrink-0 overflow-hidden rounded-md border border-gray-200 bg-gray-50 transition hover:border-primary dark:border-gray-700 dark:bg-gray-900"
                :aria-label="loginText.captchaRefresh"
                :title="loginText.captchaRefresh"
                @click="refreshCaptcha"
            >
              <img
                  v-if="!captchaError"
                  :src="captchaUrl"
                  alt=""
                  class="h-full w-full object-cover"
                  @error="captchaError = true"
              >
              <span v-else class="flex h-full w-full items-center justify-center text-muted">
                <UIcon name="i-lucide-refresh-cw" class="size-4" />
              </span>
            </button>
          </div>

          <div class="flex min-h-8 items-center justify-between gap-4 text-[0.8rem]">
            <UCheckbox v-model="rememberMe" :label="loginText.rememberMe" />
            <UButton type="button" variant="link" color="neutral" size="sm" class="px-0">
              {{ loginText.forgetPassword }}
            </UButton>
          </div>

          <UButton
              type="submit"
              block
              :loading="loading"
              size="lg"
              class="min-h-[2.55rem] rounded-full font-semibold"
          >
            {{ loginText.confirm }}
          </UButton>

          <div
              class="grid gap-2.5 max-sm:grid-cols-1"
              :class="otherLoginEnabled ? 'grid-cols-2' : 'grid-cols-1'"
          >
            <!-- 与其他账号入口共用开关，关闭后不渲染尚未启用的验证码登录入口。 -->
            <UButton v-if="otherLoginEnabled" type="button" color="neutral" variant="outline" block disabled>
              {{ loginText.verificationLogin }}
            </UButton>
            <UButton to="/register" color="neutral" variant="outline" block>
              {{ loginText.register }}
            </UButton>
          </div>
        </form>

        <!-- 配置关闭时，分隔线和演示账号必须一并隐藏，避免留下无意义的登录区域。 -->
        <template v-if="otherLoginEnabled">
          <div class="login-divider my-[1.05rem] mb-3 flex items-center gap-3 text-[0.78rem] whitespace-nowrap text-muted">
            <span>{{ loginText.otherAccount }}</span>
          </div>

          <div v-if="demoAccounts.length" class="flex flex-wrap justify-center gap-2.5">
            <UButton
                v-for="account in demoAccounts"
                :key="account.label"
                type="button"
                size="sm"
                disabled
                class="min-w-[4.25rem] rounded-none font-semibold"
                @click="fillDemoAccount(account)"
            >
              {{ account.label }}
            </UButton>
          </div>

          <!-- 第三方登录：入口完全由 sys_oauth_config 决定（启用一行即多一个按钮）。
               OAuth 地址属于服务端接口，点击后必须绕过 Vue Router 进行整页导航。
               platform 已在接口返回时归一化，点击函数仍会再次转小写，兼容历史数据。 -->
          <div v-if="oauthPlatforms.length" class="mt-3 flex flex-col gap-2.5">
            <!-- 图标可能是 Iconify 图标名，也可能是 http(s) 图片地址：
                 UButton 的 icon prop 只认图标名，所以统一交给 BaseIcon 渲染 -->
            <UButton
                v-for="item in oauthPlatforms"
                :key="item.platform"
                type="button"
                block
                color="neutral"
                variant="outline"
                :label="item.platformName"
                @click="startOAuthLogin(item.platform)"
            >
              <template #leading>
                <BaseIcon :name="item.icon || 'i-lucide-link'" />
              </template>
            </UButton>
          </div>
        </template>
      </div>
    </section>

    <div class="absolute bottom-3 left-1/2 z-[1] h-[0.28rem] w-8 -translate-x-1/2 rounded-full bg-[rgb(20_26_24_/_72%)]" />
  </main>
</template>

<style scoped>
.login-page {
  background:
      radial-gradient(circle at 50% 48%, color-mix(in srgb, var(--ui-primary) 10%, transparent) 0 10rem, transparent 22rem),
      color-mix(in srgb, var(--ui-primary) 14%, var(--ui-bg));
}

.login-card {
  border: 1px solid color-mix(in srgb, var(--ui-primary) 12%, var(--ui-border));
  background: color-mix(in srgb, var(--ui-bg) 94%, white);
  box-shadow: 0 24px 70px color-mix(in srgb, var(--ui-primary) 18%, transparent);
}

.login-logo {
  background: color-mix(in srgb, var(--ui-primary) 10%, var(--ui-bg));
  box-shadow: 0 12px 28px color-mix(in srgb, var(--ui-primary) 24%, transparent);
}

.login-divider::before,
.login-divider::after {
  content: '';
  height: 1px;
  flex: 1;
  background: var(--ui-border);
}

.login-shape {
  background: linear-gradient(
      135deg,
      color-mix(in srgb, var(--ui-primary) 92%, black),
      color-mix(in srgb, var(--ui-primary) 66%, white)
  );
}

.login-shape-top {
  top: -14rem;
  right: -12rem;
  width: min(52vw, 42rem);
  height: min(36vw, 26rem);
  border-bottom-left-radius: 62% 78%;
  border-bottom-right-radius: 42% 34%;
  transform: rotate(-6deg);
}

.login-shape-bottom {
  bottom: -11rem;
  left: -10rem;
  width: min(42vw, 34rem);
  height: min(42vw, 34rem);
  border-top-left-radius: 38% 36%;
  border-top-right-radius: 58% 66%;
  border-bottom-right-radius: 34% 42%;
  transform: rotate(-12deg);
}

@media (max-width: 640px) {
  .login-shape-top {
    top: -8rem;
    right: -8rem;
    width: 20rem;
    height: 15rem;
  }

  .login-shape-bottom {
    bottom: -8rem;
    left: -8rem;
    width: 18rem;
    height: 18rem;
  }
}
</style>
