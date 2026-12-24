import { createHash } from 'node:crypto'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import mysql from 'mysql2/promise'
import { resolveDbConfig, type DbConfigSource } from '#admin/server/drizzle/db'

/**
 * 模块 SQL 迁移执行器。
 *
 * 每个业务模块只负责在自己的 nuxt.config.ts 里登记：
 * ```ts
 * runtimeConfig: {
 *   sqlMigrations: {
 *     modules: {
 *       'admin-core': { dir: '/path/to/sql', order: 10 }
 *     }
 *   }
 * }
 * ```
 * 执行器不硬编码任何模块名：从合并后的 runtimeConfig 读取清单，按 dependsOn 拓扑排序，
 * 每个模块的文件按 `NNNname.sql` + 同名 `.json` 的序号升序执行。
 */

export type SqlMigrationModuleConfig = {
    /** 源码目录（开发期直接读取；构建产物中由 serverAssets 承载，不依赖此路径） */
    dir?: string
    /** 无依赖时的排序权重，默认 100 */
    order?: number
    /** 必须先执行完成的模块名 */
    dependsOn?: string[]
}

export type SqlMigrationsRuntimeConfig = {
    sqlMigrations?: {
        modules?: Record<string, SqlMigrationModuleConfig>
    }
}

type MigrationMeta = {
    title: string
    description: string
    type: string
    timestamp: number
    hash: string
}

type MigrationFile = {
    filename: string
    seq: number
    sql: string
    hash: string
    meta: MigrationMeta
}

type AppliedRecord = {
    module: string
    seq: number
    filename: string
    hash: string
}

type RawEntry = {
    /** 存储/目录中的原始 key（用于读取同名 JSON） */
    key: string
    filename: string
    sql: string
    sqlBytes: Uint8Array
    jsonText: string
}

const MIGRATIONS_TABLE = '__drizzle_migrations'

const CREATE_MIGRATIONS_TABLE_SQL = `
CREATE TABLE IF NOT EXISTS \`${MIGRATIONS_TABLE}\` (
  \`id\` bigint unsigned NOT NULL AUTO_INCREMENT,
  \`module\` varchar(64) NOT NULL,
  \`seq\` int NOT NULL,
  \`filename\` varchar(255) NOT NULL,
  \`type\` varchar(32) NOT NULL DEFAULT '',
  \`title\` varchar(255) DEFAULT NULL,
  \`description\` text,
  \`hash\` varchar(64) NOT NULL,
  \`timestamp\` bigint NOT NULL,
  \`applied_at\` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (\`id\`),
  UNIQUE KEY \`uk_module_seq\` (\`module\`,\`seq\`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
`

function compareModules(registry: Record<string, SqlMigrationModuleConfig>, a: string, b: string) {
    const orderA = registry[a]?.order ?? 100
    const orderB = registry[b]?.order ?? 100
    if (orderA !== orderB) {
        return orderA - orderB
    }
    return a.localeCompare(b)
}

/** 按 dependsOn 拓扑排序；依赖缺失或成环直接报错。 */
export function orderSqlMigrationModules(registry: Record<string, SqlMigrationModuleConfig>): string[] {
    const names = Object.keys(registry)
    const known = new Set(names)

    for (const name of names) {
        for (const dep of registry[name]?.dependsOn ?? []) {
            if (!known.has(dep)) {
                throw new Error(`[sql-migrations] 模块 ${name} 依赖的模块 ${dep} 未注册`)
            }
        }
    }

    const state = new Map<string, 0 | 1 | 2>()
    const ordered: string[] = []

    const visit = (name: string, stack: string[]) => {
        const current = state.get(name) ?? 0
        if (current === 2) {
            return
        }
        if (current === 1) {
            throw new Error(`[sql-migrations] 模块依赖存在环：${[...stack, name].join(' -> ')}`)
        }

        state.set(name, 1)
        const deps = [...(registry[name]?.dependsOn ?? [])].sort((a, b) => compareModules(registry, a, b))
        for (const dep of deps) {
            visit(dep, [...stack, name])
        }
        state.set(name, 2)
        ordered.push(name)
    }

    for (const name of names.sort((a, b) => compareModules(registry, a, b))) {
        visit(name, [])
    }

    return ordered
}

function sha256(bytes: Uint8Array) {
    return createHash('sha256').update(bytes).digest('hex')
}

function parseSeq(filename: string): number | null {
    const match = /^(\d+)(.*)\.sql$/i.exec(filename)
    if (!match) {
        return null
    }
    const seq = Number(match[1])
    return Number.isInteger(seq) && seq > 0 ? seq : null
}

function readDirEntries(moduleName: string, dir: string): RawEntry[] {
    if (!existsSync(dir)) {
        throw new Error(`[sql-migrations] 模块 ${moduleName} 的迁移目录不存在：${dir}`)
    }

    const files = readdirSync(dir).filter(name => name.endsWith('.sql'))
    return files.map((filename) => {
        const jsonPath = join(dir, filename.replace(/\.sql$/i, '.json'))
        if (!existsSync(jsonPath)) {
            throw new Error(`[sql-migrations] 模块 ${moduleName} 缺少 ${filename} 对应的 JSON 元数据文件`)
        }

        const sqlBytes = readFileSync(join(dir, filename))
        return {
            key: filename,
            filename,
            sql: sqlBytes.toString('utf8'),
            sqlBytes,
            jsonText: readFileSync(jsonPath, 'utf8')
        }
    })
}

function toText(value: unknown, moduleName: string, filename: string, label: string) {
    if (typeof value === 'string') {
        return value
    }
    if (value instanceof Uint8Array) {
        return Buffer.from(value).toString('utf8')
    }
    if (value == null) {
        throw new Error(`[sql-migrations] 模块 ${moduleName} 缺少 ${filename} 的 ${label} 内容`)
    }
    return String(value)
}

async function readStorageEntries(moduleName: string): Promise<RawEntry[]> {
    const storage = useStorage(`assets:sql-migrations-${moduleName}`)
    const keys = (await storage.getKeys()).filter(key => key.endsWith('.sql'))
    if (keys.length === 0) {
        return []
    }

    const entries: RawEntry[] = []
    for (const key of keys) {
        const sqlValue = await storage.getItemRaw(key)
        const jsonKey = key.replace(/\.sql$/i, '.json')
        // 注意：unstorage 对 .json 的 getItem 会直接解析成对象，这里要取原始文本做校验
        const jsonValue = await storage.getItemRaw(jsonKey)
        const filename = key.split('/').pop() ?? key

        const sql = toText(sqlValue, moduleName, filename, 'SQL')
        const jsonText = toText(jsonValue, moduleName, filename, 'JSON')
        entries.push({
            key,
            filename,
            sql,
            sqlBytes: Buffer.from(sql, 'utf8'),
            jsonText
        })
    }
    return entries
}

async function loadModuleFiles(moduleName: string, config: SqlMigrationModuleConfig): Promise<MigrationFile[]> {
    let entries: RawEntry[] = []
    try {
        entries = await readStorageEntries(moduleName)
    } catch {
        // 开发期没有注册 serverAssets 时访问 assets 存储可能失败，回退到源码目录
        entries = []
    }

    if (entries.length === 0 && config.dir && existsSync(config.dir)) {
        entries = readDirEntries(moduleName, config.dir)
    }

    if (entries.length === 0) {
        throw new Error(`[sql-migrations] 模块 ${moduleName} 未找到任何迁移文件（检查 sql 目录或构建产物）`)
    }

    const bySeq = new Map<number, string>()
    const files: MigrationFile[] = []

    for (const entry of entries) {
        const seq = parseSeq(entry.filename)
        if (seq === null) {
            throw new Error(`[sql-migrations] 模块 ${moduleName} 的文件名不符合 NNNname.sql 规则：${entry.filename}`)
        }
        const duplicate = bySeq.get(seq)
        if (duplicate) {
            throw new Error(`[sql-migrations] 模块 ${moduleName} 序号 ${seq} 重复：${duplicate} / ${entry.filename}`)
        }
        bySeq.set(seq, entry.filename)

        let parsed: unknown
        try {
            parsed = JSON.parse(entry.jsonText)
        } catch {
            throw new Error(`[sql-migrations] 模块 ${moduleName} 的 ${entry.filename} 对应 JSON 解析失败`)
        }
        if (!parsed || typeof parsed !== 'object') {
            throw new Error(`[sql-migrations] 模块 ${moduleName} 的 ${entry.filename} 对应 JSON 不是对象`)
        }

        const meta = parsed as Record<string, unknown>
        const title = typeof meta.title === 'string' ? meta.title.trim() : ''
        const description = typeof meta.description === 'string' ? meta.description : ''
        const type = typeof meta.type === 'string' ? meta.type.trim() : ''
        const timestamp = Number(meta.timestamp)
        const declaredHash = typeof meta.hash === 'string' ? meta.hash.trim().toLowerCase() : ''

        if (!title || !type || !declaredHash || !Number.isFinite(timestamp)) {
            throw new Error(`[sql-migrations] 模块 ${moduleName} 的 ${entry.filename} JSON 元数据缺少 title/type/timestamp/hash`)
        }

        const hash = sha256(entry.sqlBytes)
        if (declaredHash !== hash) {
            throw new Error(
                `[sql-migrations] 模块 ${moduleName} 的 ${entry.filename} hash 不匹配：JSON=${declaredHash}，实际=${hash}（修改 SQL 后请同步更新同名 JSON）`
            )
        }

        files.push({
            filename: entry.filename,
            seq,
            sql: entry.sql,
            hash,
            meta: { title, description, type, timestamp, hash }
        })
    }

    return files.sort((a, b) => a.seq - b.seq || a.filename.localeCompare(b.filename))
}

async function listTables(connection: mysql.Connection): Promise<string[]> {
    const [rows] = await connection.query('SHOW TABLES')
    return (rows as Array<Record<string, string>>)
        .map(row => Object.values(row)[0])
        .filter((value): value is string => Boolean(value))
}

async function countMigrations(connection: mysql.Connection): Promise<number> {
    const [rows] = await connection.query(`SELECT COUNT(*) AS cnt FROM \`${MIGRATIONS_TABLE}\``)
    const list = rows as Array<{ cnt?: number | string }>
    return Number(list[0]?.cnt ?? 0)
}

async function assertMigrationsTableSchema(connection: mysql.Connection) {
    const [rows] = await connection.query(`SHOW COLUMNS FROM \`${MIGRATIONS_TABLE}\``)
    const fields = new Set((rows as Array<{ Field?: string }>).map(row => row.Field).filter(Boolean))
    const required = ['module', 'seq', 'filename', 'type', 'title', 'description', 'hash', 'timestamp']
    const missing = required.filter(field => !fields.has(field))

    if (missing.length > 0) {
        throw new Error(
            `[sql-migrations] 表 ${MIGRATIONS_TABLE} 已存在但结构不兼容（缺少列：${missing.join(', ')}）。` +
            '它看起来不像本项目的迁移记录表，请人工处理后重试。'
        )
    }
}

async function loadApplied(connection: mysql.Connection): Promise<Map<string, Map<number, AppliedRecord>>> {
    const [rows] = await connection.query(
        `SELECT \`module\`, \`seq\`, \`filename\`, \`hash\` FROM \`${MIGRATIONS_TABLE}\``
    )
    const result = new Map<string, Map<number, AppliedRecord>>()

    for (const row of rows as Array<Record<string, unknown>>) {
        const moduleName = String(row.module ?? '')
        const seq = Number(row.seq)
        if (!moduleName || !Number.isFinite(seq)) {
            continue
        }
        if (!result.has(moduleName)) {
            result.set(moduleName, new Map())
        }
        result.get(moduleName)!.set(seq, {
            module: moduleName,
            seq,
            filename: String(row.filename ?? ''),
            hash: String(row.hash ?? '').toLowerCase()
        })
    }

    return result
}

function parseDropTargets(sql: string): string[] {
    const withoutLineComments = sql.replace(/^\s*--.*$/gm, '')
    const names = new Set<string>()
    const re = /DROP\s+TABLE\s+(?:IF\s+EXISTS\s+)?([^;]+);?/gi

    let match: RegExpExecArray | null
    while ((match = re.exec(withoutLineComments))) {
        for (const part of match[1]!.split(',')) {
            const name = part.trim().replace(/`/g, '').split(/\s+/)[0]
            if (name) {
                names.add(name)
            }
        }
    }

    return [...names]
}

async function assertInitSafe(connection: mysql.Connection, moduleName: string, file: MigrationFile) {
    const tables = await listTables(connection)
    const existing = new Set(tables)
    const targets = parseDropTargets(file.sql)

    if (targets.length === 0) {
        const nonMetaTables = tables.filter(table => table !== MIGRATIONS_TABLE)
        if (nonMetaTables.length > 0) {
            throw new Error(
                `[sql-migrations] ${moduleName}/${file.filename} 是 type=init 且未声明 DROP TABLE，` +
                `但当前库已有表（${nonMetaTables.slice(0, 10).join(', ')}），已中止`
            )
        }
        return
    }

    const present = targets.filter(table => existing.has(table))
    if (present.length > 0) {
        throw new Error(
            `[sql-migrations] ${moduleName}/${file.filename} 是 type=init，会 DROP 已存在的表（${present.join(', ')}），已中止`
        )
    }
}

async function executeMigration(connection: mysql.Connection, moduleName: string, file: MigrationFile) {
    console.log(`[sql-migrations] ${moduleName}/${file.filename} 开始执行：${file.meta.title} (${file.meta.type})`)
    const startedAt = Date.now()

    try {
        await connection.query(file.sql)
    } catch (error) {
        const message = error instanceof Error ? error.message : String(error)
        throw new Error(`[sql-migrations] ${moduleName}/${file.filename} 执行失败（${file.meta.title}）：${message}`)
    }

    await connection.query(
        `INSERT INTO \`${MIGRATIONS_TABLE}\` (\`module\`, \`seq\`, \`filename\`, \`type\`, \`title\`, \`description\`, \`hash\`, \`timestamp\`) VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [
            moduleName,
            file.seq,
            file.filename,
            file.meta.type,
            file.meta.title,
            file.meta.description || null,
            file.hash,
            file.meta.timestamp
        ]
    )

    console.log(`[sql-migrations] ${moduleName}/${file.filename} 执行完成（${Date.now() - startedAt}ms）`)
}

async function acquireLock(connection: mysql.Connection, database: string) {
    const lockName = `sql_migrations_${createHash('md5').update(database).digest('hex')}`
    const [rows] = await connection.query('SELECT GET_LOCK(?, 60) AS got', [lockName])
    const got = (rows as Array<{ got?: number | string }>)[0]?.got

    if (Number(got) !== 1) {
        throw new Error('[sql-migrations] 获取迁移锁失败（其他实例可能正在执行迁移）')
    }

    return lockName
}

async function releaseLock(connection: mysql.Connection, lockName: string) {
    try {
        await connection.query('SELECT RELEASE_LOCK(?)', [lockName])
    } catch {
        // 连接已断开时释放失败无需处理
    }
}

export async function runSqlMigrations(runtimeConfig: SqlMigrationsRuntimeConfig & DbConfigSource): Promise<void> {
    const registry = runtimeConfig.sqlMigrations?.modules ?? {}
    if (Object.keys(registry).length === 0) {
        return
    }

    const moduleOrder = orderSqlMigrationModules(registry)
    const dbConfig = resolveDbConfig(runtimeConfig)

    if (!dbConfig.host || !dbConfig.user || !dbConfig.database) {
        throw new Error('[sql-migrations] 数据库配置缺失，无法执行迁移')
    }

    const connection = await mysql.createConnection({
        host: dbConfig.host,
        port: dbConfig.port,
        user: dbConfig.user,
        password: dbConfig.password,
        database: dbConfig.database,
        charset: 'utf8mb4',
        multipleStatements: true
    })

    let lockName: string | null = null

    try {
        lockName = await acquireLock(connection, dbConfig.database)

        // 先把所有模块的文件读取 + 校验完，再执行任何 SQL，避免半途发现元数据错误
        const loadedFiles = new Map<string, MigrationFile[]>()
        for (const moduleName of moduleOrder) {
            loadedFiles.set(moduleName, await loadModuleFiles(moduleName, registry[moduleName]!))
        }

        const tables = await listTables(connection)
        const tableExists = tables.includes(MIGRATIONS_TABLE)

        if (!tableExists) {
            if (tables.length > 0) {
                throw new Error(
                    `[sql-migrations] 未找到 ${MIGRATIONS_TABLE}，但当前数据库已存在 ${tables.length} 张表` +
                    `（${tables.slice(0, 10).join(', ')}）。初始化脚本会重建表，已中止；请先备份并人工处理。`
                )
            }
            await connection.query(CREATE_MIGRATIONS_TABLE_SQL)
        } else {
            await assertMigrationsTableSchema(connection)
            const appliedCount = await countMigrations(connection)
            if (appliedCount === 0) {
                const nonMetaTables = tables.filter(table => table !== MIGRATIONS_TABLE)
                if (nonMetaTables.length > 0) {
                    throw new Error(
                        `[sql-migrations] ${MIGRATIONS_TABLE} 为空，但当前数据库已有表` +
                        `（${nonMetaTables.slice(0, 10).join(', ')}）。初始化脚本会重建表，已中止。`
                    )
                }
            }
        }

        const applied = await loadApplied(connection)

        for (const moduleName of moduleOrder) {
            const files = loadedFiles.get(moduleName)!
            const appliedForModule = applied.get(moduleName) ?? new Map<number, AppliedRecord>()

            for (const file of files) {
                const record = appliedForModule.get(file.seq)

                if (record) {
                    if (record.hash !== file.hash) {
                        throw new Error(
                            `[sql-migrations] 模块 ${moduleName} 序号 ${file.seq} 已执行过，但文件内容已变化` +
                            `（记录 ${record.filename} hash=${record.hash}，当前 ${file.filename} hash=${file.hash}）。禁止修改已执行迁移，请新增序号。`
                        )
                    }
                    if (record.filename !== file.filename) {
                        console.log(`[sql-migrations] 模块 ${moduleName} 序号 ${file.seq} 文件名已从 ${record.filename} 变为 ${file.filename}（hash 相同，视为已执行）`)
                    }
                    continue
                }

                if (file.meta.type === 'init') {
                    await assertInitSafe(connection, moduleName, file)
                }

                await executeMigration(connection, moduleName, file)
            }
        }
    } finally {
        if (lockName) {
            await releaseLock(connection, lockName)
        }
        try {
            await connection.end()
        } catch {
            // 忽略关闭连接错误
        }
    }
}
