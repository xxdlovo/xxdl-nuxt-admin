import { setHeader } from 'h3'

/**
 * 动态生成 robots.txt（构建期预渲染为静态文件）。
 * 公开站允许抓取；后台、登录/注册、API 与 raw 原文不参与搜索索引。
 */
export default defineEventHandler((event) => {
    const config = useRuntimeConfig(event) as { public?: { siteUrl?: string } }
    const siteUrl = String(config.public?.siteUrl || 'http://localhost:3001').replace(/\/+$/, '')

    setHeader(event, 'content-type', 'text/plain; charset=utf-8')

    return [
        'User-agent: *',
        'Allow: /',
        'Disallow: /system/',
        'Disallow: /login',
        'Disallow: /register',
        'Disallow: /api/',
        'Disallow: /raw/',
        'Disallow: /search-index/',
        '',
        `Sitemap: ${siteUrl}/sitemap.xml`
    ].join('\n')
})
