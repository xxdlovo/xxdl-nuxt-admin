import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs'
import { resolve } from 'node:path'
import { addTemplate, addTypeTemplate, defineNuxtModule, updateTemplates } from '@nuxt/kit'
import {
    deepMergeMessages,
    isPlainObject,
    type MessageTree
} from '../server/utils/serverI18nDictionary'

type LocaleSource = {
    /** 层根目录，用于报错与排序 */
    rootDir: string
    /** 该层的 <translationDir>/<locale>.json 绝对路径 */
    file: string
}

function readLocaleSources(layers: Array<{ rootDir: string }>, translationDir: string) {
    const byLocale = new Map<string, LocaleSource[]>()
    const seenFiles = new Set<string>()

    for (const layer of layers) {
        const dir = resolve(layer.rootDir, translationDir)
        if (!existsSync(dir) || !statSync(dir).isDirectory()) {
            continue
        }

        for (const entry of readdirSync(dir, { withFileTypes: true })) {
            if (!entry.isFile() || !entry.name.endsWith('.json')) {
                continue
            }

            const file = resolve(dir, entry.name)
            if (seenFiles.has(file)) {
                continue
            }
            seenFiles.add(file)

            const locale = entry.name.slice(0, -'.json'.length)
            const list = byLocale.get(locale) ?? []
            list.push({ rootDir: layer.rootDir, file })
            byLocale.set(locale, list)
        }
    }

    return byLocale
}

function loadMergedTranslations(sourcesByLocale: Map<string, LocaleSource[]>) {
    const translations: Record<string, MessageTree> = {}

    for (const [locale, sources] of [...sourcesByLocale.entries()].sort(([a], [b]) => a.localeCompare(b))) {
        let merged: MessageTree = {}

        for (const source of sources) {
            let parsed: unknown

            try {
                parsed = JSON.parse(readFileSync(source.file, 'utf8'))
            }
            catch (error) {
                const reason = error instanceof Error ? error.message : String(error)
                throw new Error(`[xxdl-server-i18n] 无法解析翻译文件 ${source.file}: ${reason}`)
            }

            if (!isPlainObject(parsed)) {
                throw new Error(`[xxdl-server-i18n] 翻译文件根节点必须是 JSON 对象: ${source.file}`)
            }

            merged = deepMergeMessages(merged, parsed)
        }

        translations[locale] = merged
    }

    return translations
}

/**
 * 给服务端生成「按 Layer 合并后的翻译字典」。
 *
 * 前端 `nuxt-i18n-micro` 会扫描每个层的 `app/locales/{locale}.json` 并合并；服务端
 * 原先只 import 基座包内的 zh/en.json，宿主/业务层新增的词条在服务端查不到，导致
 * `AppError` 业务错误只能回退成通用「业务错误」。
 *
 * 这里在构建期按 `nuxt-i18n-micro` 相同的层顺序生成合并后的字典：
 *   - `nuxt.options._layers` 反转后得到「基座 → 业务层 → 宿主」；
 *   - 后层覆盖前层的同名叶子 key，普通对象递归合并，保留基座未被覆盖的 key；
 *   - 生成的 `.mjs` 是自包含 JS（把合并后的字典直接内嵌为对象字面量），
 *     不含 JSON import / TS import：外部项目 dev 启动时 Node 原生 ESM 直接加载
 *     该文件也能工作，不会触发 `needs an import attribute of "type: json"`。
 */
export default defineNuxtModule({
    meta: {
        name: 'xxdl-server-i18n'
    },
    setup(_options, nuxt) {
        const i18nConfig = (nuxt.options as { i18n?: { translationDir?: string } }).i18n
        const translationDir = typeof i18nConfig?.translationDir === 'string' && i18nConfig.translationDir
            ? i18nConfig.translationDir
            : 'app/locales'

        nuxt.hook('modules:done', () => {
            addTypeTemplate({
                filename: 'server-i18n-translations.d.ts',
                getContents: () => [
                    "declare module '#server-i18n-translations' {",
                    '    export const serverTranslations: Record<string, Record<string, unknown>>',
                    '}',
                    ''
                ].join('\n')
            })

            const template = addTemplate({
                filename: 'server-i18n-translations.mjs',
                write: true,
                getContents() {
                    // 与 nuxt-i18n-micro 的 rootDirs 顺序一致：基座在底、宿主在最高（最后覆盖）
                    const layers = [...nuxt.options._layers]
                        .map(layer => ({ rootDir: layer.config.rootDir }))
                        .reverse()
                    const sources = readLocaleSources(layers, translationDir)
                    const translations = loadMergedTranslations(sources)

                    return [
                        '// 由 xxdl-server-i18n 在构建期生成，请勿手动修改。',
                        `export const serverTranslations = ${JSON.stringify(translations)}`,
                        ''
                    ].join('\n')
                }
            })

            // Nitro 构建禁止在 server 运行时使用 Nuxt/Vue 的 `#build` 应用别名；
            // 注册一个 Nitro 自己的别名指向生成文件，避免被 impound 插件拦截。
            nuxt.options.nitro.alias ||= {}
            nuxt.options.nitro.alias['#server-i18n-translations'] = template.dst
        })

        if (nuxt.options.dev) {
            nuxt.hook('builder:watch', async (event, path) => {
                if (event !== 'add' && event !== 'change' && event !== 'unlink') {
                    return
                }

                const normalized = String(path).replace(/\\/g, '/')
                if (!normalized.endsWith('.json') || !/(^|\/)locales\//.test(normalized)) {
                    return
                }

                await updateTemplates({
                    filter: item => item.filename === 'server-i18n-translations.mjs'
                })
            })
        }
    }
})
