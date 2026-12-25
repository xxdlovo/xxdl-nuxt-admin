# NuxtAdmin

[English](README.md) | [简体中文](README.zh-CN.md)

NuxtAdmin 是一个基于 Nuxt 4、Nuxt UI、tRPC、Drizzle ORM 和 MySQL 构建的全栈后台管理系统。

它适合作为内部工具、业务管理平台和后台系统的基础工程。项目把后台界面、登录认证、RBAC 权限、系统模块、类型安全 API、数据库访问和启动迁移放在同一个 Nuxt 应用中，方便二次开发和持续扩展。

仓库采用 pnpm monorepo 结构：可复用的基座层（`admin-core`）、可选的电商/交易层（`admin-trade`）、演示应用（`apps/demo`）和最小接入示例（`apps/playground`）。

> 推荐 Node.js 版本：`22.20.2` · 包管理器：`pnpm 10.30.2`

## 演示

- 演示地址 1：https://nuxtadmin.devitem.top/
- 演示地址 2：https://xxdl-nuxt-admin.vercel.app/
- 账号：`admin`
- 密码：`adminadmin`

演示环境会限制具有破坏性的业务操作。编辑和删除数据会返回：`Operation not allowed in demo environment`（演示环境不允许操作）。

## 预览

![仪表盘](apps/demo/public/images/dashboard.png)

![用户管理](apps/demo/public/images/users_manager.png)

![角色管理](apps/demo/public/images/role_manager.png)

![菜单管理](apps/demo/public/images/menu_list.png)

### 更多截图

| | |
| --- | --- |
| ![用户分配角色](apps/demo/public/images/user_add_role.png) | ![角色菜单权限](apps/demo/public/images/role_menu_manager.png) |
| ![角色按钮权限](apps/demo/public/images/role_button_manager.png) | ![菜单新增按钮](apps/demo/public/images/menu_add_button.png) |
| ![编辑通知公告](apps/demo/public/images/edit_system_notice.png) | ![新增 OSS 配置](apps/demo/public/images/add_oss_config.png) |
| ![系统日志列表](apps/demo/public/images/system_log_list.png) | ![定时任务列表](apps/demo/public/images/corn_list.png) |
| ![自定义字段](apps/demo/public/images/custom_fields.png) | ![自定义布局](apps/demo/public/images/custom_layouts.png) |
| ![自定义主题色](apps/demo/public/images/custom_colors.png) | |

## 功能特性

### 架构

- **分层 Nuxt 架构**：`packages/admin-core` 是可复用的基座层；`packages/admin-trade` 是可选的业务扩展层；宿主应用只需要很薄的 `nuxt.config.ts` 和少量页面配置。
- **Nuxt 全栈应用**：前端页面和服务端 API 位于同一个项目、同一个构建产物中。
- **类型安全 API**：基于 tRPC 和 `trpc-nuxt`，前端调用自带类型推断。
- **共享 DTO 校验**：Zod Schema 同时用于前端表单和后端接口。
- **模块化扩展**：新业务层可以通过扩展点和 SQL 迁移登记接入，无需修改基座。

### 认证与安全

- 用户名/密码认证与 `nuxt-auth-utils` 服务端会话。
- 图形验证码、登录失败锁定、在线会话和强制下线。
- RBAC 权限模型：用户、角色、菜单、路由、数据范围和按钮级权限。
- 登录/任务限流、防重复提交、XSS 清洗和统一错误处理。
- 演示环境只读保护：开启后拒绝所有变更类操作。

### 系统模块

- 用户、角色、菜单、部门、岗位、字典和系统配置管理。
- 通知公告管理，支持富文本编辑与 XSS 清洗。
- OSS 文件与存储配置管理（阿里云 / AWS / 腾讯云）。
- 系统操作日志、登录日志、定时任务与任务日志。
- 系统监控：运行状态、缓存指标和 MySQL 连接池统计。
- 用户、角色、岗位、日志和任务日志的 Excel 导入导出。
- 第三方登录账号与配置（OAuth）。
- 个人中心：资料、头像上传与密码管理。

### 可选交易层

- 会员等级、能力配额、钱包、充值记录、余额冻结、余额流水和优惠码。
- 商品/服务、会员等级价和订单。
- 可插拔支付渠道、支付单、回调日志和扫码支付流程。
- 交易模块自带菜单与权限初始化数据。

### 数据库与迁移

- 基于 Drizzle ORM（`mysql2`）访问 MySQL。
- **启动时自动 SQL 迁移**：应用启动时自动扫描各模块登记的 `sql/` 目录，并在业务请求处理前执行未执行的 SQL 迁移。
- 每个模块在自己的 `nuxt.config.ts` 中通过 `runtimeConfig.sqlMigrations.modules` 登记 SQL 目录，`admin-core` 不硬编码其它模块。
- 迁移文件为 `NNNname.sql` + 同名 `NNNname.json`。JSON 包含 `title`、`description`、`type`、`timestamp`、`hash` 字段；`type` 只有 `init`（首次初始化重建）和 `normal`（普通增量迁移）两种。
- 执行记录保存在 `__drizzle_migrations`，按 `(module, seq)` 唯一；模块之间通过 `dependsOn` 拓扑排序。
- 内置启动加载/升级界面（`StartupGate`），展示进度、日志和任务顺序；详情后端鉴权，生产环境需要管理员或权限码 `system:startup:detail`，本地开发环境可直接查看。
- 已有数据的系统需要先创建 `__drizzle_migrations` 并标记已执行过的 `001init`；具体 SQL 和新增 `normal` 迁移方式见[数据迁移](apps/demo/doc/main/7.reference/8.data-migration.md)。

### 前端体验

- Nuxt UI 4 + Tailwind CSS 4，优先使用 `U*` 组件。
- 仪表盘包含统计卡片、ECharts 图表、通知、动态和快捷入口。
- 表格分页、搜索、批量操作、列设置、行内操作和移动端适配。
- 多种布局模式、主题定制、明暗模式和主题色配置。
- 基于 `nuxt-i18n-micro` 的多语言支持。

### 文档站与 AI 友好内容

- 内置文档站，使用 Nuxt Content 3 + MDC，访问路径 `/docs/main`。
- 面向 AI 的文档入口：`/llms.txt`（索引）、`/llms-full.txt`（完整原始文档）以及 `/raw/<path>.md`（单篇原文）。
- 内置模块生成指南：V1 手工流程和 V2 AI 辅助代码生成工具。

## 技术栈

- Nuxt 4
- Vue 3
- TypeScript
- Nuxt UI 4
- Tailwind CSS 4
- Pinia
- Vue Router
- tRPC / trpc-nuxt
- Zod
- Drizzle ORM
- MySQL（`mysql2`）
- nuxt-auth-utils
- nuxt-i18n-micro
- nuxt-echarts
- @nuxt/content + @nuxtjs/mdc + nuxt-llms
- Vitest

## 项目结构

下面只展示代表性文件。同类型的系统模块采用相同模式。

```text
.
|-- apps/
|   |-- demo/                  # 演示站 + 文档站（宿主应用）
|   |   |-- app/
|   |   |-- server/
|   |   |-- doc/main/          # 文档源文件（快速开始、手册、功能、参考等）
|   |   `-- nuxt.config.ts
|   `-- playground/            # 最小接入示例
|-- packages/
|   |-- admin-core/            # 可复用的基座层
|   |   |-- app/               # 页面、布局、组件、组合式函数、语言包、Store
|   |   |-- server/            # tRPC、中间件、Drizzle、定时任务、API、启动迁移
|   |   |-- shared/            # Zod Schema、DTO、常量、类型
|   |   |-- sql/               # 001init.sql + 001init.json
|   |   `-- nuxt.config.ts     # Layer 配置、模块登记、runtimeConfig 默认值
|   `-- admin-trade/           # 可选交易/电商层
|       |-- server/            # 交易领域服务、路由、任务、支付适配器
|       |-- shared/            # 交易 Schema 与 DTO
|       |-- sql/               # 001init.sql + 001init.json
|       `-- nuxt.config.ts
|-- scripts/                   # 分层检查、文档检查、代码生成辅助脚本
|-- package.json
`-- pnpm-workspace.yaml
```

## 快速开始

环境要求：

- Node.js `22.20.2`（推荐）
- `pnpm`（版本见根 `package.json` 的 `packageManager` 字段）
- MySQL 8

安装依赖：

```bash
pnpm install
```

配置环境变量：

```bash
cp apps/demo/.env.example apps/demo/.env
```

在 `apps/demo/.env` 中配置数据库连接（`DB_HOST`、`DB_DATABASE`、`DB_USER`、`DB_PASSWORD`，或 `DATABASE_URL`）、应用密钥（`NUXT_APP_SECRET`）以及站点公开地址（`NUXT_PUBLIC_SITE_URL`）。`NUXT_APP_SECRET` 生产环境必填，同时用于 Nuxt session、验证码签名、“记住我”和代码生成短期令牌。`NUXT_PUBLIC_SITE_URL` 用于 canonical、sitemap、Open Graph 和 `llms.txt`；本地开发可留空（默认 `http://localhost:3001`），生产构建必须设置。全部环境变量可参考 `apps/demo/.env.example`。

启动开发服务：

```bash
pnpm dev
```

在空数据库上，启动时会自动执行：

1. `packages/admin-core/sql/001init.sql`
2. `packages/admin-trade/sql/001init.sql`（安装交易层时）

启动完成后可使用默认账号登录：

```text
账号：admin
密码：adminadmin
```

不需要手动导入 SQL 文件，也不需要单独的种子管理员脚本。启动迁移检查期间页面会显示升级/加载界面，迁移完成后自动进入系统。

> **已有数据的数据库？** 不要直接执行 `init` 初始化脚本：请先创建 `__drizzle_migrations` 表，并把已经执行过的 `001init` 标记为已应用。完整 SQL 与新增 `normal` 迁移的做法见[数据迁移](apps/demo/doc/main/7.reference/8.data-migration.md)。

## 常用命令

| 命令 | 说明 |
| --- | --- |
| `pnpm install` | 安装 workspace 依赖 |
| `pnpm dev` / `pnpm dev:demo` | 启动演示应用（`apps/demo`）开发服务 |
| `pnpm dev:playground` | 启动最小接入示例（`apps/playground`） |
| `pnpm build` | 构建演示应用 |
| `pnpm build:playground` | 构建 playground 应用 |
| `pnpm preview` | 预览生产构建产物 |
| `pnpm generate` | 生成静态站点输出 |
| `pnpm typecheck` | 工作区类型检查 |
| `pnpm check:layers` | 校验 layer 架构约束 |
| `pnpm check:docs` | 校验文档链接、导航和源码路径引用 |
| `pnpm test:guards` | 运行后台保护测试 |
| `pnpm db:push` | 将 Drizzle Schema 推送到数据库 |
| `pnpm db:pull` | 从数据库反向生成 Drizzle Schema |
| `pnpm db:generate` | 生成 Drizzle 迁移文件 |

## 数据迁移

系统内置启动时自动迁移机制：

- 各模块在自己的 `nuxt.config.ts` 中通过 `runtimeConfig.sqlMigrations.modules` 登记 SQL 目录（`dir`、`order`、`dependsOn`）。
- 迁移文件采用 `NNNname.sql` + 同名 `NNNname.json` 结构。
- JSON 元数据包含 `title`、`description`、`type`（`init` 或 `normal`）、`timestamp` 和 `hash`（SQL 文件字节内容的 SHA-256）。
- 迁移按模块依赖顺序执行，执行记录写入 `__drizzle_migrations`，按 `(module, seq)` 唯一。
- 启动进度通过加载界面和状态/详情接口展示；本地开发环境可直接查看详情和日志，生产环境需要管理员或拥有 `system:startup:detail` 权限码。

完整说明、JSON 示例、已有数据库接入 SQL 和维护规则见：[数据迁移](apps/demo/doc/main/7.reference/8.data-migration.md)。

## 文档

- 文档源文件：[`apps/demo/doc/main/`](apps/demo/doc/main/)
- 文档站点：`/docs/main`
- AI 可读索引：`/llms.txt`
- 完整文档：`/llms-full.txt`

修改文档后运行 `pnpm check:docs`，检查站点链接、`.navigation.yml` 结构和引用的源码路径。

## 代码生成

项目提供了模块生成指南：[`apps/demo/doc/main/4.new-module/`](apps/demo/doc/main/4.new-module/)。

当你已经创建好数据库表，并准备新增业务模块时，可以按下面的提示词让 AI 生成代码：

```text
我已建好 <table_name> 表，模块名 <module>，业务名 <BusinessName>，请根据 apps/demo/doc/main/4.new-module/ 帮我生成代码。
```

示例：

```text
我已建好 demo 表，模块名 demo，业务名 Demo，请根据 apps/demo/doc/main/4.new-module/ 帮我生成代码。
```

```text
我已建好 sys_user 表，模块名 system/user，业务名 SysUser，请根据 apps/demo/doc/main/4.new-module/ 帮我生成代码。
```

该指南覆盖 Drizzle Schema 生成、共享 Zod DTO、Repository、Service、Router、tRPC 注册、前端页面、搜索表单、操作弹窗、i18n key 和 RBAC 权限码。

## 定时任务

定时任务模块包含：

- `sys_job` 和 `sys_job_log` 数据库结构。
- 任务列表和任务日志后台页面。
- Cron 表达式校验。
- `Asia/Shanghai` 时区支持。
- 任务状态和运行状态字段。
- 手动立即执行。
- 通过 Nitro tasks 分发到期任务。
- 任务处理器注册。
- 执行结果和错误日志记录。
- 内置旧日志清理、演示数据重置占位处理器等示例。

## 参考项目

- [SoybeanJS](https://soybeanjs.cn/)

## 项目描述

NuxtAdmin 是一个基于 Nuxt UI、tRPC、Drizzle ORM 和 MySQL 构建的 Nuxt 4 全栈后台管理系统，包含分层架构、登录认证、RBAC 权限、系统与交易模块、启动自动 SQL 迁移、多语言、主题定制、AI 友好文档和模块生成规范。
