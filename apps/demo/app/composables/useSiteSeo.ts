import { computed, toValue, type MaybeRefOrGetter } from 'vue'

export type SiteSeoJsonLd = Record<string, unknown> | Record<string, unknown>[]

export type SiteSeoContext = {
  canonicalUrl: string
  siteUrl: string
  imageUrl: string
}

export type SiteSeoOptions = {
  title: MaybeRefOrGetter<string>
  description?: MaybeRefOrGetter<string | null | undefined>
  type?: MaybeRefOrGetter<'website' | 'article' | undefined>
  image?: MaybeRefOrGetter<string | null | undefined>
  path?: MaybeRefOrGetter<string | null | undefined>
  modifiedTime?: MaybeRefOrGetter<string | number | null | undefined>
  robots?: MaybeRefOrGetter<string | null | undefined>
  locale?: MaybeRefOrGetter<string | null | undefined>
  titleTemplate?: string | ((title?: string) => string)
  jsonLd?: MaybeRefOrGetter<SiteSeoJsonLd | null | undefined> | ((context: SiteSeoContext) => SiteSeoJsonLd | null | undefined)
}

function normalizePath(path: string) {
  const withoutQuery = path.split('?')[0]?.split('#')[0] || '/'
  const normalized = withoutQuery.replace(/^\/+|\/+$/g, '')
  return normalized ? `/${normalized}` : '/'
}

function normalizeDate(value: string | number | null | undefined) {
  if (!value) {
    return undefined
  }
  const date = new Date(value)
  return Number.isNaN(date.getTime()) ? undefined : date.toISOString()
}

/**
 * 站点统一 SEO head：
 * - title / description / canonical
 * - Open Graph / Twitter Card
 * - 可选 JSON-LD 结构化数据
 * - 文档页 modifiedTime 输出为 article:modified_time
 */
export function useSiteSeo(options: SiteSeoOptions) {
  const route = useRoute()
  const config = useRuntimeConfig()

  const siteUrl = computed(() => {
    const publicConfig = config.public as { siteUrl?: string } | undefined
    return String(publicConfig?.siteUrl || 'http://localhost:3001').replace(/\/+$/, '')
  })

  const canonicalPath = computed(() => normalizePath(toValue(options.path) ?? route.path))
  const canonicalUrl = computed(() => `${siteUrl.value}${canonicalPath.value}`)

  const imageUrl = computed(() => {
    const raw = toValue(options.image) || '/images/dashboard.png'
    if (/^https?:\/\//.test(raw)) {
      return raw
    }
    return `${siteUrl.value}${raw.startsWith('/') ? raw : `/${raw}`}`
  })

  const title = computed(() => toValue(options.title) || 'NuxtAdmin')
  const description = computed(() => toValue(options.description) || '')
  const type = computed<'website' | 'article'>(() => toValue(options.type) === 'article' ? 'article' : 'website')
  const robots = computed(() => toValue(options.robots) || 'index, follow')
  const locale = computed(() => toValue(options.locale))
  const modifiedTime = computed(() => normalizeDate(toValue(options.modifiedTime)))

  const resolveJsonLd = () => {
    const source = options.jsonLd
    if (!source) {
      return undefined
    }
    if (typeof source === 'function') {
      return (source as (context: SiteSeoContext) => SiteSeoJsonLd | null | undefined)({
        canonicalUrl: canonicalUrl.value,
        siteUrl: siteUrl.value,
        imageUrl: imageUrl.value
      })
    }
    return toValue(source)
  }

  const jsonLdText = computed(() => {
    const payload = resolveJsonLd()
    if (!payload) {
      return ''
    }
    return JSON.stringify(payload).replace(/</g, '\\u003c')
  })

  useSeoMeta({
    title,
    description,
    ogTitle: title,
    ogDescription: description,
    ogImage: imageUrl,
    ogUrl: canonicalUrl,
    ogType: type,
    ogSiteName: 'NuxtAdmin',
    twitterCard: 'summary_large_image',
    twitterTitle: title,
    twitterDescription: description,
    twitterImage: imageUrl,
    robots,
    ogLocale: locale,
    articleModifiedTime: modifiedTime
  })

  useHead({
    ...(options.titleTemplate ? { titleTemplate: options.titleTemplate } : {}),
    link: [
      { rel: 'canonical', href: canonicalUrl }
    ],
    script: computed(() => {
      if (!jsonLdText.value) {
        return []
      }
      return [
        {
          type: 'application/ld+json',
          key: 'site-seo-json-ld',
          innerHTML: jsonLdText.value
        }
      ]
    })
  })

  return {
    siteUrl,
    canonicalUrl,
    imageUrl
  }
}
