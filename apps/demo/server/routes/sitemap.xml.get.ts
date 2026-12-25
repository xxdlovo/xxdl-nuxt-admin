import { queryCollection } from '@nuxt/content/server'
import { setHeader } from 'h3'

type SitemapDoc = {
    path?: string
    title?: string
}

function escapeXml(value: string) {
    return value
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&apos;')
}

function isNavigationPath(path?: string) {
    return Boolean(path && (path.includes('/.navigation') || path.endsWith('.navigation')))
}

/**
 * 构建期预渲染 sitemap.xml：
 * 公开落地页 + 默认系统文档 + moduleA 业务文档。
 */
export default defineEventHandler(async (event) => {
    const config = useRuntimeConfig(event) as { public?: { siteUrl?: string } }
    const siteUrl = String(config.public?.siteUrl || 'http://localhost:3001').replace(/\/+$/, '')

    const [mainDocs, moduleADocs] = await Promise.all([
        queryCollection(event, 'content').where('path', 'NOT LIKE', '%/.navigation').select('path', 'title').all(),
        queryCollection(event, 'moduleA').where('path', 'NOT LIKE', '%/.navigation').select('path', 'title').all()
    ])

    const entries = new Map<string, string>()
    entries.set(`${siteUrl}/`, 'NuxtAdmin')

    for (const doc of mainDocs as SitemapDoc[]) {
        if (isNavigationPath(doc.path) || !doc.path || doc.path === '/') {
            continue
        }
        const route = `/docs/main${doc.path.startsWith('/') ? doc.path : `/${doc.path}`}`
        entries.set(`${siteUrl}${route}`, doc.title || '')
    }

    for (const doc of moduleADocs as SitemapDoc[]) {
        if (isNavigationPath(doc.path) || !doc.path) {
            continue
        }
        const route = doc.path === '/' ? '/docs/module-a' : `/docs/module-a${doc.path.startsWith('/') ? doc.path : `/${doc.path}`}`
        entries.set(`${siteUrl}${route}`, doc.title || '')
    }

    const urls = [...entries.entries()]
        .sort(([a], [b]) => a.localeCompare(b))
        .map(([loc]) => `  <url><loc>${escapeXml(loc)}</loc></url>`)
        .join('\n')

    setHeader(event, 'content-type', 'application/xml; charset=utf-8')

    return `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${urls}
</urlset>
`
})
