import { existsSync, readdirSync, statSync } from 'node:fs'
import { relative, resolve } from 'node:path'
import { addTemplate, createResolver, defineNuxtModule } from '@nuxt/kit'

const { resolve: resolveFromModule } = createResolver(import.meta.url)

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

function toImportSpecifier(fromDir: string, file: string) {
    const rel = relative(fromDir, file).replace(/\\/g, '/')
    return rel.startsWith('.') ? rel : `./${rel}`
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
 *   - 生成带 JSON 静态 import 的模板，dev HMR 与生产构建都走同一套打包链路。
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

        const buildDir = nuxt.options.buildDir
        // 始终从本模块所在包解析工具文件，不依赖哪个 layer 排在最低位
        const dictionaryHelper = `${resolveFromModule('../server/utils/serverI18nDictionary')}.ts`
        const helperSpecifier = toImportSpecifier(buildDir, dictionaryHelper)

        nuxt.hook('modules:done', () => {
            const template = addTemplate({
                // 生成纯 JS（.mjs）：Nitro 构建不会对 buildDir 下的 .ts 模板做类型擦除；
                // 且部分构建插件（rollup-plugin-inject）只接受合法 JS。
                filename: 'server-i18n-translations.mjs',
                write: true,
                getContents() {
                    const lines: string[] = []
                    const importEntries: Array<{ variable: string, locale: string, specifier: string }> = []
                    let index = 0

                    // 与 nuxt-i18n-micro 的 rootDirs 顺序一致：基座在底、宿主在最高（最后覆盖）
                    const currentLayers = [...nuxt.options._layers]
                        .map(layer => ({ rootDir: layer.config.rootDir }))
                        .reverse()
                    const currentSources = readLocaleSources(currentLayers, translationDir)

                    for (const [locale, sources] of [...currentSources.entries()].sort(([a], [b]) => a.localeCompare(b))) {
                        for (const source of sources) {
                            const variable = `source${index++}`
                            const specifier = toImportSpecifier(buildDir, source.file)
                            lines.push(`import ${variable} from ${JSON.stringify(specifier)}`)
                            importEntries.push({ variable, locale, specifier })
                        }
                    }

                    lines.push(`import { deepMergeMessages } from ${JSON.stringify(helperSpecifier)}`)

                    const locales = [...new Set(importEntries.map(entry => entry.locale))].sort()
                    lines.push('const merged = {}')
                    for (const locale of locales) {
                        const vars = importEntries.filter(entry => entry.locale === locale).map(entry => entry.variable)
                        lines.push(
                            `merged[${JSON.stringify(locale)}] = [${vars.join(', ')}].reduce((acc, source) => deepMergeMessages(acc, source), {})`
                        )
                    }

                    lines.push('export const serverTranslations = merged')
                    return lines.join('\n') + '\n'
                }
            })

            // Nitro 构建禁止在 server 运行时使用 Nuxt/Vue 的 `#build` 应用别名；
            // 注册一个 Nitro 自己的别名指向生成文件，避免被 impound 插件拦截。
            nuxt.options.nitro.alias ||= {}
            nuxt.options.nitro.alias['#server-i18n-translations'] = template.dst
        })
    }
})
