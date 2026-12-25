# xxdl-admin-core

Nuxt 4 后台管理基座层（Nuxt Layer）。提供登录认证、RBAC 权限、系统管理模块、启动时自动 SQL 迁移、类型安全 API（tRPC）以及基于 Drizzle ORM 的 MySQL 数据访问。

业务项目通过 `extends` 引入，后台的页面、组件、composable、store、服务端路由全部来自本层，**自己的项目里不会出现后台代码**。

## 特性

- 用户名密码 / 第三方 OAuth 登录，基于 `nuxt-auth-utils` 的服务端 session
- 图形验证码、登录失败锁定、在线会话与管理员强制下线
- RBAC：用户、角色、菜单、部门、岗位、数据范围、按钮级权限码
- 系统模块：用户 / 角色 / 菜单 / 部门 / 岗位 / 字典 / 公告 / 配置 / OSS / 存储管理 / 登录日志 / 系统日志 / 定时任务 / 系统监控 / OpenAPI / 代码生成
- 端到端类型安全：tRPC + Zod，前后端共享契约（`shared/`）
- 自动启动 SQL 迁移：各模块在 `nuxt.config.ts` 登记 `sql/` 目录，按依赖顺序执行 `NNNname.sql`，并通过 `__drizzle_migrations` 跟踪执行记录
- 启动门禁与升级加载页：迁移检查期间拦截业务请求，支持进度、日志和运维详情（`system:startup:detail`）
- 多语言（中 / 英）、明暗主题、可配置布局与主题色
- 定时任务调度、操作日志、请求级宽事件日志（evlog）
- 内置 OpenAPI 文档端点（`/api/openapi.json`、`/api/docs`）
- 演示环境只读保护、登录/任务限流、防重复提交与 XSS 清洗

## 安装

```bash
pnpm add -D xxdl-admin-core
```

`nuxt` 是 peer dependency，由业务项目提供。

## 使用

`nuxt.config.ts` 里一行即可：

```ts
export default defineNuxtConfig({
  extends: ['xxdl-admin-core'],
  // 后台页面大量使用 window / localStorage，
  // Layer 无法替宿主设置全局渲染模式
  ssr: false
})
```

如果宿主同时包含需要 SEO 的公开页面，不要设置顶层 `ssr: false`；保持 Nuxt 默认 SSR，并用 `routeRules` 让后台保持 SPA（例如 `'/**': { ssr: false }` 后再对公开路由设置 `ssr: true`）。admin-core 自身不再写死 `/system/**` 的 routeRules，由宿主统一管理。

需要电商能力（会员 / 商品 / 订单 / 支付 / 钱包）时改为引入 [`xxdl-admin-trade`](https://www.npmjs.com/package/xxdl-admin-trade)，它会自动带上本层。

### ⚠️ 不要自建 `app/app.vue`

`nuxi init` 生成的模板里有 `app/app.vue`：

```vue
<!-- 这个文件会覆盖本包的根组件，导致所有页面不渲染 -->
<template>
  <div>
    <NuxtRouteAnnouncer />
    <NuxtWelcome />
  </div>
</template>
```

Nuxt Layer 的优先级是**宿主 > 层**，这个文件会把本包 `app/app.vue` 整个替换掉。被替换掉的版本包含三样必需元素，缺一不可：

| 元素 | 缺失后果 |
| --- | --- |
| `<NuxtPage />` | 所有页面都不渲染 |
| `<NuxtLayout>` | `system` 等布局失效 |
| `<UApp>` | toast、主题色、暗黑模式不工作 |

**接入本包后请删除宿主的 `app/app.vue`。** 如果确实要自己接管根组件，必须保留这三层嵌套：

```vue
<template>
  <UApp>
    <NuxtLayout>
      <NuxtPage />
    </NuxtLayout>
  </UApp>
</template>
```

### 根路径行为

本包提供 `app/pages/index.vue`：未登录访问 `/` 会跳转到 `/login`，已登录则跳转到 `/system/home`。宿主如果自己写了 `app/pages/index.vue`，会覆盖该行为。

## 初始化与数据迁移

数据库初始化由系统启动时自动完成，不需要手动导入 SQL 文件，也不需要单独的种子管理员脚本。

### 自动初始化

首次启动时，如果数据库为空，系统会按模块依赖顺序自动执行：

```text
packages/admin-core/sql/001init.sql
packages/admin-core/sql/001init.json
```

初始化脚本会创建基座所需的数据表、菜单、权限、字典、角色等数据，并写入默认管理员：

```text
账号：admin
密码：adminadmin
```

**部署前请务必修改默认密码。**

### SQL 迁移机制

- 每个 SQL 必须配套同名 JSON 元数据：`001init.sql` ↔ `001init.json`。
- JSON 字段包含 `title`、`description`、`type`、`timestamp`、`hash`。
- `type` 只有两种：`init`（全新库初始化/重建脚本）和 `normal`（已有库增量迁移）。
- 执行顺序按模块 `dependsOn` 拓扑排序，再按文件名数字序号执行。
- 执行记录写入 `__drizzle_migrations`，唯一键为 `(module, seq)`。
- 已执行的迁移不能直接修改 SQL 内容，否则启动时会因 hash 不匹配而失败；需要修改时新增下一个序号。

### 已有数据的数据库

如果数据库已经存在业务表，系统不会直接执行 `001init.sql`（避免重建表、清空数据）。需要先创建 `__drizzle_migrations` 表，并把已执行过的 `001init` 标记为已应用，然后重启服务。

完整 SQL、字段说明和新增 `normal` 迁移的步骤见：

- [数据迁移文档](https://nuxtadmin.devitem.top/docs/main/reference/data-migration)

### 新增模块/迁移

模块在自己的 `nuxt.config.ts` 中登记 SQL 目录：

```ts
export default defineNuxtConfig({
  runtimeConfig: {
    sqlMigrations: {
      modules: {
        'my-module': {
          dir: '/path/to/sql',
          order: 30,
          dependsOn: ['admin-core']
        }
      }
    }
  }
})
```

### 启动门禁

迁移检查期间业务请求会被启动门禁拦截，并显示升级/加载页面；迁移失败时进程保持运行但业务不可访问，修复后重启进程重试。运维详情接口需要管理员身份或 `system:startup:detail` 权限码；本地开发环境可直接查看详情和日志。

## 环境变量

至少需要以下几项（`.env`）：

```dotenv
# 数据库：推荐用一行连接串
DATABASE_URL=mysql://root:password@127.0.0.1:3306/nuxt_admin

# 也可以改用分字段配置（DATABASE_URL 未设置时生效）
# DB_HOST=127.0.0.1
# DB_PORT=3306
# DB_DATABASE=nuxt_admin
# DB_USER=root
# DB_PASSWORD=

# Session / 验证码 / 记住我 / 代码生成短期令牌共用密钥，必须至少 32 位随机字符串
NUXT_APP_SECRET=please-change-to-a-random-32-char-secret

# 可选：演示模式（禁止所有新增/修改/删除）
NUXT_DEMO_MODE=false

# 可选：OpenAPI 端点开关
NUXT_OPENAPI_ENABLED=true

# 可选：定时任务自动派发（默认关闭，true 后每分钟一次）
NUXT_JOB_SCHEDULER_ENABLED=false

# 可选：代码生成 V2 的外部 AI 接入令牌
# 外部 AI/CLI 调用 /api/system/gen/ai/** 时使用 Authorization: Bearer <token>
NUXT_CODEGEN_TOKEN=

# 可选：列表行「AI」按钮是否复制长期令牌（默认 false，复制 15 分钟短期令牌）
NUXT_CODEGEN_COPY_SECRET=false

# 可选：支付渠道密钥的 AES 主密钥（仅使用支付功能时需要）
NUXT_PAY_CONFIG_KEY=
```

连接串支持 `mysql://user:pass@host:port/db` 与不带协议前缀的写法，解析逻辑见 `server/drizzle/db.ts`。

## 常用命令

| 命令 | 说明 |
| --- | --- |
| `pnpm db:pull` | 从数据库反向生成 Drizzle Schema |
| `pnpm db:push` | 把 Drizzle Schema 推送到数据库 |
| `pnpm db:generate` | 生成 Drizzle 迁移文件 |

`db:push` / `db:pull` 是 Drizzle Kit 的开发辅助工具，不会写入 `__drizzle_migrations` 记录，不能替代启动迁移流程；已有数据环境执行 `db:push` 前请确认影响范围。

## 覆盖与定制

Nuxt Layer 的优先级是 **业务项目 > 业务层 > 基座**。因此：

| 想做的事 | 做法 | 是否脱离基座更新 |
|---|---|---|
| 加一个后台页面 | 在 `app/pages/system/xxx/index.vue` 新建 | 否 |
| 加一个接口 | 在服务端目录新建 router 并在项目里合并 | 否 |
| 改主题色 / Logo | 覆盖 `app/app.config.ts`、替换 `public/` 资源 | 否 |
| 改某张页面的文案或布局 | 覆盖同名 `.vue` 文件 | **是**（此后不再收到该文件的基座更新） |

建议优先"新增"而不是"覆盖"。

## 与业务层共存的注意点

- **插件注入只能有一份**：`provide` 的 key 在多层间不可重复，Nuxt 会在第二次注册时抛 `Cannot redefine property`。业务层扩展请用注册表（本层已提供 `registerSysJobHandlers`、`registerUserOnboardHook`、`registerUserMenuItems`）。
- **依赖要单实例**：`vue`、`pinia`、`@trpc/*` 在多包间必须是同一份物理实例，否则 `getActivePinia()` 之类拿不到状态。业务层请用 `peerDependencies`，并保证 `typescript` 版本一致。
- **包内别名**：本层源码统一使用 `#admin/*` 访问自身文件；`~/`、`@/`、`#server`、`#shared` 在 Layer 中都指向**宿主项目**，不能用于跨层引用。

## 文档

- 文档站：[https://nuxtadmin.devitem.top/docs/main](https://nuxtadmin.devitem.top/docs/main)
- 数据迁移：[https://nuxtadmin.devitem.top/docs/main/reference/data-migration](https://nuxtadmin.devitem.top/docs/main/reference/data-migration)

## 许可

[MIT](./LICENSE)
