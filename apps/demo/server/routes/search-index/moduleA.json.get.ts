import { queryCollectionSearchSections } from '@nuxt/content/server'
import { setHeader } from 'h3'

/**
 * 构建期预渲染 business moduleA 文档的搜索索引。
 */
export default defineEventHandler(async (event) => {
    const sections = await queryCollectionSearchSections(event, 'moduleA', {
        ignoredTags: ['style']
    })

    setHeader(event, 'content-type', 'application/json; charset=utf-8')
    return sections
})
