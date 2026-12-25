import { queryCollectionSearchSections } from '@nuxt/content/server'
import { setHeader } from 'h3'

/**
 * 构建期预渲染默认系统文档的搜索索引。
 * 搜索弹窗打开时才由客户端加载，不进入每个文档页的 SSR payload。
 */
export default defineEventHandler(async (event) => {
    const sections = await queryCollectionSearchSections(event, 'content', {
        // Markdown 中 Shiki 注入的 style 节点不属于正文；搜索时排除它，避免结果片段混入 CSS。
        ignoredTags: ['style']
    })

    setHeader(event, 'content-type', 'application/json; charset=utf-8')
    return sections
})
