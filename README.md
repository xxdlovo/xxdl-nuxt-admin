# NuxtAdmin

[English](README.md) | [简体中文](README.zh-CN.md)

A full-stack Nuxt 4 admin system built with Nuxt UI, tRPC, Drizzle ORM, and MySQL.

NuxtAdmin is designed as a practical foundation for internal tools, business management platforms, and backend administration systems. It puts the admin interface, authentication, RBAC permissions, system modules, typed APIs, database access, and startup migrations in one Nuxt application.

The repository is a pnpm monorepo with a reusable base layer (`admin-core`), an optional trade/e-commerce layer (`admin-trade`), a demo host application (`apps/demo`), and a minimal host example (`apps/playground`).

> Recommended Node.js version: `22.20.2` · Package manager: `pnpm 10.30.2`

## Demo

- Demo address 1: https://nuxtadmin.devitem.top/
- Demo address 2: https://xxdl-nuxt-admin.vercel.app/
- Account: `admin`
- Password: `adminadmin`

The demo environment is read-only for destructive business operations. Editing and deleting data will return: `Operation not allowed in demo environment`.

## Preview

![Dashboard](apps/demo/public/images/dashboard.png)

![User management](apps/demo/public/images/users_manager.png)

![Role management](apps/demo/public/images/role_manager.png)

![Menu management](apps/demo/public/images/menu_list.png)

### More screenshots

| | |
| --- | --- |
| ![Add user role](apps/demo/public/images/user_add_role.png) | ![Role menu manager](apps/demo/public/images/role_menu_manager.png) |
| ![Role button manager](apps/demo/public/images/role_button_manager.png) | ![Menu add button](apps/demo/public/images/menu_add_button.png) |
| ![Edit notice](apps/demo/public/images/edit_system_notice.png) | ![Add OSS config](apps/demo/public/images/add_oss_config.png) |
| ![System log list](apps/demo/public/images/system_log_list.png) | ![Cron job list](apps/demo/public/images/corn_list.png) |
| ![Custom fields](apps/demo/public/images/custom_fields.png) | ![Custom layouts](apps/demo/public/images/custom_layouts.png) |
| ![Custom colors](apps/demo/public/images/custom_colors.png) | |

## Features

### Architecture

- **Layered Nuxt architecture**: `packages/admin-core` is a reusable base layer; `packages/admin-trade` is an optional layer that extends it; host applications with a minimal `nuxt.config.ts`.
- **Full-stack Nuxt application**: frontend pages and server APIs live in one project and one build artifact.
- **Type-safe API calls** through tRPC and `trpc-nuxt`.
- **Shared DTO validation** with Zod schemas used by both frontend forms and server endpoints.

### Authentication & security

- Username/password authentication with server-side sessions via `nuxt-auth-utils`.
- Captcha, failed-login lockout, online sessions, and force logout support.
- RBAC permission model covering users, roles, menus, routes, data scopes, and button-level permissions.
- Login and task rate limiting, repeat-submit protection, XSS sanitization, and unified error handling.
- Demo environment protection: mutations are rejected in read-only demo mode.

### System modules

- User, role, menu, department, post, dictionary, and system configuration management.
- Notice management with rich-text editing and XSS cleaning.
- OSS file and storage provider configuration (Aliyun / AWS / Tencent Cloud).
- System operation logs, login logs, scheduled jobs, and job logs.
- System monitoring for runtime, cache, and MySQL connection pool statistics.
- Excel import/export for users, roles, posts, logs, and job logs.
- OAuth account and provider configuration.
- Personal center with profile, avatar upload, and password management.

### Optional trade layer

- Member levels, entitlements/quotas, wallets, recharge records, balance freezes, balance logs, and coupons.
- Goods/services, member-level pricing, and orders.
- Pluggable payment channels, payment orders, payment notify logs, and a built-in scan-to-pay flow.
- Optional admin menu and permission data grouped under the trade module.

### Database & migrations

- MySQL access through Drizzle ORM (`mysql2`).
- **Automatic startup SQL migrations**: on application startup, registered modules' `sql/` directories are scanned and pending SQL migrations are executed automatically before business requests are served.
- Each module registers its SQL directory in its own `nuxt.config.ts` under `runtimeConfig.sqlMigrations.modules`; `admin-core` does not hardcode other modules.
- Every migration is a pair of `NNNname.sql` and `NNNname.json` files. JSON contains display metadata (`title`, `description`, `type`, `timestamp`, `hash`); `type` is `init` (full first-time initialization) or `normal` (incremental migration).
- Applied migrations are tracked in `__drizzle_migrations` by `(module, seq)`; module dependencies are resolved by `dependsOn` ordering.
- Built-in `StartupGate` loading/upgrade screen with progress, logs, and backend-enforced detail access (`system:startup:detail` permission or admin in production; local development can view details directly).
- Existing databases with data can be adopted by creating `__drizzle_migrations` and marking already-initialized `001init` scripts as applied; see [Data migration](apps/demo/doc/main/7.reference/8.data-migration.md).

### Frontend experience

- Nuxt UI 4 + Tailwind CSS 4, with reusable `U*` components.
- Dashboard with statistics, ECharts charts, notices, activity, and shortcuts.
- Table pagination, search, batch actions, column settings, inline actions, and mobile-friendly layouts.
- Multiple layout modes, theme customization, dark/light mode, and configurable theme colors.
- Multilingual support with `nuxt-i18n-micro`.

### Documentation & AI-friendly assets

- Built-in documentation site powered by Nuxt Content 3 + MDC at `/docs/main`.
- AI-readable endpoints: `/llms.txt` (index) and `/llms-full.txt` (full raw documentation), plus `/raw/<path>.md` for single documents.
- In-app module generation guide for adding business modules: V1 manual workflow and V2 AI-assisted codegen tooling.

## Tech Stack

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
- MySQL (`mysql2`)
- nuxt-auth-utils
- nuxt-i18n-micro
- nuxt-echarts
- @nuxt/content + @nuxtjs/mdc + nuxt-llms
- Vitest

## Project Structure

Only representative files are shown below. Repeated system modules follow the same pattern.

```text
.
|-- apps/
|   |-- demo/                  # Demo site + documentation site (host app)
|   |   |-- app/
|   |   |-- server/
|   |   |-- doc/main/          # Documentation source (getting-started, handbooks, features, reference, ...)
|   |   `-- nuxt.config.ts
|   `-- playground/            # Minimal host example
|-- packages/
|   |-- admin-core/            # Reusable base layer
|   |   |-- app/               # Pages, layouts, components, composables, locales, stores
|   |   |   `-- components/
|   |   |-- server/            # tRPC routers, middleware, Drizzle, tasks, API routes, startup migrations
|   |   |-- shared/            # Zod schemas, DTOs, constants, types
|   |   |-- sql/               # 001init.sql + 001init.json (migration source)
|   |   `-- nuxt.config.ts     # Layer config, module registration, runtimeConfig defaults
|   `-- admin-trade/           # Optional trade/e-commerce layer
|       |-- server/            # Trade domain services, routers, jobs, payment adapters
|       |-- shared/            # Trade schemas and DTOs
|       |-- sql/               # 001init.sql + 001init.json
|       `-- nuxt.config.ts
|-- scripts/                   # Layer/docs checks, codegen helpers
|-- package.json
`-- pnpm-workspace.yaml
```

## Quick Start

Requirements:

- Node.js `22.20.2` (recommended)
- `pnpm` (see `packageManager` in root `package.json`)
- MySQL 8

Install dependencies:

```bash
pnpm install
```

Configure the environment:

```bash
cp apps/demo/.env.example apps/demo/.env
```

Set database connection values (`DB_HOST`, `DB_DATABASE`, `DB_USER`, `DB_PASSWORD`, or `DATABASE_URL`), the application secret (`NUXT_APP_SECRET`), and the public site URL (`NUXT_PUBLIC_SITE_URL`) in `apps/demo/.env`. `NUXT_APP_SECRET` is required in production and is shared by Nuxt sessions, captcha signing, remembered login and codegen short-lived tokens. `NUXT_PUBLIC_SITE_URL` is used by canonical URLs, sitemap, Open Graph and `llms.txt`; it can be left empty for local development (defaults to `http://localhost:3001`), but is required for production builds. See `apps/demo/.env.example` for all available environment variables.

Start the development server:

```bash
pnpm dev
```

On an empty database, startup automatically runs:

1. `packages/admin-core/sql/001init.sql`
2. `packages/admin-trade/sql/001init.sql` (when the trade layer is installed)

Then you can log in with the default account:

```text
Account: admin
Password: adminadmin
```

No manual SQL import or separate seed script is required. While the startup migration check is running, pages show an upgrade/loading screen and a status API before the application becomes ready.

> **Existing database with data?** Do not run `init` scripts against it: create `__drizzle_migrations` and mark the already-applied `001init` rows as applied first. See [Data migration](apps/demo/doc/main/7.reference/8.data-migration.md) for the exact SQL and how to add new `normal` migrations.

## Common Commands

| Command | Description |
| --- | --- |
| `pnpm install` | Install workspace dependencies |
| `pnpm dev` / `pnpm dev:demo` | Start the demo application (`apps/demo`) in development mode |
| `pnpm dev:playground` | Start the minimal host example (`apps/playground`) |
| `pnpm build` | Build the demo application |
| `pnpm build:playground` | Build the playground application |
| `pnpm preview` | Preview the production build |
| `pnpm generate` | Generate static site output |
| `pnpm typecheck` | Run Nuxt typecheck across workspace packages |
| `pnpm check:layers` | Validate layer architecture contracts |
| `pnpm check:docs` | Validate documentation links, navigation, and file references |
| `pnpm test:guards` | Run admin guard tests |
| `pnpm db:push` | Push Drizzle schema to the database |
| `pnpm db:pull` | Pull Drizzle schema from the database |
| `pnpm db:generate` | Generate Drizzle migration files |

## Database Migrations

The application has a built-in startup migration system:

- Modules register their SQL directories in `nuxt.config.ts` with `runtimeConfig.sqlMigrations.modules` (`dir`, `order`, `dependsOn`).
- SQL files use the `NNNname.sql` + same-name `NNNname.json` convention.
- JSON metadata: `title`, `description`, `type` (`init` or `normal`), `timestamp`, and `hash` (SHA-256 of the SQL file bytes).
- Migrations run in module dependency order and are tracked in `__drizzle_migrations` with `(module, seq)` uniqueness.
- Startup progress is exposed through a loading screen and status/detail endpoints; local development can view details and logs directly, while production requires an admin or the `system:startup:detail` permission.

Full guide, JSON examples, existing-database SQL statements, and maintenance rules: [Data migration](apps/demo/doc/main/7.reference/8.data-migration.md).

## Documentation

- Documentation source: [`apps/demo/doc/main/`](apps/demo/doc/main/)
- Documentation site: `/docs/main`
- AI-readable index: `/llms.txt`
- Full documentation: `/llms-full.txt`

Run `pnpm check:docs` after editing documentation to check links, `.navigation.yml` structure, and referenced source paths.

## Code Generation

The project includes a module generation guide: [`apps/demo/doc/main/4.new-module/`](apps/demo/doc/main/4.new-module/).

Use it when adding a new business module after the database table has been created. A typical prompt is:

```text
我已建好 <table_name> 表，模块名 <module>，业务名 <BusinessName>，请根据 apps/demo/doc/main/4.new-module/ 帮我生成代码。
```

Examples:

```text
我已建好 demo 表，模块名 demo，业务名 Demo，请根据 apps/demo/doc/main/4.new-module/ 帮我生成代码。
```

```text
我已建好 sys_user 表，模块名 system/user，业务名 SysUser，请根据 apps/demo/doc/main/4.new-module/ 帮我生成代码。
```

The guide covers Drizzle schema generation, shared Zod DTOs, repository/service/router files, tRPC registration, frontend pages, search forms, operation modals, i18n keys, and RBAC permission codes.

## Scheduled Jobs

The scheduled job module includes:

- `sys_job` and `sys_job_log` database schemas.
- Job list and job-log admin pages.
- Cron expression validation.
- `Asia/Shanghai` timezone support.
- Job status and running status fields.
- Manual "run now" execution.
- Due-job dispatching through Nitro tasks.
- Job handler registration.
- Execution result and error logging.
- Built-in examples such as old-log cleanup and a reserved demo reset handler.

## Reference

- [SoybeanJS](https://soybeanjs.cn/)

## Project Description

A full-stack Nuxt 4 admin system built with Nuxt UI, tRPC, Drizzle ORM, and MySQL, featuring layered architecture, authentication, RBAC permissions, system and trade modules, automatic startup SQL migrations, multilingual support, theme customization, AI-friendly documentation, and a documented module generation workflow.
