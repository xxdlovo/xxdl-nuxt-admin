/**
 * 服务启动期间的进度状态。
 *
 * 状态保存在当前进程内存中：
 * - 公共状态接口只返回 `{ ready: boolean }`，普通用户/匿名访问看不到任何细节；
 * - 详情只由运维鉴权后的接口读取，字段是白名单元数据（模块/文件/标题/描述/类型/状态/耗时/错误），
 *   不包含 SQL 正文、数据库连接串、密码等敏感信息。
 *
 * 该状态模型不绑定 SQL 迁移：其它业务启动加载任务也可以通过这里的
 * `setStartupTasks` / `markTaskRunning` / `markTaskSuccess` / `markTaskFailed`
 * 上报进度，详情页会按 order 顺序统一展示。
 */

export type StartupPhase = 'checking' | 'upgrading' | 'ready' | 'failed'

export type StartupTaskStatus = 'pending' | 'running' | 'success' | 'failed'

export type StartupTask = {
    id: string
    /** 模块/业务分组名，如 admin-core、admin-trade */
    group: string
    order: number
    seq?: number
    filename?: string
    title: string
    description?: string
    type?: string
    status: StartupTaskStatus
    startedAt?: number
    finishedAt?: number
    durationMs?: number
    error?: string
}

export type StartupGroup = {
    key: string
    title?: string
    order?: number
    tasks: StartupTask[]
}

export type StartupTaskInput = Omit<StartupTask, 'status' | 'startedAt' | 'finishedAt' | 'durationMs' | 'error'> & {
    status?: StartupTaskStatus
    startedAt?: number
    finishedAt?: number
    durationMs?: number
    error?: string
}

export type StartupDetail = {
    phase: StartupPhase
    startedAt: number
    finishedAt?: number
    currentTaskId?: string
    error?: string
    logs: StartupLogEntry[]
    groups: Array<{
        key: string
        title?: string
        order?: number
        tasks: StartupTask[]
    }>
}

const MAX_ERROR_LENGTH = 2000
const MAX_LOGS = 200
const MAX_LOG_LENGTH = 2000

export type StartupLogLevel = 'info' | 'warn' | 'error'

export type StartupLogEntry = {
    time: number
    level: StartupLogLevel
    message: string
}

type InternalState = {
    phase: StartupPhase
    startedAt: number
    finishedAt?: number
    currentTaskId?: string
    error?: string
    groups: StartupGroup[]
}

const state: InternalState = {
    phase: 'checking',
    startedAt: Date.now(),
    groups: []
}

const logs: StartupLogEntry[] = []

function sanitizeError(error: unknown): string {
    const message = error instanceof Error ? error.message : String(error)
    return message.length > MAX_ERROR_LENGTH ? `${message.slice(0, MAX_ERROR_LENGTH)}...` : message
}

function findTask(id: string): StartupTask | undefined {
    for (const group of state.groups) {
        const task = group.tasks.find(item => item.id === id)
        if (task) {
            return task
        }
    }
    return undefined
}

/** 追加一条启动日志（控制台日志之外，供本地/运维详情面板查看）。 */
export function appendStartupLog(message: string, level: StartupLogLevel = 'info') {
    const normalized = String(message ?? '')
    logs.push({
        time: Date.now(),
        level,
        message: normalized.length > MAX_LOG_LENGTH ? `${normalized.slice(0, MAX_LOG_LENGTH)}...` : normalized
    })
    if (logs.length > MAX_LOGS) {
        logs.splice(0, logs.length - MAX_LOGS)
    }
}

/** 开始一轮启动检查（重置为检查中）。 */
export function beginStartupCheck() {
    state.phase = 'checking'
    state.startedAt = Date.now()
    state.finishedAt = undefined
    state.currentTaskId = undefined
    state.error = undefined
    state.groups = []
    logs.length = 0
}

/** 设置本次启动需要展示/跟踪的任务分组（SQL 迁移或其它业务加载任务）。 */
export function setStartupTasks(groups: StartupGroup[]) {
    state.groups = groups.map((group, groupIndex) => ({
        key: group.key,
        title: group.title,
        order: group.order ?? groupIndex,
        tasks: group.tasks.map((task, taskIndex) => ({
            id: task.id,
            group: task.group,
            order: task.order ?? taskIndex,
            seq: task.seq,
            filename: task.filename,
            title: task.title,
            description: task.description,
            type: task.type,
            status: task.status ?? 'pending',
            startedAt: task.startedAt,
            finishedAt: task.finishedAt,
            durationMs: task.durationMs,
            error: task.error
        }))
    }))
}

/** 进入升级中阶段。 */
export function markStartupUpgrading() {
    if (state.phase !== 'failed' && state.phase !== 'ready') {
        state.phase = 'upgrading'
    }
}

/** 所有启动任务完成。 */
export function markStartupReady() {
    state.phase = 'ready'
    state.finishedAt = Date.now()
    state.currentTaskId = undefined
}

/** 启动检查/迁移失败：保留任务和错误信息供运维详情查看，业务请求仍由门禁挡住。 */
export function markStartupFailed(error: unknown) {
    const message = sanitizeError(error)
    const runningTask = state.currentTaskId ? findTask(state.currentTaskId) : undefined
    if (runningTask && runningTask.status === 'running') {
        runningTask.status = 'failed'
        runningTask.finishedAt = Date.now()
        runningTask.error = message
    }
    state.phase = 'failed'
    state.finishedAt = Date.now()
    state.currentTaskId = undefined
    state.error = message
    appendStartupLog(`Migration check failed: ${message}`, 'error')
}

/** 标记单个任务开始执行。 */
export function markTaskRunning(id: string) {
    const task = findTask(id)
    if (!task) {
        return
    }
    task.status = 'running'
    task.startedAt = Date.now()
    task.finishedAt = undefined
    task.durationMs = undefined
    task.error = undefined
    state.currentTaskId = id
    if (state.phase === 'checking') {
        state.phase = 'upgrading'
    }
}

/** 标记单个任务成功完成。 */
export function markTaskSuccess(id: string) {
    const task = findTask(id)
    if (!task) {
        return
    }
    const now = Date.now()
    task.status = 'success'
    task.finishedAt = now
    task.durationMs = task.startedAt ? now - task.startedAt : undefined
    task.error = undefined
    if (state.currentTaskId === id) {
        state.currentTaskId = undefined
    }
}

/** 标记单个任务失败。 */
export function markTaskFailed(id: string, error: unknown) {
    const task = findTask(id)
    if (!task) {
        return
    }
    const now = Date.now()
    task.status = 'failed'
    task.finishedAt = now
    task.durationMs = task.startedAt ? now - task.startedAt : undefined
    task.error = sanitizeError(error)
    if (state.currentTaskId === id) {
        state.currentTaskId = undefined
    }
}

/** 是否仍处于启动检查/升级/失败状态（失败时也保持门禁）。 */
export function isStartupBlocked() {
    return state.phase !== 'ready'
}

/** 供公开状态接口使用：只暴露 ready 布尔值，禁止添加任何其它字段。 */
export function getPublicStartupStatus(): { ready: boolean } {
    return { ready: state.phase === 'ready' }
}

/** 供运维详情接口使用：返回按顺序的任务元数据，不含 SQL 正文/配置/密钥。 */
export function getStartupDetail(): StartupDetail {
    return {
        phase: state.phase,
        startedAt: state.startedAt,
        finishedAt: state.finishedAt,
        currentTaskId: state.currentTaskId,
        error: state.error,
        logs: logs.map(entry => ({ ...entry })),
        groups: state.groups
            .slice()
            .sort((a, b) => (a.order ?? 0) - (b.order ?? 0))
            .map(group => ({
                key: group.key,
                title: group.title,
                order: group.order,
                tasks: group.tasks
                    .slice()
                    .sort((a, b) => a.order - b.order)
                    .map(task => ({
                        id: task.id,
                        group: task.group,
                        order: task.order,
                        seq: task.seq,
                        filename: task.filename,
                        title: task.title,
                        description: task.description,
                        type: task.type,
                        status: task.status,
                        startedAt: task.startedAt,
                        finishedAt: task.finishedAt,
                        durationMs: task.durationMs,
                        error: task.error
                    }))
            }))
    }
}
