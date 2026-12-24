-- ============================================================================
-- xxdl-admin-trade 初始化脚本（依赖 admin-core 初始脚本）
--
-- 执行顺序：先执行 packages/admin-core/sql/001init.sql，再执行本文件。
-- 重建式：会 DROP 交易表并清空数据，仅用于全新初始化；已有业务数据的库不要重跑。
-- 本文件含 trade 模块的菜单/角色授权（写入 core 的 sys_menu / sys_role_menu 表）、
-- 内置定时任务（sys_job）、会员等级与能力、支付渠道（敏感配置已置空）、示例商品。
-- 模块：admin-trade（19 张表）；依赖 core 已建好 sys_menu / sys_role_menu / sys_job 表
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ============================================================================
-- 表结构
-- ============================================================================

DROP TABLE IF EXISTS `sys_goods`;
CREATE TABLE `sys_goods` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `name` varchar(100) NOT NULL COMMENT '商品名称',
  `subtitle` varchar(200) DEFAULT NULL COMMENT '副标题/卖点',
  `cover` varchar(500) DEFAULT NULL COMMENT '封面图URL',
  `price` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '基础价(元)，会员未配等级价时使用',
  `stock` int NOT NULL DEFAULT '0' COMMENT '库存(不限库存时忽略)',
  `unlimited_stock` tinyint NOT NULL DEFAULT '0' COMMENT '是否不限库存: 0-否, 1-是',
  `sales_count` int NOT NULL DEFAULT '0' COMMENT '累计销量(支付完成后累加)',
  `type` varchar(20) NOT NULL DEFAULT 'virtual' COMMENT '类型: virtual-虚拟物品, service-人工服务, physical-实物(预留)',
  `service_notice` varchar(500) DEFAULT NULL COMMENT '服务类下单提示/交付说明(仅 service 使用)',
  `detail` text COMMENT '商品详情',
  `sort_order` int DEFAULT '0' COMMENT '显示排序',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-下架, 1-上架',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  KEY `idx_goods_status` (`status`,`is_deleted`,`sort_order`),
  KEY `idx_goods_type` (`type`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='商品与服务';

DROP TABLE IF EXISTS `sys_goods_level_price`;
CREATE TABLE `sys_goods_level_price` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `goods_id` varchar(36) NOT NULL COMMENT '商品ID(sys_goods.id)',
  `level_id` varchar(36) NOT NULL COMMENT '会员等级ID(sys_member_level.id)',
  `price` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '该等级专属价(元)',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_goods_level` (`goods_id`,`level_id`),
  KEY `idx_goods_level_goods` (`goods_id`,`is_deleted`),
  KEY `idx_goods_level_level` (`level_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='商品等级价';

DROP TABLE IF EXISTS `sys_member`;
CREATE TABLE `sys_member` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `user_id` varchar(36) NOT NULL COMMENT '会员用户ID(sys_user.id)',
  `level_id` varchar(36) DEFAULT NULL COMMENT '会员等级ID',
  `level_changed_at` timestamp NULL DEFAULT NULL COMMENT '等级变更时间',
  `level_remark` varchar(255) DEFAULT NULL COMMENT '等级变更原因',
  `invite_code` varchar(20) NOT NULL COMMENT '本人邀请码',
  `inviter_id` varchar(36) DEFAULT NULL COMMENT '上级用户ID(仅单级)',
  `invite_code_id` varchar(36) DEFAULT NULL COMMENT '注册时使用的邀请码ID',
  `invited_at` timestamp NULL DEFAULT NULL COMMENT '绑定上级时间',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '当前等级到期时间；NULL 表示永不过期（长期/默认等级）',
  `level_start_at` timestamp NULL DEFAULT NULL COMMENT '当前等级生效时间',
  `level_source` varchar(20) DEFAULT NULL COMMENT '等级来源：manual/open/renew/upgrade/default/auto_expire',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_user` (`user_id`),
  UNIQUE KEY `uk_member_invite_code` (`invite_code`),
  KEY `idx_member_inviter` (`inviter_id`),
  KEY `idx_member_level` (`level_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员档案';

DROP TABLE IF EXISTS `sys_member_balance_log`;
CREATE TABLE `sys_member_balance_log` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `user_id` varchar(36) NOT NULL COMMENT '会员用户ID',
  `account` varchar(20) NOT NULL COMMENT '账户: recharge-充值金, gift-赠送金',
  `direction` varchar(10) NOT NULL COMMENT '方向: in-收入, out-支出',
  `amount` decimal(12,2) NOT NULL COMMENT '发生金额(正数)',
  `balance_before` decimal(12,2) NOT NULL COMMENT '发生前余额',
  `balance_after` decimal(12,2) NOT NULL COMMENT '发生后余额',
  `biz_type` varchar(30) NOT NULL COMMENT '业务类型: recharge/register_bonus/gift_system/gift_campaign/adjust/consume_freeze/consume_confirm/consume_release/consume_expire/gift_expire/level_open',
  `biz_no` varchar(64) NOT NULL COMMENT '业务单号',
  `dedup_key` varchar(128) NOT NULL COMMENT '幂等键(唯一)',
  `operator_id` varchar(36) DEFAULT NULL COMMENT '操作人ID(手工调账等后台操作)',
  `reason` varchar(255) DEFAULT NULL COMMENT '原因(手工调账必填)',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_log_dedup` (`dedup_key`),
  KEY `idx_member_log_user` (`user_id`,`created_at`),
  KEY `idx_member_log_biz` (`biz_type`,`biz_no`),
  KEY `idx_member_log_account` (`account`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员余额流水';

DROP TABLE IF EXISTS `sys_member_coupon`;
CREATE TABLE `sys_member_coupon` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `code` varchar(32) NOT NULL COMMENT '优惠码',
  `name` varchar(50) DEFAULT NULL COMMENT '优惠码名称',
  `type` varchar(20) NOT NULL DEFAULT 'amount' COMMENT '类型: amount-固定金额, rate-折扣率',
  `value` decimal(12,2) NOT NULL COMMENT '面值: 固定金额(元) 或 折扣率(0-1, 0.90=九折)',
  `min_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '使用门槛: 订单金额下限',
  `scene` varchar(20) NOT NULL DEFAULT 'all' COMMENT '适用场景: recharge-充值, consume-消费, all-通用',
  `gift_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '附带赠送金(充值场景生效)',
  `valid_from` timestamp NULL DEFAULT NULL COMMENT '生效时间(空=立即)',
  `valid_to` timestamp NULL DEFAULT NULL COMMENT '失效时间(空=永久)',
  `max_use` int NOT NULL DEFAULT '0' COMMENT '总使用次数上限(0=不限)',
  `used_count` int NOT NULL DEFAULT '0' COMMENT '已使用次数',
  `per_user_limit` int NOT NULL DEFAULT '1' COMMENT '每用户可用次数(0=不限)',
  `batch_no` varchar(50) DEFAULT NULL COMMENT '活动批次号(折扣活动标注)',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用, 2-已作废',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_coupon_code` (`code`),
  KEY `idx_member_coupon_scene` (`scene`,`status`,`is_deleted`),
  KEY `idx_member_coupon_batch` (`batch_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员优惠码';

DROP TABLE IF EXISTS `sys_member_coupon_use`;
CREATE TABLE `sys_member_coupon_use` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `coupon_id` varchar(36) NOT NULL COMMENT '优惠码ID',
  `coupon_code` varchar(32) NOT NULL COMMENT '优惠码(冗余便于查询)',
  `user_id` varchar(36) NOT NULL COMMENT '使用人ID',
  `scene` varchar(20) NOT NULL COMMENT '使用场景: recharge/consume',
  `biz_no` varchar(64) NOT NULL COMMENT '业务单号(充值单号/冻结单号)',
  `discount_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '抵扣金额',
  `gift_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '附带赠送金',
  `status` varchar(20) NOT NULL DEFAULT 'locked' COMMENT '状态: locked-已锁定, used-已使用, released-已释放',
  `used_at` timestamp NULL DEFAULT NULL COMMENT '核销时间',
  `released_at` timestamp NULL DEFAULT NULL COMMENT '释放时间',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_coupon_use` (`coupon_id`,`biz_no`),
  KEY `idx_member_coupon_use_user` (`user_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员优惠码使用记录';

DROP TABLE IF EXISTS `sys_member_feature`;
CREATE TABLE `sys_member_feature` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `feature_key` varchar(64) NOT NULL COMMENT '功能键（全局唯一，创建后不可修改；如 class.max / report.export）',
  `name` varchar(50) NOT NULL COMMENT '功能名称（后台展示用；user_show=0 时不向端用户展示）',
  `kind` varchar(10) NOT NULL DEFAULT 'switch' COMMENT '取值类型: switch-开关, quota-配额',
  `unit` varchar(20) DEFAULT NULL COMMENT '配额单位（如 个 / 次 / MB；switch 可空）',
  `group_name` varchar(50) DEFAULT NULL COMMENT '功能分组（后台按组折叠展示）',
  `sort_order` int NOT NULL DEFAULT '0' COMMENT '显示排序（同组内升序）',
  `default_value` int NOT NULL DEFAULT '1' COMMENT '等级未配置时的取值：switch 用 0/1；quota 用 >=0 的额度或 -1 表示不限',
  `resolver_key` varchar(64) DEFAULT NULL COMMENT '配额计量器键：kind=quota 必填且须已注册（多个功能可共用一个计量器，如 studentCount）；kind=switch 必须为空；未填时守卫回退用 feature_key',
  `admin_bypass` tinyint NOT NULL DEFAULT '1' COMMENT '管理员是否绕过: 1-是（开关置 1 / 配额置不限）, 0-否',
  `user_show` tinyint NOT NULL DEFAULT '1' COMMENT '是否向端用户展示: 1-是, 0-否（0 = 仅后端强制，用户侧不显示名称/额度/具体上限）',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_feature_key` (`feature_key`),
  KEY `idx_member_feature_group` (`group_name`,`sort_order`,`is_deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员功能目录（等级能力开关/配额）';

DROP TABLE IF EXISTS `sys_member_freeze`;
CREATE TABLE `sys_member_freeze` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `biz_no` varchar(64) NOT NULL COMMENT '业务单号(由业务模块提供)',
  `user_id` varchar(36) NOT NULL COMMENT '会员用户ID',
  `amount` decimal(12,2) NOT NULL COMMENT '冻结总额',
  `gift_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '其中赠送金',
  `recharge_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '其中充值金',
  `status` varchar(20) NOT NULL DEFAULT 'FROZEN' COMMENT '状态: FROZEN-冻结中, CONFIRMED-已确认实扣, RELEASED-已释放, EXPIRED-超时释放',
  `subject` varchar(200) DEFAULT NULL COMMENT '业务标题',
  `attach` varchar(255) DEFAULT NULL COMMENT '业务附加信息',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '冻结超时时间',
  `confirmed_at` timestamp NULL DEFAULT NULL COMMENT '确认时间',
  `released_at` timestamp NULL DEFAULT NULL COMMENT '释放时间',
  `release_reason` varchar(255) DEFAULT NULL COMMENT '释放原因',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_freeze_biz` (`biz_no`),
  KEY `idx_member_freeze_user` (`user_id`,`status`),
  KEY `idx_member_freeze_expire` (`status`,`expire_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员消费冻结单';

DROP TABLE IF EXISTS `sys_member_gift_grant`;
CREATE TABLE `sys_member_gift_grant` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `user_id` varchar(36) NOT NULL COMMENT '会员用户ID',
  `amount` decimal(12,2) NOT NULL COMMENT '发放金额',
  `remain_amount` decimal(12,2) NOT NULL COMMENT '剩余可用金额',
  `source` varchar(30) NOT NULL COMMENT '来源: register-注册赠金, system-系统赠送, campaign-活动赠送',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '过期时间(空=永久有效)',
  `biz_no` varchar(64) NOT NULL COMMENT '业务单号(幂等键)',
  `status` varchar(20) NOT NULL DEFAULT 'active' COMMENT '状态: active-有效, used-已用完, expired-已过期',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_gift_biz` (`biz_no`),
  KEY `idx_member_gift_user` (`user_id`,`status`,`expire_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员赠送金批次';

DROP TABLE IF EXISTS `sys_member_invite_code`;
CREATE TABLE `sys_member_invite_code` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `code` varchar(20) NOT NULL COMMENT '邀请码',
  `owner_user_id` varchar(36) DEFAULT NULL COMMENT '归属会员ID(空=系统通用码)',
  `source` varchar(30) NOT NULL DEFAULT 'system' COMMENT '来源: system-系统发放, member-会员专属',
  `max_use` int NOT NULL DEFAULT '0' COMMENT '最大使用次数(0=不限)',
  `used_count` int NOT NULL DEFAULT '0' COMMENT '已使用次数',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '过期时间(空=永久)',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_invite_code_code` (`code`),
  KEY `idx_member_invite_owner` (`owner_user_id`),
  KEY `idx_member_invite_status` (`status`,`is_deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员邀请码';

DROP TABLE IF EXISTS `sys_member_level`;
CREATE TABLE `sys_member_level` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `code` varchar(50) NOT NULL COMMENT '等级编码',
  `name` varchar(50) NOT NULL COMMENT '等级名称',
  `sort_order` int DEFAULT '0' COMMENT '显示排序',
  `benefit` varchar(500) DEFAULT NULL COMMENT '等级权益说明',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  `price` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '等级售价（元）；0 表示免费等级',
  `duration_days` int NOT NULL DEFAULT '0' COMMENT '购买一次的有效天数；0 表示不设期限（长期等级）',
  `is_default` tinyint NOT NULL DEFAULT '0' COMMENT '是否默认等级：1 是（全局唯一，新用户注册自动分配且永不过期）',
  `is_long_term` tinyint NOT NULL DEFAULT '0' COMMENT '是否长期等级：1 是（仅 price=0 可设，该等级会员永不过期）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_level_code` (`code`),
  KEY `idx_member_level_status` (`status`,`is_deleted`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员等级';

DROP TABLE IF EXISTS `sys_member_level_feature`;
CREATE TABLE `sys_member_level_feature` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `level_id` varchar(36) NOT NULL COMMENT '会员等级ID(sys_member_level.id)',
  `feature_key` varchar(64) NOT NULL COMMENT '功能键(sys_member_feature.feature_key)',
  `value` int NOT NULL DEFAULT '0' COMMENT '该等级下的取值：switch 用 0/1；quota 用 -1(不限) 或 >=0 的额度',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_level_feature` (`level_id`,`feature_key`),
  KEY `idx_member_level_feature_key` (`feature_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员等级功能值矩阵（等级 × 功能）';

DROP TABLE IF EXISTS `sys_member_level_order`;
CREATE TABLE `sys_member_level_order` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `out_trade_no` varchar(64) NOT NULL COMMENT '商户订单号(与支付单一致，全表唯一)',
  `request_id` varchar(64) DEFAULT NULL COMMENT '下单请求幂等键（同一 requestId 只允许一张开通单）',
  `user_id` varchar(36) NOT NULL COMMENT '开通会员的用户ID(sys_user.id)',
  `level_id` varchar(36) NOT NULL COMMENT '开通的会员等级ID(sys_member_level.id)',
  `level_name` varchar(50) NOT NULL COMMENT '等级名称快照',
  `duration_days` int NOT NULL DEFAULT '0' COMMENT '本单时长天数快照(0=不设期限/长期)',
  `price_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '等级价快照(元)',
  `pay_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '实付金额(元)；0 元单直接生效',
  `pay_mode` varchar(20) NOT NULL DEFAULT 'balance' COMMENT '支付方式: balance-余额支付, online-在线支付, free-免费等级直接生效(不走支付), manual-后台手工调整等级/期限(不动钱，仅留开通流水)',
  `status` varchar(10) NOT NULL DEFAULT 'WP' COMMENT '状态: WP-待支付, OD-已生效, CL-已关闭, FL-失败',
  `freeze_id` varchar(36) DEFAULT NULL COMMENT '关联冻结单ID(sys_member_freeze.id)，余额支付使用',
  `pay_order_id` varchar(36) DEFAULT NULL COMMENT '关联支付单ID(sys_pay_order.id)，在线支付使用',
  `pay_channel_code` varchar(30) DEFAULT NULL COMMENT '支付渠道编码',
  `start_at` timestamp NULL DEFAULT NULL COMMENT '本单产生的等级生效开始时间',
  `end_at` timestamp NULL DEFAULT NULL COMMENT '本单产生的等级生效结束时间(NULL=长期/不设期限)',
  `paid_at` timestamp NULL DEFAULT NULL COMMENT '支付成功时间',
  `effective_at` timestamp NULL DEFAULT NULL COMMENT '等级实际生效时间(写回 sys_member 的时刻)',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '支付超时时间(语义与 sys_member.expire_at 不同：那是等级到期时间)',
  `fail_reason` varchar(500) DEFAULT NULL COMMENT '失败/关闭原因',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_level_order_out` (`out_trade_no`),
  UNIQUE KEY `uk_member_level_order_request` (`request_id`),
  KEY `idx_member_level_order_user` (`user_id`,`created_at`),
  KEY `idx_member_level_order_status` (`status`,`expire_at`),
  KEY `idx_member_level_order_pay` (`pay_order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员开通单';

DROP TABLE IF EXISTS `sys_member_recharge`;
CREATE TABLE `sys_member_recharge` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `out_trade_no` varchar(64) NOT NULL COMMENT '商户订单号(与支付单一致)',
  `user_id` varchar(36) NOT NULL COMMENT '会员用户ID',
  `amount` decimal(12,2) NOT NULL COMMENT '充值金额(计入充值金)',
  `gift_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '赠送金',
  `discount_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '优惠抵扣',
  `pay_amount` decimal(12,2) NOT NULL COMMENT '应付金额(实付)',
  `coupon_id` varchar(36) DEFAULT NULL COMMENT '使用的优惠码ID',
  `coupon_code` varchar(32) DEFAULT NULL COMMENT '使用的优惠码',
  `status` varchar(10) NOT NULL DEFAULT 'WP' COMMENT '状态: WP-待支付, OD-已支付已到账, CL-已关闭, FL-失败',
  `pay_order_id` varchar(36) DEFAULT NULL COMMENT '支付单ID(sys_pay_order.id)',
  `pay_channel_code` varchar(30) DEFAULT NULL COMMENT '支付渠道标识',
  `paid_at` timestamp NULL DEFAULT NULL COMMENT '支付成功时间',
  `credited_at` timestamp NULL DEFAULT NULL COMMENT '余额到账时间',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '支付超时时间',
  `fail_reason` varchar(500) DEFAULT NULL COMMENT '失败/关闭原因',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_recharge_out` (`out_trade_no`),
  KEY `idx_member_recharge_user` (`user_id`,`created_at`),
  KEY `idx_member_recharge_status` (`status`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员充值记录';

DROP TABLE IF EXISTS `sys_member_wallet`;
CREATE TABLE `sys_member_wallet` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `user_id` varchar(36) NOT NULL COMMENT '会员用户ID',
  `currency` varchar(10) NOT NULL DEFAULT 'CNY' COMMENT '币种',
  `recharge_balance` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '充值金余额',
  `gift_balance` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '赠送金余额',
  `frozen_recharge` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '冻结中的充值金',
  `frozen_gift` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '冻结中的赠送金',
  `total_recharge` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '累计充值(实付)',
  `total_gift` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '累计受赠',
  `total_consume` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '累计消费(已确认实扣)',
  `version` int NOT NULL DEFAULT '0' COMMENT '乐观锁版本',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-冻结, 1-正常',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_wallet_user` (`user_id`),
  KEY `idx_member_wallet_status` (`status`,`is_deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会员钱包(双账)';

DROP TABLE IF EXISTS `sys_order`;
CREATE TABLE `sys_order` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `order_no` varchar(64) NOT NULL COMMENT '订单号(同时作为支付单的商户订单号)',
  `request_id` varchar(64) NOT NULL COMMENT '下单幂等键(前端每次提交生成)',
  `user_id` varchar(36) NOT NULL COMMENT '下单会员用户ID(sys_user.id)',
  `goods_id` varchar(36) NOT NULL COMMENT '商品ID(sys_goods.id)',
  `goods_name` varchar(100) NOT NULL COMMENT '商品名称快照',
  `goods_cover` varchar(500) DEFAULT NULL COMMENT '商品封面快照',
  `goods_type` varchar(20) DEFAULT NULL COMMENT '商品类型快照: virtual/service/physical',
  `unit_price` decimal(12,2) NOT NULL COMMENT '成交单价快照(元)',
  `price_source` varchar(20) NOT NULL DEFAULT 'base' COMMENT '价格来源: base-基础价, level-等级价, member-会员协议价(预留)',
  `level_id` varchar(36) DEFAULT NULL COMMENT '下单时会员等级ID快照',
  `quantity` int NOT NULL DEFAULT '1' COMMENT '数量(服务类固定为1)',
  `total_amount` decimal(12,2) NOT NULL COMMENT '商品金额=成交单价*数量',
  `discount_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '优惠码抵扣金额',
  `pay_amount` decimal(12,2) NOT NULL COMMENT '应付金额=商品金额-优惠抵扣',
  `gift_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '本单赠送金抵扣(余额支付冻结时回填)',
  `recharge_amount` decimal(12,2) NOT NULL DEFAULT '0.00' COMMENT '本单充值金抵扣(余额支付冻结时回填)',
  `pay_mode` varchar(20) NOT NULL DEFAULT 'balance' COMMENT '支付方式: balance-余额支付, online-在线支付',
  `status` varchar(10) NOT NULL DEFAULT 'WP' COMMENT '状态: WP-待支付, OD-已完成, CL-已关闭, FL-发起失败',
  `coupon_id` varchar(36) DEFAULT NULL COMMENT '使用的优惠码ID',
  `coupon_code` varchar(32) DEFAULT NULL COMMENT '使用的优惠码',
  `freeze_id` varchar(36) DEFAULT NULL COMMENT '关联冻结单ID(sys_member_freeze.id)',
  `pay_order_id` varchar(36) DEFAULT NULL COMMENT '关联支付单ID(sys_pay_order.id)',
  `pay_channel_code` varchar(30) DEFAULT NULL COMMENT '支付渠道编码',
  `contact` varchar(50) DEFAULT NULL COMMENT '服务类联系方式(服务类必填)',
  `fulfill_status` varchar(20) NOT NULL DEFAULT 'none' COMMENT '履约状态: none-无需交付, pending-待交付, delivered-已交付',
  `fulfilled_at` timestamp NULL DEFAULT NULL COMMENT '交付时间',
  `fulfill_remark` varchar(255) DEFAULT NULL COMMENT '交付说明',
  `fulfill_operator_id` varchar(36) DEFAULT NULL COMMENT '交付操作人ID',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '支付超时时间',
  `paid_at` timestamp NULL DEFAULT NULL COMMENT '支付时间',
  `finished_at` timestamp NULL DEFAULT NULL COMMENT '完成时间',
  `closed_at` timestamp NULL DEFAULT NULL COMMENT '关闭时间',
  `close_reason` varchar(255) DEFAULT NULL COMMENT '关闭原因',
  `fail_reason` varchar(500) DEFAULT NULL COMMENT '失败原因(发起支付失败等)',
  `remark` varchar(255) DEFAULT NULL COMMENT '用户需求说明/备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_order_no` (`order_no`),
  UNIQUE KEY `uk_order_request` (`request_id`),
  KEY `idx_order_user` (`user_id`,`created_at`),
  KEY `idx_order_status` (`status`,`expire_at`),
  KEY `idx_order_fulfill` (`fulfill_status`,`created_at`),
  KEY `idx_order_goods` (`goods_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='交易订单';

DROP TABLE IF EXISTS `sys_pay_channel`;
CREATE TABLE `sys_pay_channel` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `config_key` varchar(50) NOT NULL COMMENT '渠道配置唯一标识',
  `config_name` varchar(50) NOT NULL COMMENT '渠道配置名称',
  `channel_code` varchar(30) NOT NULL COMMENT '渠道平台标识：xunhupay/codepay/stripe/alipay_f2f/mock',
  `mode` varchar(10) NOT NULL DEFAULT 'live' COMMENT '运行模式：live正式 / test沙箱',
  `currency` varchar(10) NOT NULL DEFAULT 'CNY' COMMENT '默认币种',
  `config` json DEFAULT NULL COMMENT '渠道私有配置JSON；secret字段为AES-256-GCM密文信封{v,alg,iv,tag,data}',
  `notify_url` varchar(500) DEFAULT NULL COMMENT '异步回调地址；为空时按请求origin推导 /api/pay/notify/{channel_code}',
  `return_url` varchar(500) DEFAULT NULL COMMENT '支付完成同步跳转地址',
  `cancel_url` varchar(500) DEFAULT NULL COMMENT '用户取消支付跳转地址',
  `order_timeout_minutes` int NOT NULL DEFAULT '30' COMMENT '订单本地超时时间(分钟)',
  `is_default` tinyint NOT NULL DEFAULT '0' COMMENT '是否默认渠道：0-否，1-是',
  `verify_status` tinyint DEFAULT '0' COMMENT '验证状态：0-未验证，1-已验证，2-验证失败',
  `verify_time` timestamp NULL DEFAULT NULL COMMENT '验证时间',
  `verify_message` varchar(500) DEFAULT NULL COMMENT '验证信息',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态：0-禁用，1-启用',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `ip_allowlist` varchar(500) DEFAULT NULL COMMENT '回调来源IP白名单，逗号分隔；为空不校验',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pay_channel_key` (`config_key`),
  KEY `idx_pay_channel_code_status` (`channel_code`,`status`),
  KEY `idx_pay_channel_default_sort` (`is_default`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='支付渠道配置表';

DROP TABLE IF EXISTS `sys_pay_notify_log`;
CREATE TABLE `sys_pay_notify_log` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `channel_id` varchar(36) DEFAULT NULL COMMENT '支付渠道配置ID',
  `channel_code` varchar(30) NOT NULL COMMENT '渠道平台标识',
  `order_id` varchar(36) DEFAULT NULL COMMENT '本地订单ID(未知订单号时为空)',
  `out_trade_no` varchar(64) NOT NULL COMMENT '商户订单号',
  `provider_order_id` varchar(128) DEFAULT NULL COMMENT '平台订单号',
  `transaction_id` varchar(128) DEFAULT NULL COMMENT '渠道交易号',
  `amount` decimal(10,2) DEFAULT NULL COMMENT '本次通知金额(元)',
  `currency` varchar(10) DEFAULT NULL COMMENT '币种',
  `provider_status` varchar(32) DEFAULT NULL COMMENT '平台原始状态',
  `status` varchar(10) DEFAULT NULL COMMENT '映射后的统一状态：WP/OD/CD/CL/FL/RF',
  `source` varchar(20) NOT NULL DEFAULT 'notify' COMMENT '来源：notify回调/query主动查询/simulate本地模拟/reconcile对账',
  `dedup_key` varchar(128) DEFAULT NULL COMMENT '平台事件幂等键(stripe event.id、支付宝notify_id、其他平台报文摘要)；本地来源为NULL',
  `sign_valid` tinyint NOT NULL DEFAULT '0' COMMENT '验签结果：0-未通过，1-通过',
  `process_result` varchar(20) NOT NULL COMMENT '处理结论：success/duplicate/invalid_sign/order_not_found/amount_mismatch/status_mismatch/ip_blocked/error',
  `message` varchar(500) DEFAULT NULL COMMENT '处理说明(含errcode/errmsg)',
  `raw_body` text COMMENT '原始报文(含签名，原样留存)',
  `raw_headers` json DEFAULT NULL COMMENT '原始请求头(如Stripe-Signature，排障用)',
  `client_ip` varchar(64) DEFAULT NULL COMMENT '来源IP',
  `user_agent` varchar(255) DEFAULT NULL COMMENT '来源UserAgent',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID(回调无登录态时为空)',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pay_notify_dedup` (`dedup_key`),
  KEY `idx_pay_notify_channel_created` (`channel_code`,`created_at`),
  KEY `idx_pay_notify_out_trade` (`out_trade_no`,`created_at`),
  KEY `idx_pay_notify_order` (`order_id`),
  KEY `idx_pay_notify_result` (`process_result`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='支付回调日志表';

DROP TABLE IF EXISTS `sys_pay_order`;
CREATE TABLE `sys_pay_order` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `out_trade_no` varchar(64) NOT NULL COMMENT '商户订单号(统一，全局唯一)',
  `channel_id` varchar(36) DEFAULT NULL COMMENT '支付渠道配置ID',
  `channel_code` varchar(30) NOT NULL COMMENT '渠道平台标识',
  `provider_order_id` varchar(128) DEFAULT NULL COMMENT '平台订单号',
  `transaction_id` varchar(128) DEFAULT NULL COMMENT '渠道交易号(微信/支付宝/银行卡等)',
  `biz_type` varchar(50) NOT NULL DEFAULT 'test' COMMENT '业务类型：test/recharge/...',
  `subject` varchar(200) NOT NULL COMMENT '商品标题/主题',
  `amount` decimal(10,2) NOT NULL COMMENT '金额(元)',
  `currency` varchar(10) NOT NULL DEFAULT 'CNY' COMMENT '币种',
  `status` varchar(10) NOT NULL DEFAULT 'WP' COMMENT '统一状态：WP待支付 OD已支付 CD已取消 CL已关闭 FL发起失败 RF已退款(预留)',
  `provider_status` varchar(32) DEFAULT NULL COMMENT '平台原始状态，如 succeeded/TRADE_SUCCESS',
  `pay_mode` varchar(20) NOT NULL DEFAULT 'qrcode' COMMENT '支付方式：qrcode/redirect/jsapi/web',
  `qr_image_url` varchar(500) DEFAULT NULL COMMENT '二维码图片地址(平台直接返回)',
  `qr_content` text COMMENT '二维码内容(需本地渲染，本模块零依赖仅展示)',
  `pay_url` varchar(500) DEFAULT NULL COMMENT '支付跳转地址(兜底可用)',
  `notify_url` varchar(500) DEFAULT NULL COMMENT '下单时使用的回调地址快照',
  `attach` varchar(255) DEFAULT NULL COMMENT '业务备注(透传平台attach)',
  `client_ip` varchar(64) DEFAULT NULL COMMENT '发起客户端IP',
  `user_agent` varchar(255) DEFAULT NULL COMMENT '发起UserAgent',
  `expire_at` timestamp NULL DEFAULT NULL COMMENT '订单过期时间(created_at+超时分钟)',
  `paid_at` timestamp NULL DEFAULT NULL COMMENT '支付成功时间',
  `cancelled_at` timestamp NULL DEFAULT NULL COMMENT '取消/关闭时间',
  `last_query_at` timestamp NULL DEFAULT NULL COMMENT '最近一次主动查询时间',
  `notify_count` int NOT NULL DEFAULT '0' COMMENT '收到回调次数',
  `last_notify_at` timestamp NULL DEFAULT NULL COMMENT '最近一次回调时间',
  `fail_reason` varchar(500) DEFAULT NULL COMMENT '下单失败原因(errcode/errmsg/HTTP状态)',
  `provider_data` json DEFAULT NULL COMMENT '渠道私有数据与原始响应(不含密钥)',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID(发起人)',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pay_order_out_trade_no` (`out_trade_no`),
  KEY `idx_pay_order_status_created` (`status`,`created_at`),
  KEY `idx_pay_order_channel_created` (`channel_code`,`created_at`),
  KEY `idx_pay_order_provider_order` (`provider_order_id`),
  KEY `idx_pay_order_created_by` (`created_by`,`created_at`),
  KEY `idx_pay_order_biz_type` (`biz_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='支付订单表(扫码支付记录)';

-- ============================================================================
-- 初始化数据
-- ============================================================================

-- sys_goods (1 行)
INSERT INTO `sys_goods` (`id`, `name`, `subtitle`, `cover`, `price`, `stock`, `unlimited_stock`, `sales_count`, `type`, `service_notice`, `detail`, `sort_order`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('a8e8686f-edb1-40cc-a115-21b728601e98', '苹果', NULL, NULL, '5.00', -13, 1, 7, 'virtual', NULL, NULL, 0, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:35:32', '30000000-0000-0000-0000-000000000001', '2026-10-03 18:27:10', 0);

-- sys_goods_level_price (2 行)
INSERT INTO `sys_goods_level_price` (`id`, `goods_id`, `level_id`, `price`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('300bf6de-d62f-4665-8bff-f9ad01594b88', 'a8e8686f-edb1-40cc-a115-21b728601e98', 'c3b73568-2978-4509-8470-a08fd4dc5a31', '5.00', NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:35:53', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:35:53', 0),
  ('95c69d9e-1dc5-4398-b3dd-1bb8765edb59', 'a8e8686f-edb1-40cc-a115-21b728601e98', '2c5de07a-23d3-43a5-bcf8-344df414b04c', '4.00', NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:35:53', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:35:53', 0);

-- sys_job (6 行)
INSERT INTO `sys_job` (`id`, `job_name`, `job_code`, `handler_code`, `cron_expression`, `cron_timezone`, `misfire_policy`, `concurrent`, `status`, `running_status`, `last_run_at`, `next_run_at`, `last_success_at`, `last_fail_at`, `last_duration_ms`, `last_error`, `sort_order`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('10000000-0000-0000-0000-000000002001', '释放超时冻结单', 'member:expire-freeze', 'member:expire-freeze', '0 0/10 * * * *', 'Asia/Shanghai', 1, 1, 0, 0, NULL, NULL, NULL, NULL, NULL, NULL, 1, '每 10 分钟释放超过 expire_at 仍未确认的消费冻结单', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', 0),
  ('10000000-0000-0000-0000-000000002002', '赠送金过期处理', 'member:expire-gift', 'member:expire-gift', '0 10 1 * * *', 'Asia/Shanghai', 1, 1, 0, 0, NULL, NULL, NULL, NULL, NULL, NULL, 2, '每天 01:10 处理过期赠送金批次并写过期扣减流水', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', 0),
  ('10000000-0000-0000-0000-000000002003', '会员档案回填', 'member:backfill-profile', 'member:backfill-profile', '0 30 2 * * *', 'Asia/Shanghai', 1, 1, 0, 0, NULL, NULL, NULL, NULL, NULL, NULL, 3, '每天 02:30 为历史 sys_user 补齐会员档案并补发注册赠金（幂等）', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', 0),
  ('10000000-0000-0000-0000-000000002004', '余额日对账', 'member:reconcile', 'member:reconcile', '0 0 3 * * *', 'Asia/Shanghai', 1, 1, 0, 0, NULL, NULL, NULL, NULL, NULL, NULL, 4, '每天 03:00 一致性巡检并补偿未到账充值', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', 0),
  ('10000000-0000-0000-0000-000000002005', '关闭超时未支付订单', 'order:expire-close', 'order:expire-close', '0 0/5 * * * *', 'Asia/Shanghai', 1, 1, 0, 0, NULL, NULL, NULL, NULL, NULL, NULL, 5, '每 5 分钟关闭超过 expire_at 仍未支付的订单：释放冻结、释放优惠码、回滚库存', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', 0),
  ('10000000-0000-0000-0000-000000002006', '会员等级到期降级', 'member:expire-level', 'member:expire-level', '0 0/10 * * * *', 'Asia/Shanghai', 1, 1, 0, 0, NULL, NULL, NULL, NULL, NULL, NULL, 5, '每 10 分钟扫描到期会员等级并回落到默认等级', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:02:51', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:02:51', 0);

-- sys_member_feature (3 行)
INSERT INTO `sys_member_feature` (`id`, `feature_key`, `name`, `kind`, `unit`, `group_name`, `sort_order`, `default_value`, `resolver_key`, `admin_bypass`, `user_show`, `status`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('f1000000-0000-0000-0000-000000000001', 'demo.class.max', '演示-班级数', 'quota', '个', '能力演示', 10, 3, 'demoClassCount', 0, 1, 1, NULL, '2026-11-21 09:33:48', NULL, '2026-11-21 09:33:48', 0),
  ('f1000000-0000-0000-0000-000000000002', 'demo.report.export', '演示-导出报表', 'switch', NULL, '能力演示', 20, 0, NULL, 0, 1, 1, NULL, '2026-11-21 09:33:48', NULL, '2026-11-21 09:33:48', 0),
  ('f1000000-0000-0000-0000-000000000003', 'demo.hidden.max', '演示-隐藏配额', 'quota', '个', '能力演示', 30, 1, 'demoHiddenCount', 0, 0, 1, NULL, '2026-11-21 09:33:48', NULL, '2026-11-21 09:33:48', 0);

-- sys_member_level (2 行)
INSERT INTO `sys_member_level` (`id`, `code`, `name`, `sort_order`, `benefit`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`, `price`, `duration_days`, `is_default`, `is_long_term`) VALUES
  ('2c5de07a-23d3-43a5-bcf8-344df414b04c', 'vip', '会员', 1, '', 1, '', '30000000-0000-0000-0000-000000000001', '2026-10-03 11:34:06', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:10:26', 0, '29.00', 30, 0, 0),
  ('c3b73568-2978-4509-8470-a08fd4dc5a31', 'free', '免费用户', 0, '', 1, '', '30000000-0000-0000-0000-000000000001', '2026-10-03 11:33:54', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:10:30', 0, '0.00', 0, 1, 1);

-- sys_menu (87 行)
INSERT INTO `sys_menu` (`id`, `parent_id`, `name`, `i18n_key`, `code`, `type`, `path`, `component`, `external_link`, `query`, `icon`, `sort_order`, `visible`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('10000000-0000-0000-0000-000000000900', NULL, '支付管理', 'menu.system.pay', 'system:pay', 0, NULL, NULL, NULL, NULL, 'i-lucide-qr-code', 30, 0, 1, '支付管理目录', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:25:35', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000901', '10000000-0000-0000-0000-000000000900', '支付渠道配置', 'menu.system.payChannel', 'system:payChannel', 1, '/system/pay-channel', 'system/pay-channel/index', NULL, NULL, 'i-lucide-wallet', 1, 0, 1, '支付渠道配置菜单', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000902', '10000000-0000-0000-0000-000000000901', '渠道查询', NULL, 'system:payChannel:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '渠道查询权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000903', '10000000-0000-0000-0000-000000000901', '渠道新增', NULL, 'system:payChannel:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '渠道新增权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000904', '10000000-0000-0000-0000-000000000901', '渠道编辑', NULL, 'system:payChannel:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '渠道编辑权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000905', '10000000-0000-0000-0000-000000000901', '渠道删除', NULL, 'system:payChannel:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, '渠道删除权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000906', '10000000-0000-0000-0000-000000000901', '测试配置', NULL, 'system:payChannel:verify', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '渠道测试配置权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000907', '10000000-0000-0000-0000-000000000901', '设为默认', NULL, 'system:payChannel:default', 2, NULL, NULL, NULL, NULL, NULL, 6, 1, 1, '渠道设为默认权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000911', '10000000-0000-0000-0000-000000000900', '扫码支付测试', 'menu.system.payTest', 'system:payTest', 1, '/system/pay-test', 'system/pay-test/index', NULL, NULL, 'i-lucide-qr-code', 4, 0, 1, '扫码支付测试菜单', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000912', '10000000-0000-0000-0000-000000000911', '发起支付', NULL, 'system:payTest:create', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '测试页发起支付权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000913', '10000000-0000-0000-0000-000000000911', '查询状态', NULL, 'system:payTest:query', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '测试页查询状态权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000914', '10000000-0000-0000-0000-000000000911', '模拟支付', NULL, 'system:payTest:simulate', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '测试页模拟回调权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000921', '10000000-0000-0000-0000-000000000900', '支付记录', 'menu.system.payOrder', 'system:payOrder', 1, '/system/pay-order', 'system/pay-order/index', NULL, NULL, 'i-lucide-receipt-text', 2, 0, 1, '支付记录菜单', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000922', '10000000-0000-0000-0000-000000000921', '记录查询', NULL, 'system:payOrder:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '支付记录查询权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000923', '10000000-0000-0000-0000-000000000921', '记录补录', NULL, 'system:payOrder:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '支付记录补录权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000924', '10000000-0000-0000-0000-000000000921', '记录编辑', NULL, 'system:payOrder:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '支付记录编辑/关闭权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000925', '10000000-0000-0000-0000-000000000921', '记录删除', NULL, 'system:payOrder:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, '支付记录删除权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000926', '10000000-0000-0000-0000-000000000921', '状态同步', NULL, 'system:payOrder:query', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '支付记录同步渠道状态权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000000931', '10000000-0000-0000-0000-000000000900', '支付回调日志', 'menu.system.payNotifyLog', 'system:payNotifyLog', 1, '/system/pay-notify-log', 'system/pay-notify-log/index', NULL, NULL, 'i-lucide-webhook', 3, 0, 1, '支付回调日志菜单', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000932', '10000000-0000-0000-0000-000000000931', '日志查询', NULL, 'system:payNotifyLog:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '回调日志查询权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000000933', '10000000-0000-0000-0000-000000000931', '日志补录', NULL, 'system:payNotifyLog:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '回调日志补录权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000000934', '10000000-0000-0000-0000-000000000931', '日志编辑', NULL, 'system:payNotifyLog:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '回调日志编辑权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000000935', '10000000-0000-0000-0000-000000000931', '日志删除', NULL, 'system:payNotifyLog:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, '回调日志删除权限', '30000000-0000-0000-0000-000000000001', '2026-10-01 18:26:31', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001000', NULL, '会员管理', 'menu.system.memberCenter', 'system:memberCenter', 0, NULL, NULL, NULL, NULL, 'i-lucide-users', 40, 0, 1, '会员与余额管理目录', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001001', '10000000-0000-0000-0000-000000001000', '会员等级', 'menu.system.memberLevel', 'system:memberLevel', 1, '/system/member-level', 'system/member-level/index', NULL, NULL, 'i-lucide-crown', 1, 0, 1, '会员等级维护', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001002', '10000000-0000-0000-0000-000000001001', '等级查询', NULL, 'system:memberLevel:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001003', '10000000-0000-0000-0000-000000001001', '等级新增', NULL, 'system:memberLevel:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001004', '10000000-0000-0000-0000-000000001001', '等级编辑', NULL, 'system:memberLevel:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001005', '10000000-0000-0000-0000-000000001001', '等级删除', NULL, 'system:memberLevel:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001006', '10000000-0000-0000-0000-000000001001', '等级能力矩阵', NULL, 'system:memberLevel:feature', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '保存某个等级的功能开关与配额（整体覆盖）', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001011', '10000000-0000-0000-0000-000000001000', '会员管理', 'menu.system.member', 'system:member', 1, '/system/member', 'system/member/index', NULL, NULL, 'i-lucide-users-round', 2, 0, 1, '会员档案与余额总览', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001012', '10000000-0000-0000-0000-000000001011', '会员查询', NULL, 'system:member:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001013', '10000000-0000-0000-0000-000000001011', '会员新增', NULL, 'system:member:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001014', '10000000-0000-0000-0000-000000001011', '会员编辑', NULL, 'system:member:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001015', '10000000-0000-0000-0000-000000001011', '会员删除', NULL, 'system:member:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001016', '10000000-0000-0000-0000-000000001011', '手工调账', NULL, 'system:member:adjust', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '加/减余额，必填原因', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001017', '10000000-0000-0000-0000-000000001011', '发放赠送/优惠码', NULL, 'system:member:grant', 2, NULL, NULL, NULL, NULL, NULL, 6, 1, 1, '发放赠送金与优惠码', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001018', '10000000-0000-0000-0000-000000001011', '修改会员等级', NULL, 'system:member:level', 2, NULL, NULL, NULL, NULL, NULL, 7, 1, 1, '手工指定会员等级', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001021', '10000000-0000-0000-0000-000000001000', '优惠码管理', 'menu.system.memberCoupon', 'system:memberCoupon', 1, '/system/member-coupon', 'system/member-coupon/index', NULL, NULL, 'i-lucide-ticket-percent', 3, 0, 1, '优惠码(折扣码)管理', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001022', '10000000-0000-0000-0000-000000001021', '优惠码查询', NULL, 'system:memberCoupon:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001023', '10000000-0000-0000-0000-000000001021', '优惠码新增', NULL, 'system:memberCoupon:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001024', '10000000-0000-0000-0000-000000001021', '优惠码编辑', NULL, 'system:memberCoupon:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001025', '10000000-0000-0000-0000-000000001021', '优惠码删除', NULL, 'system:memberCoupon:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001026', '10000000-0000-0000-0000-000000001021', '优惠码作废', NULL, 'system:memberCoupon:void', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '作废后不可再使用', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001031', '10000000-0000-0000-0000-000000001000', '充值记录', 'menu.system.memberRecharge', 'system:memberRecharge', 1, '/system/member-recharge', 'system/member-recharge/index', NULL, NULL, 'i-lucide-hand-coins', 4, 0, 1, '会员充值记录', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001032', '10000000-0000-0000-0000-000000001031', '充值查询', NULL, 'system:memberRecharge:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001033', '10000000-0000-0000-0000-000000001031', '发起充值', NULL, 'system:memberRecharge:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '发起/重新发起充值', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001034', '10000000-0000-0000-0000-000000001031', '充值编辑', NULL, 'system:memberRecharge:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001035', '10000000-0000-0000-0000-000000001031', '充值删除', NULL, 'system:memberRecharge:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001036', '10000000-0000-0000-0000-000000001031', '关闭充值单', NULL, 'system:memberRecharge:close', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '仅待支付可关闭', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0);

INSERT INTO `sys_menu` (`id`, `parent_id`, `name`, `i18n_key`, `code`, `type`, `path`, `component`, `external_link`, `query`, `icon`, `sort_order`, `visible`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('10000000-0000-0000-0000-000000001041', '10000000-0000-0000-0000-000000001000', '消费冻结单', 'menu.system.memberFreeze', 'system:memberFreeze', 1, '/system/member-freeze', 'system/member-freeze/index', NULL, NULL, 'i-lucide-snowflake', 5, 0, 1, '业务消费预扣与释放', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001042', '10000000-0000-0000-0000-000000001041', '冻结查询', NULL, 'system:memberFreeze:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001043', '10000000-0000-0000-0000-000000001041', '冻结编辑', NULL, 'system:memberFreeze:edit', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001044', '10000000-0000-0000-0000-000000001041', '冻结删除', NULL, 'system:memberFreeze:del', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001045', '10000000-0000-0000-0000-000000001041', '强制释放', NULL, 'system:memberFreeze:release', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, '释放冻结中的余额', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001051', '10000000-0000-0000-0000-000000001000', '余额流水', 'menu.system.memberBalanceLog', 'system:memberBalanceLog', 1, '/system/member-balance-log', 'system/member-balance-log/index', NULL, NULL, 'i-lucide-scroll-text', 6, 0, 1, '余额流水与对账', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001052', '10000000-0000-0000-0000-000000001051', '流水查询', NULL, 'system:memberBalanceLog:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:36', 0),
  ('10000000-0000-0000-0000-000000001053', '10000000-0000-0000-0000-000000001051', '流水编辑', NULL, 'system:memberBalanceLog:edit', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001054', '10000000-0000-0000-0000-000000001051', '流水删除', NULL, 'system:memberBalanceLog:del', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001055', '10000000-0000-0000-0000-000000001051', '余额对账', NULL, 'system:memberBalanceLog:reconcile', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, '一致性校验与充值补偿', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001056', '10000000-0000-0000-0000-000000001051', '流水导出', NULL, 'system:memberBalanceLog:export', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '导出 CSV', '30000000-0000-0000-0000-000000000001', '2026-10-02 21:32:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001061', '10000000-0000-0000-0000-000000001000', '会员开通记录', 'menu.system.memberLevelOrder', 'system:memberLevelOrder', 1, '/system/member-level-order', 'system/member-level-order/index', NULL, NULL, 'i-lucide-crown', 7, 0, 1, '会员等级购买 / 续费开通单', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001062', '10000000-0000-0000-0000-000000001061', '开通记录查询', NULL, 'system:memberLevelOrder:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001063', '10000000-0000-0000-0000-000000001061', '关闭开通单', NULL, 'system:memberLevelOrder:edit', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '仅待支付单可关闭', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001064', '10000000-0000-0000-0000-000000001061', '同步支付状态', NULL, 'system:memberLevelOrder:query', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '有副作用：向渠道查询并推进单据，故单独授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001065', '10000000-0000-0000-0000-000000001061', '开通记录删除', NULL, 'system:memberLevelOrder:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001071', '10000000-0000-0000-0000-000000001000', '功能与配额', 'menu.system.memberFeature', 'system:memberFeature', 1, '/system/member-feature', 'system/member-feature/index', NULL, NULL, 'i-lucide-toy-brick', 8, 0, 1, '会员等级能力开关与配额目录', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001072', '10000000-0000-0000-0000-000000001071', '功能查询', NULL, 'system:memberFeature:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '目录分页 / 已注册计量键列表', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001073', '10000000-0000-0000-0000-000000001071', '功能新增', NULL, 'system:memberFeature:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001074', '10000000-0000-0000-0000-000000001071', '功能编辑', NULL, 'system:memberFeature:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, 'feature_key 创建后不可修改', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001075', '10000000-0000-0000-0000-000000001071', '功能删除', NULL, 'system:memberFeature:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001100', NULL, '交易中心', 'menu.system.trade', 'system:trade', 0, NULL, NULL, NULL, NULL, 'i-lucide-store', 60, 0, 1, '商品、服务与订单', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001101', '10000000-0000-0000-0000-000000001100', '商品管理', 'menu.system.goods', 'system:goods', 1, '/system/goods', 'system/goods/index', NULL, NULL, 'i-lucide-package', 1, 0, 1, '商品与服务维护（含等级价）', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001102', '10000000-0000-0000-0000-000000001101', '商品查询', NULL, 'system:goods:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001103', '10000000-0000-0000-0000-000000001101', '商品新增', NULL, 'system:goods:add', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001104', '10000000-0000-0000-0000-000000001101', '商品编辑', NULL, 'system:goods:edit', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '含等级价维护', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001105', '10000000-0000-0000-0000-000000001101', '商品删除', NULL, 'system:goods:del', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001111', '10000000-0000-0000-0000-000000001100', '订单管理', 'menu.system.order', 'system:order', 1, '/system/order', 'system/order/index', NULL, NULL, 'i-lucide-shopping-bag', 2, 0, 1, '订单查询、确认、关闭与交付', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001112', '10000000-0000-0000-0000-000000001111', '订单查询', NULL, 'system:order:list', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001113', '10000000-0000-0000-0000-000000001111', '订单编辑', NULL, 'system:order:edit', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '只允许改备注', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001114', '10000000-0000-0000-0000-000000001111', '订单删除', NULL, 'system:order:del', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '仅已关闭/失败订单可删', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001115', '10000000-0000-0000-0000-000000001111', '确认支付', NULL, 'system:order:confirm', 2, NULL, NULL, NULL, NULL, NULL, 4, 1, 1, '余额单确认实扣', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001116', '10000000-0000-0000-0000-000000001111', '关闭订单', NULL, 'system:order:close', 2, NULL, NULL, NULL, NULL, NULL, 5, 1, 1, '释放冻结/优惠码/库存', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001117', '10000000-0000-0000-0000-000000001111', '同步支付状态', NULL, 'system:order:sync', 2, NULL, NULL, NULL, NULL, NULL, 6, 1, 1, '向渠道查询并推进订单', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001118', '10000000-0000-0000-0000-000000001111', '服务交付', NULL, 'system:order:fulfill', 2, NULL, NULL, NULL, NULL, NULL, 7, 1, 1, '服务类订单交付确认', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:58:37', 0),
  ('10000000-0000-0000-0000-000000001121', '10000000-0000-0000-0000-000000001100', '商城', 'menu.system.mall', 'system:mall', 1, '/system/mall', 'system/mall/index', NULL, NULL, 'i-lucide-store', 3, 0, 1, '会员自助下单页', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000001131', '10000000-0000-0000-0000-000000001100', '我的订单', 'menu.system.myOrder', 'system:myOrder', 1, '/system/my-orders', 'system/my-orders/index', NULL, NULL, 'i-lucide-receipt', 4, 0, 1, '会员自助订单页', '30000000-0000-0000-0000-000000000001', '2026-10-03 12:59:24', '30000000-0000-0000-0000-000000000001', '2026-12-24 11:57:08', 0);

-- sys_pay_channel (1 行)
INSERT INTO `sys_pay_channel` (`id`, `config_key`, `config_name`, `channel_code`, `mode`, `currency`, `config`, `notify_url`, `return_url`, `cancel_url`, `order_timeout_minutes`, `is_default`, `verify_status`, `verify_time`, `verify_message`, `status`, `sort_order`, `ip_allowlist`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('64b69c32-93b4-45d1-93ba-11b0a202dc9d', '虎皮椒_支付宝', '虎皮椒_支付宝', 'xunhupay', 'live', 'CNY', '{}', '', '', '', 30, 1, 0, NULL, '', 1, 0, '', '', '30000000-0000-0000-0000-000000000001', '2026-10-01 19:00:49', '30000000-0000-0000-0000-000000000001', '2026-10-08 15:59:40', 0);

-- sys_role_menu (48 行)
INSERT INTO `sys_role_menu` (`id`, `role_id`, `menu_id`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('03a7f1da-bc40-499a-a75c-8f691d360846', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000001131', 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', 0),
  ('3caba12b-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001006', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba29f-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001006', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba34f-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001071', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba386-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001071', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba3fd-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001072', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba43f-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001072', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba4ad-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001073', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba4dd-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001073', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba550-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001074', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba5d4-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001074', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba69c-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001075', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3caba78d-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001075', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3cafad42-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001071', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('3cafafce-e548-11f1-bf02-00163e3d1e01', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001072', 1, '会员功能与配额菜单授权', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', '30000000-0000-0000-0000-000000000001', '2026-11-21 09:09:44', 0),
  ('57758c87-9356-4bf3-885b-2ec645068676', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000001100', 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', 0),
  ('75883565-f180-47d9-9777-bd7159bae785', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000001033', 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:42:24', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:42:24', 0),
  ('77b09f25-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001061', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a244-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001061', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a356-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001062', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a449-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001062', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a63b-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001063', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a6bc-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001063', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a826-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001064', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b0a862-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001064', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b5ac73-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001061', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('77b5aebd-bf8f-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001062', 1, '会员开通记录菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', '30000000-0000-0000-0000-000000000001', '2026-10-04 09:03:53', 0),
  ('9660083a-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001100', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600a09-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001100', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600a97-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001101', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600ad7-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001101', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600b4c-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001102', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600b8a-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001102', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600c7a-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001111', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600cd4-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001111', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600d9d-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001112', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600e78-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001112', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600f25-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001121', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96600f75-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001121', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('9660101f-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000001131', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('9660107c-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000001131', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('9665951a-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001100', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96659856-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001111', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('966598fd-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001112', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96659994-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001121', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('96659a3b-beee-11f1-82f8-00163e031f61', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000001131', 1, '交易中心菜单授权', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', '30000000-0000-0000-0000-000000000001', '2026-10-03 13:52:15', 0),
  ('a396a468-bc10-4d16-9359-c2f9e6ec944b', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000001121', 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', 0),
  ('c1fb908d-406f-471f-9d83-1a115021a47a', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000001112', 1, NULL, '30000000-0000-0000-0000-000000000001', '2026-10-03 15:42:24', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:42:24', 0);

SET FOREIGN_KEY_CHECKS = 1;
