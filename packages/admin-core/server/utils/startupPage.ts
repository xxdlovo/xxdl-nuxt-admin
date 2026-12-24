export type StartupPageOptions = {
    appName?: string
    title?: string
    message?: string
}

function escapeHtml(value: string) {
    return value
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;')
}

/**
 * 启动/升级期间返回给浏览器的独立加载页。
 *
 * - 不依赖 Nuxt 运行时资源，迁移还没完成/数据库不可用时也能稳定显示；
 * - 普通用户只看到「系统正在升级，请等待自动刷新」；
 * - 仅当详情接口返回成功（本地环境或后端鉴权通过）时才动态创建「查看详情」按钮；
 * - 详情面板展示模块/任务顺序、状态、耗时、错误以及启动日志。
 */
export function renderStartupPage(options: StartupPageOptions = {}): string {
    const appName = (options.appName || '').trim()
    const title = options.title || (appName ? `${appName} System Upgrade` : 'System Upgrade')
    const message = options.message || 'System is upgrading, please wait for auto-refresh'
    const pageTitle = escapeHtml(title)
    const safeMessage = escapeHtml(message)
    const brand = appName
        ? `<div class="brand-row"><span class="brand-dot"></span><span class="brand-name">${escapeHtml(appName)}</span></div>`
        : ''

    return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${pageTitle}</title>
<noscript><meta http-equiv="refresh" content="3"></noscript>
<style>
:root { color-scheme: light dark; --bg:#f4f6fb; --card:rgba(255,255,255,.86); --card-solid:#ffffff; --text:#111827; --muted:#6b7280; --border:rgba(148,163,184,.28); --accent:#2563eb; --accent-soft:rgba(37,99,235,.12); --success:#16a34a; --danger:#dc2626; --warn:#d97706; --log-bg:#0f172a; --log-text:#cbd5e1; --shadow:0 24px 60px rgba(15,23,42,.12); }
@media (prefers-color-scheme: dark) { :root { --bg:#070b16; --card:rgba(17,24,39,.82); --card-solid:#111827; --text:#e5e7eb; --muted:#9ca3af; --border:rgba(148,163,184,.22); --accent:#60a5fa; --accent-soft:rgba(96,165,250,.14); --success:#4ade80; --danger:#f87171; --warn:#fbbf24; --log-bg:#020617; --log-text:#cbd5e1; --shadow:0 24px 60px rgba(0,0,0,.45); } }
* { box-sizing: border-box; }
body { margin:0; min-height:100vh; background: var(--bg); color:var(--text); font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial, "Noto Sans SC", sans-serif; background-image: radial-gradient(680px circle at 12% 8%, var(--accent-soft), transparent 55%), radial-gradient(600px circle at 88% 92%, var(--accent-soft), transparent 50%); background-attachment: fixed; }
.wrap { min-height:100vh; display:flex; align-items:center; justify-content:center; padding:28px; }
.shell { width:100%; max-width:760px; }
.card { width:100%; max-width:560px; margin:0 auto; background:var(--card); border:1px solid var(--border); border-radius:24px; padding:38px 32px 32px; text-align:center; box-shadow:var(--shadow); backdrop-filter: blur(18px); -webkit-backdrop-filter: blur(18px); }
.brand-row { display:flex; align-items:center; justify-content:center; gap:8px; margin-bottom:26px; color:var(--muted); font-size:13px; letter-spacing:.02em; }
.brand-dot { width:8px; height:8px; border-radius:999px; background:var(--accent); box-shadow:0 0 0 4px var(--accent-soft); }
.loader { position:relative; width:56px; height:56px; margin:0 auto 24px; }
.loader::before { content:""; position:absolute; inset:0; border-radius:50%; border:4px solid var(--border); }
.loader::after { content:""; position:absolute; inset:0; border-radius:50%; border:4px solid transparent; border-top-color:var(--accent); border-right-color:var(--accent); animation:spin 1s cubic-bezier(.55,.15,.45,.85) infinite; }
@keyframes spin { to { transform:rotate(360deg); } }
h1 { font-size:22px; line-height:1.35; margin:0 0 12px; font-weight:650; letter-spacing:-.01em; }
.message { font-size:15px; color:var(--text); margin:0 0 18px; line-height:1.7; }
.progress { width:180px; height:3px; margin:0 auto 16px; border-radius:999px; background:var(--border); overflow:hidden; }
.progress span { display:block; width:40%; height:100%; border-radius:999px; background:var(--accent); animation:slide 1.5s ease-in-out infinite; }
@keyframes slide { 0% { transform:translateX(-110%); } 100% { transform:translateX(360%); } }
.hint { font-size:13px; color:var(--muted); margin:0; line-height:1.6; }
.detail-btn { margin-top:24px; appearance:none; border:1px solid var(--border); background:var(--card-solid); color:var(--text); border-radius:999px; padding:9px 18px; font-size:13px; font-weight:500; cursor:pointer; transition: border-color .15s ease, color .15s ease, transform .15s ease; }
.detail-btn:hover { border-color:var(--accent); color:var(--accent); transform:translateY(-1px); }
.detail-btn[hidden] { display:none; }
.panel { width:100%; margin-top:18px; background:var(--card); border:1px solid var(--border); border-radius:20px; padding:22px 24px; text-align:left; box-shadow:var(--shadow); backdrop-filter: blur(18px); -webkit-backdrop-filter: blur(18px); }
.panel[hidden] { display:none; }
.panel-head { display:flex; align-items:center; justify-content:space-between; gap:12px; margin-bottom:12px; }
.panel-head strong { font-size:15px; }
.close-btn { appearance:none; border:0; background:transparent; color:var(--muted); cursor:pointer; font-size:13px; padding:4px 6px; border-radius:6px; }
.close-btn:hover { color:var(--text); }
.meta { font-size:12px; color:var(--muted); margin-bottom:14px; line-height:1.7; word-break:break-word; }
.error-box { background:rgba(220,38,38,.08); border:1px solid rgba(220,38,38,.35); color:var(--danger); border-radius:12px; padding:11px 13px; font-size:12px; margin-bottom:14px; white-space:pre-wrap; word-break:break-word; }
.group { margin-top:16px; }
.group h2 { font-size:13px; margin:0 0 8px; color:var(--muted); font-weight:600; }
.task { border:1px solid var(--border); border-radius:12px; padding:11px 13px; margin-bottom:8px; background:var(--card-solid); }
.task.running { border-color:var(--accent); box-shadow:0 0 0 3px var(--accent-soft); }
.task-top { display:flex; align-items:flex-start; justify-content:space-between; gap:10px; }
.task-title { font-size:13px; font-weight:600; line-height:1.5; word-break:break-word; }
.status { font-size:12px; flex-shrink:0; font-weight:600; }
.status.pending { color:var(--muted); }
.status.running { color:var(--accent); }
.status.success { color:var(--success); }
.status.failed { color:var(--danger); }
.task-desc { font-size:12px; color:var(--muted); margin-top:4px; line-height:1.6; white-space:pre-wrap; word-break:break-word; }
.task-meta { font-size:11px; color:var(--muted); margin-top:6px; line-height:1.6; word-break:break-word; }
.task-error { font-size:12px; color:var(--danger); margin-top:6px; white-space:pre-wrap; word-break:break-word; }
.logs-section { margin-top:18px; }
.logs-section h2 { font-size:13px; margin:0 0 8px; color:var(--muted); font-weight:600; }
.logs { background:var(--log-bg); color:var(--log-text); border-radius:12px; padding:12px 14px; max-height:190px; overflow:auto; font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; font-size:11px; line-height:1.7; white-space:pre-wrap; word-break:break-word; }
.log-line.warn { color:#fbbf24; }
.log-line.error { color:#f87171; }
@media (max-width:640px) { .wrap { align-items:flex-start; padding:16px; } .card { padding:28px 18px 24px; } .panel { padding:18px 16px; } }
</style>
</head>
<body>
<div class="wrap">
  <div class="shell">
    <div class="card">
      ${brand}
      <div class="loader" aria-hidden="true"></div>
      <h1>${pageTitle}</h1>
      <p class="message">${safeMessage}</p>
      <div class="progress" aria-hidden="true"><span></span></div>
      <p class="hint">The page will refresh automatically after the upgrade completes. Please keep this page open.</p>
    </div>
    <section id="detail-panel" class="panel" hidden>
      <div class="panel-head">
        <strong>Upgrade Details</strong>
        <button id="detail-close" class="close-btn" type="button">Close</button>
      </div>
      <div id="detail-meta" class="meta"></div>
      <div id="detail-error" class="error-box" hidden></div>
      <div id="detail-groups"></div>
      <div class="logs-section">
        <h2>Logs</h2>
        <div id="detail-logs" class="logs"></div>
      </div>
    </section>
  </div>
</div>
<script>
(function () {
  var STATUS_URL = '/api/system/startup/status'
  var DETAIL_URL = '/api/system/startup/detail'
  var PHASE_LABEL = { checking: 'Checking', upgrading: 'Upgrading', ready: 'Completed', failed: 'Failed' }
  var STATUS_LABEL = { pending: 'Pending', running: 'Running', success: 'Done', failed: 'Failed' }
  var LEVEL_LABEL = { info: 'INFO', warn: 'WARN', error: 'ERROR' }
  var detailAllowed = false
  var lastDetail = null
  var panelOpen = false
  var detailTimer = null

  var card = document.querySelector('.card')
  var toggleBtn = document.createElement('button')
  toggleBtn.id = 'detail-toggle'
  toggleBtn.className = 'detail-btn'
  toggleBtn.type = 'button'
  toggleBtn.textContent = 'View Details'
  toggleBtn.hidden = true
  if (card) card.appendChild(toggleBtn)
  var closeBtn = document.getElementById('detail-close')
  var panel = document.getElementById('detail-panel')
  var metaEl = document.getElementById('detail-meta')
  var errorEl = document.getElementById('detail-error')
  var groupsEl = document.getElementById('detail-groups')
  var logsEl = document.getElementById('detail-logs')

  function el(tag, className, text) {
    var node = document.createElement(tag)
    if (className) node.className = className
    if (text !== undefined && text !== null) node.textContent = String(text)
    return node
  }

  function formatTime(ms) {
    if (!ms) return ''
    try { return new Date(ms).toLocaleTimeString() } catch (e) { return '' }
  }

  function renderLogs(logs) {
    if (!logsEl) return
    while (logsEl.firstChild) logsEl.removeChild(logsEl.firstChild)
    var list = Array.isArray(logs) ? logs : []
    for (var i = 0; i < list.length; i++) {
      var entry = list[i]
      var level = entry.level || 'info'
      var line = formatTime(entry.time) + ' [' + (LEVEL_LABEL[level] || level.toUpperCase()) + '] ' + (entry.message || '')
      logsEl.appendChild(el('div', 'log-line ' + level, line))
    }
    logsEl.scrollTop = logsEl.scrollHeight
  }

  function renderDetail(data) {
    while (metaEl.firstChild) metaEl.removeChild(metaEl.firstChild)
    while (groupsEl.firstChild) groupsEl.removeChild(groupsEl.firstChild)
    if (!data) return

    var metaParts = []
    metaParts.push('Phase: ' + (PHASE_LABEL[data.phase] || data.phase || 'Unknown'))
    if (data.startedAt) metaParts.push('Start: ' + formatTime(data.startedAt))
    if (data.finishedAt) metaParts.push('End: ' + formatTime(data.finishedAt))
    metaEl.textContent = metaParts.join('　')

    if (data.error) {
      errorEl.hidden = false
      errorEl.textContent = 'Error: ' + data.error
    } else {
      errorEl.hidden = true
      errorEl.textContent = ''
    }

    var groups = Array.isArray(data.groups) ? data.groups : []
    for (var i = 0; i < groups.length; i++) {
      var group = groups[i]
      var groupEl = el('div', 'group')
      var heading = el('h2', null, (group.title || group.key || '') + '（' + (group.tasks ? group.tasks.length : 0) + '）')
      groupEl.appendChild(heading)

      var tasks = Array.isArray(group.tasks) ? group.tasks : []
      for (var j = 0; j < tasks.length; j++) {
        var task = tasks[j]
        var taskEl = el('div', 'task' + (task.status === 'running' ? ' running' : ''))
        var top = el('div', 'task-top')
        top.appendChild(el('div', 'task-title', task.title || task.filename || task.id))
        top.appendChild(el('div', 'status ' + (task.status || 'pending'), STATUS_LABEL[task.status] || task.status || ''))
        taskEl.appendChild(top)
        if (task.description) taskEl.appendChild(el('div', 'task-desc', task.description))
        var meta = []
        if (task.type) meta.push('Type: ' + task.type)
        if (task.filename) meta.push('File: ' + task.filename)
        if (task.durationMs !== undefined && task.durationMs !== null) meta.push('Duration: ' + task.durationMs + 'ms')
        if (meta.length) taskEl.appendChild(el('div', 'task-meta', meta.join('　')))
        if (task.error) taskEl.appendChild(el('div', 'task-error', task.error))
        groupEl.appendChild(taskEl)
      }
      groupsEl.appendChild(groupEl)
    }

    renderLogs(data.logs)
  }

  function stopDetailPolling() {
    if (detailTimer) { clearInterval(detailTimer); detailTimer = null }
  }

  function loadDetail(silent) {
    return fetch(DETAIL_URL, { credentials: 'same-origin', cache: 'no-store' })
      .then(function (res) {
        if (!res.ok) {
          detailAllowed = false
          if (toggleBtn) toggleBtn.hidden = true
          if (panelOpen) {
            stopDetailPolling()
            panelOpen = false
            panel.hidden = true
          }
          return null
        }
        return res.json().then(function (data) {
          detailAllowed = true
          lastDetail = data
          if (toggleBtn) toggleBtn.hidden = false
          if (panelOpen) renderDetail(data)
          return data
        })
      })
      .catch(function () {
        if (!silent) {
          detailAllowed = false
          if (toggleBtn) toggleBtn.hidden = true
        }
        return null
      })
  }

  function openDetail() {
    panelOpen = true
    panel.hidden = false
    toggleBtn.textContent = 'Hide Details'
    renderDetail(lastDetail)
    loadDetail(false)
    stopDetailPolling()
    detailTimer = setInterval(function () { loadDetail(true) }, 1000)
  }

  function closeDetail() {
    panelOpen = false
    panel.hidden = true
    toggleBtn.textContent = 'View Details'
    stopDetailPolling()
  }

  if (toggleBtn) {
    toggleBtn.addEventListener('click', function () {
      if (panelOpen) closeDetail(); else openDetail()
    })
  }
  if (closeBtn) closeBtn.addEventListener('click', closeDetail)

  loadDetail(false)

  function checkStatus() {
    fetch(STATUS_URL, { credentials: 'same-origin', cache: 'no-store' })
      .then(function (res) {
        if (!res.ok) return null
        return res.json()
      })
      .then(function (data) {
        if (data && data.ready === true) window.location.reload()
      })
      .catch(function () {})
  }

  checkStatus()
  setInterval(checkStatus, 1500)
})()
</script>
</body>
</html>`
}
