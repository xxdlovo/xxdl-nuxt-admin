# xxdl-admin-trade

[`xxdl-admin-core`](https://www.npmjs.com/package/xxdl-admin-core) 的**可选电商业务层**（Nuxt Layer）。

在系统管理基座之上提供会员、商品、订单、支付、钱包、优惠券、等级、充值、配额与履约能力，并按电商场景覆盖了后台首页看板。

## 特性

- 会员体系：会员等级、成长与等级价格、会员档案、能力/配额目录、等级矩阵
- 钱包与资金：余额、赠送金批次、充值单、余额流水、冻结单、对账与一致性处理
- 营销能力：优惠码、邀请码、优惠券与使用记录
- 商品与订单：商品/服务、会员等级价、订单、支付后交付、订单过期关闭任务
- 支付能力：多渠道支付配置、支付单、异步回调日志、扫码支付、渠道密钥 AES-256-GCM 加密
- 后台页面：会员、等级、优惠券、钱包、充值、商品、订单、支付渠道、支付单、回调日志、商城、我的订单
- 与基座自动集成：定时任务、用户建档钩子、顶栏用户菜单入口
- 自动 SQL 迁移：依赖 `admin-core` 的迁移完成后自动执行本层 `sql/` 目录

## 依赖关系

```text
业务项目  →  xxdl-admin-trade  →  xxdl-admin-core
```

引入本层时会**自动带上基座**（`xxdl-admin-core` 是本层的依赖），不需要再单独写一次 `extends`。

## 安装

```bash
pnpm add -D xxdl-admin-trade
```

## 使用

```ts
// nuxt.config.ts
export default defineNuxtConfig({
  extends: ['xxdl-admin-trade']
})
```

只需要系统管理、不需要电商能力时，改为 `extends: ['xxdl-admin-core']` 即可。

与基座一样，电商后台页面依赖浏览器环境（localStorage/主题等）。如果宿主只有后台页面，可以设置 `ssr: false`；如果同时有需要 SEO 的公开页面（如文档站、落地页），保持顶层默认 SSR，并用 `routeRules` 让后台保持 SPA：

```ts
export default defineNuxtConfig({
  extends: ['xxdl-admin-trade'],
  routeRules: {
    '/**': { ssr: false },
    '/': { ssr: true },
    '/docs/**': { ssr: true }
  }
})
```

## 数据库初始化与迁移

本层不再要求手动执行历史建表/菜单脚本。数据库初始化由应用启动时的迁移系统自动完成：

1. 首次启动、数据库为空时，先执行 `admin-core` 的 `packages/admin-core/sql/001init.sql`；
2. 再执行本层的 `packages/admin-trade/sql/001init.sql`（`dependsOn: ['admin-core']`）；
3. 本层初始化脚本负责创建会员、商品、订单、支付、钱包等业务表，并写入对应的菜单、权限、定时任务和示例数据。

默认管理员账号来自 `admin-core`：

```text
账号：admin
密码：adminadmin
```

部署前请修改默认密码。

### 已有数据的数据库

如果数据库已经存在业务表，不能直接执行 `001init.sql`（会重建表并清空数据）。需要先创建 `__drizzle_migrations`，并将已经执行过的 `admin-core` / `admin-trade` 初始化记录标记为已应用，再重启应用。完整 SQL 和操作步骤见：

- [数据迁移文档](https://nuxtadmin.devitem.top/docs/main/reference/data-migration)

### 新增业务迁移

不要在已经执行的 `001init.sql` 上直接追加变更，也不要修改已执行迁移的 SQL 内容。新增业务表或字段时，在本层 `sql/` 目录增加下一个序号的迁移文件：

```text
packages/admin-trade/sql/002xxx.sql
packages/admin-trade/sql/002xxx.json
```

JSON 示例：

```json
{
  "title": "新增业务表",
  "description": "已有库增量迁移",
  "type": "normal",
  "timestamp": 1798121323826,
  "hash": "SQL 文件内容的 SHA-256"
}
```

- `type` 只有 `init` 和 `normal`；
- 执行记录按 `(module, seq)` 写入 `__drizzle_migrations`；
- 修改 SQL 后必须更新 `hash`，否则启动校验会失败；
- 新模块可通过 `runtimeConfig.sqlMigrations.modules` 登记自己的 `sql/` 目录和 `dependsOn`。

启动迁移期间页面会显示升级/加载页；迁移失败时服务保持运行但业务请求被门禁拦截，修复后重启进程重试。运维详情权限码为 `system:startup:detail`。

## 支付配置

支付渠道密钥使用 AES-256-GCM 加密存储，需要提供一个 32 字节主密钥（base64 或 64 位 hex）：

```dotenv
NUXT_PAY_CONFIG_KEY=<your-32-byte-key>
```

未配置时，非支付相关功能不受影响。

支付渠道异步回调入口位于 `server/api/pay/notify/[channel].post.ts`，部署时需要确保公网回调地址可访问并能正确配置到支付渠道。

## 本层做了什么

| 位置 | 内容 |
|---|---|
| `app/pages/system/` | 会员、会员等级、优惠券、余额流水、冻结、充值、钱包、商品、订单、支付渠道、支付单、回调日志、商城、我的订单 |
| `server/trade-router/` | 交易领域 tRPC router 与领域服务（商品、订单、支付、会员、钱包等） |
| `server/api/pay/notify/[channel].post.ts` | 支付渠道异步回调入口 |
| `server/plugins/admin-trade.ts` | 向基座注册定时任务与用户建档钩子 |
| `server/api/trpc/[trpc].ts` | **覆盖**基座 handler，注册「基座 + 电商」合并后的路由 |
| `server/trpc/routers.ts` | 用 `t.mergeRouters` 合并两层路由 |
| `server/drizzle/schema/` | 电商域表定义（`#trade/server/drizzle/schema` 会 re-export 基座的表） |
| `sql/001init.sql` + `sql/001init.json` | 本层初始化迁移 |

## 与基座的协作方式

本层不修改基座代码，全部通过基座预留的扩展点接入：

```ts
// server/plugins/admin-trade.ts
registerSysJobHandlers(tradeJobHandlers)          // 定时任务
registerUserOnboardHook(async (ctx, payload) => {  // 注册/首登后开通会员档案
  await memberService(ctx.db).onboard({ ... })
})
```

顶栏用户菜单里的「钱包 / 商城 / 我的订单」入口也通过 `registerUserMenuItems` 注册，而不是覆盖基座的组件。

## 定制

优先级为 **业务项目 > 本层 > 基座**，因此本层可以覆盖基座的页面（如 `/system/home` 看板），业务项目同样可以覆盖本层的页面。

## 文档

- 文档站：[https://nuxtadmin.devitem.top/docs/main](https://nuxtadmin.devitem.top/docs/main)
- 交易模块：[https://nuxtadmin.devitem.top/docs/main/trade/overview](https://nuxtadmin.devitem.top/docs/main/trade/overview)
- 数据迁移：[https://nuxtadmin.devitem.top/docs/main/reference/data-migration](https://nuxtadmin.devitem.top/docs/main/reference/data-migration)

## 许可

[MIT](./LICENSE)
