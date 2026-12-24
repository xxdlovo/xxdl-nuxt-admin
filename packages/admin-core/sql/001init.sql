-- ============================================================================
-- xxdl-admin-core 初始化脚本（全新环境执行，重建式）
--
-- 执行顺序：先执行本文件（admin-core），再执行 packages/admin-trade/sql/001init.sql（若使用电商层）。
-- 重建式：会 DROP 本模块的表并重建，仅用于全新初始化；已有业务数据的库不要重跑。
-- 默认管理员账号：admin / adminadmin（6 个系统用户密码相同，上线后请立即修改）。
-- 第三方密钥（OAuth / OSS / codegen token）已用占位符 CHANGE_ME，部署后请在后台重新配置。
-- 模块：admin-core（25 张表，含 demo 示例表）
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ============================================================================
-- 表结构
-- ============================================================================

DROP TABLE IF EXISTS `demo`;
CREATE TABLE `demo` (
  `id` varchar(36) NOT NULL COMMENT '主键',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-无效, 1-有效',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  `field1` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `field2` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='演示表';

DROP TABLE IF EXISTS `sys_config`;
CREATE TABLE `sys_config` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `config_name` varchar(36) DEFAULT NULL COMMENT '参数名称',
  `config_key` varchar(255) NOT NULL COMMENT '参数键名',
  `config_value` varchar(255) NOT NULL COMMENT '参数键值',
  `config_type` tinyint DEFAULT '1' COMMENT '是否系统内置：0-否，1-是',
  `status` tinyint DEFAULT '1' COMMENT '状态：0-禁用，1-正常',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='系统参数配置表';

DROP TABLE IF EXISTS `sys_department`;
CREATE TABLE `sys_department` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `name` varchar(50) NOT NULL COMMENT '部门名称',
  `code` varchar(50) NOT NULL COMMENT '部门编码',
  `parent_id` varchar(36) DEFAULT NULL COMMENT '父部门ID',
  `path` varchar(255) DEFAULT NULL COMMENT '层级路径',
  `level` int DEFAULT '0' COMMENT '部门层级',
  `sort_order` int DEFAULT '0' COMMENT '显示排序',
  `leader` varchar(50) DEFAULT NULL COMMENT '负责人',
  `phone` varchar(20) DEFAULT NULL COMMENT '联系电话',
  `email` varchar(100) DEFAULT NULL COMMENT '联系邮箱',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dept_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='部门管理表';

DROP TABLE IF EXISTS `sys_dict_data`;
CREATE TABLE `sys_dict_data` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `type_id` varchar(36) NOT NULL COMMENT '字典类型ID',
  `label` varchar(50) NOT NULL COMMENT '字典标签',
  `i18n_key` varchar(150) DEFAULT NULL COMMENT '国际化翻译Key',
  `value` varchar(100) NOT NULL COMMENT '字典键值',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  `list_class` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL COMMENT '表格回显颜色',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='字典数据表';

DROP TABLE IF EXISTS `sys_dict_type`;
CREATE TABLE `sys_dict_type` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `name` varchar(50) NOT NULL COMMENT '字典名称',
  `code` varchar(50) NOT NULL COMMENT '字典类型编码',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='字典类型表';

DROP TABLE IF EXISTS `sys_gen_table`;
CREATE TABLE `sys_gen_table` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `table_name` varchar(100) NOT NULL COMMENT '数据库表名',
  `table_comment` varchar(255) DEFAULT NULL COMMENT '表注释',
  `module_name` varchar(100) NOT NULL COMMENT '模块名，如 system/product',
  `business_name` varchar(100) NOT NULL COMMENT '业务名，如 SysProduct',
  `author` varchar(100) DEFAULT NULL COMMENT '作者',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_gen_table_name` (`table_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='代码生成表配置';

DROP TABLE IF EXISTS `sys_gen_table_column`;
CREATE TABLE `sys_gen_table_column` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `table_id` varchar(36) NOT NULL COMMENT '生成表配置ID',
  `column_name` varchar(100) NOT NULL COMMENT '数据库列名',
  `column_comment` varchar(255) DEFAULT NULL COMMENT '列注释',
  `column_type` varchar(100) DEFAULT NULL COMMENT '数据库类型',
  `ts_type` varchar(50) DEFAULT NULL COMMENT 'TypeScript 类型',
  `property_name` varchar(100) DEFAULT NULL COMMENT 'TS 属性名',
  `is_pk` tinyint DEFAULT '0' COMMENT '是否主键',
  `is_required` tinyint DEFAULT '0' COMMENT '是否必填',
  `is_insert` tinyint DEFAULT '1' COMMENT '是否出现在新增表单',
  `is_edit` tinyint DEFAULT '1' COMMENT '是否出现在编辑表单',
  `is_list` tinyint DEFAULT '1' COMMENT '是否出现在列表',
  `is_query` tinyint DEFAULT '0' COMMENT '是否作为查询条件',
  `query_type` varchar(10) DEFAULT 'eq' COMMENT '查询方式：eq/like',
  `dict_code` varchar(100) DEFAULT NULL COMMENT '字典编码',
  `html_type` varchar(20) DEFAULT 'input' COMMENT '表单控件：input/textarea/select/number/date/password/switch',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_gen_column` (`table_id`,`column_name`),
  KEY `idx_gen_column_table` (`table_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='代码生成列配置';

DROP TABLE IF EXISTS `sys_job`;
CREATE TABLE `sys_job` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `job_name` varchar(100) NOT NULL COMMENT '任务名称',
  `job_code` varchar(100) NOT NULL COMMENT '任务编码，业务唯一',
  `handler_code` varchar(100) NOT NULL COMMENT '任务处理器编码，对应代码中的实现',
  `cron_expression` varchar(100) NOT NULL COMMENT 'Cron表达式',
  `cron_timezone` varchar(50) NOT NULL DEFAULT 'Asia/Shanghai' COMMENT 'Cron时区',
  `misfire_policy` tinyint NOT NULL DEFAULT '1' COMMENT '错过执行策略：1立即执行，2执行一次，3放弃执行',
  `concurrent` tinyint NOT NULL DEFAULT '1' COMMENT '是否允许并发：1允许，0禁止',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态：0-停用，1-启用',
  `running_status` tinyint NOT NULL DEFAULT '0' COMMENT '运行状态：0-空闲，1-运行中',
  `last_run_at` timestamp NULL DEFAULT NULL COMMENT '上次执行时间',
  `next_run_at` timestamp NULL DEFAULT NULL COMMENT '下次执行时间',
  `last_success_at` timestamp NULL DEFAULT NULL COMMENT '上次成功时间',
  `last_fail_at` timestamp NULL DEFAULT NULL COMMENT '上次失败时间',
  `last_duration_ms` int DEFAULT NULL COMMENT '上次执行耗时毫秒',
  `last_error` text COMMENT '上次失败原因',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='系统定时任务表';

DROP TABLE IF EXISTS `sys_job_log`;
CREATE TABLE `sys_job_log` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `job_id` varchar(36) NOT NULL COMMENT '任务ID',
  `job_name` varchar(100) NOT NULL COMMENT '任务名称快照',
  `job_code` varchar(100) NOT NULL COMMENT '任务编码快照',
  `handler_code` varchar(100) NOT NULL COMMENT '任务处理器编码快照',
  `cron_expression` varchar(100) DEFAULT NULL COMMENT 'Cron表达式快照',
  `trigger_type` varchar(20) NOT NULL DEFAULT 'schedule' COMMENT '触发方式：schedule/manual',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '执行状态：0-运行中，1-成功，2-失败，3-跳过',
  `started_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '开始时间',
  `finished_at` timestamp NULL DEFAULT NULL COMMENT '结束时间',
  `duration_ms` int DEFAULT NULL COMMENT '执行耗时毫秒',
  `result` json DEFAULT NULL COMMENT '执行结果',
  `error_message` text COMMENT '错误信息',
  `error_stack` text COMMENT '错误堆栈',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='系统定时任务执行日志表';

DROP TABLE IF EXISTS `sys_login_log`;
CREATE TABLE `sys_login_log` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `user_id` varchar(36) DEFAULT NULL COMMENT '用户ID',
  `username` varchar(50) NOT NULL COMMENT '用户账号',
  `ip` varchar(50) NOT NULL COMMENT '登录地址',
  `location` varchar(100) DEFAULT NULL COMMENT '登录地点',
  `browser` varchar(50) DEFAULT NULL COMMENT '浏览器类型',
  `os` varchar(50) DEFAULT NULL COMMENT '操作系统',
  `user_agent` varchar(500) DEFAULT NULL COMMENT '浏览器UA',
  `login_type` varchar(30) DEFAULT NULL COMMENT '登录方式 password/code/oauth',
  `login_time` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '登录时间',
  `status` tinyint NOT NULL COMMENT '状态: 0-失败, 1-成功',
  `remark` varchar(255) DEFAULT NULL COMMENT '详细描述/失败原因',
  `error_code` varchar(80) DEFAULT NULL COMMENT '失败错误码',
  `trace_id` varchar(64) DEFAULT NULL COMMENT '链路追踪ID',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='系统登录日志';

DROP TABLE IF EXISTS `sys_menu`;
CREATE TABLE `sys_menu` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `parent_id` varchar(36) DEFAULT NULL COMMENT '父菜单ID',
  `name` varchar(50) NOT NULL COMMENT '菜单名称',
  `i18n_key` varchar(100) DEFAULT NULL COMMENT '多语言 key，空则显示 name',
  `code` varchar(50) NOT NULL COMMENT '权限标识',
  `type` tinyint NOT NULL COMMENT '菜单类型: 0-目录, 1-菜单, 2-按钮',
  `path` varchar(255) DEFAULT NULL COMMENT '路由地址',
  `component` varchar(255) DEFAULT NULL COMMENT '组件路径',
  `external_link` varchar(500) DEFAULT NULL COMMENT '外链地址；设置后优先于 path',
  `query` varchar(500) DEFAULT NULL COMMENT '路由查询参数，不带问号',
  `icon` varchar(50) DEFAULT NULL COMMENT '菜单图标',
  `sort_order` int DEFAULT '0' COMMENT '显示顺序',
  `visible` tinyint DEFAULT '1' COMMENT '显示状态: 0-显示, 1-隐藏',
  `status` tinyint DEFAULT '1' COMMENT '菜单状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='菜单权限表';

DROP TABLE IF EXISTS `sys_notice`;
CREATE TABLE `sys_notice` (
  `id` varchar(36) NOT NULL COMMENT '主键ID',
  `title` varchar(200) NOT NULL COMMENT '公告标题',
  `summary` varchar(500) DEFAULT NULL COMMENT '公告摘要',
  `content` longtext COMMENT '公告内容',
  `content_format` varchar(20) NOT NULL DEFAULT 'html' COMMENT '内容格式：html/md',
  `notice_type` tinyint NOT NULL DEFAULT '1' COMMENT '公告类型：1通知 2公告',
  `top_flag` tinyint NOT NULL DEFAULT '0' COMMENT '是否置顶：0否 1是',
  `publish_status` tinyint NOT NULL DEFAULT '1' COMMENT '发布状态：1已发布 2草稿',
  `publish_time` timestamp NULL DEFAULT NULL COMMENT '发布时间',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0否 1是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='通知公告表';

DROP TABLE IF EXISTS `sys_oauth_account`;
CREATE TABLE `sys_oauth_account` (
  `id` varchar(36) NOT NULL,
  `user_id` varchar(36) NOT NULL,
  `provider` varchar(20) NOT NULL,
  `provider_user_id` varchar(64) NOT NULL,
  `provider_login` varchar(100) DEFAULT NULL,
  `avatar` varchar(255) DEFAULT NULL,
  `raw_profile` text,
  `created_by` varchar(36) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_by` varchar(36) DEFAULT NULL,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `is_deleted` tinyint DEFAULT '0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_provider_user` (`provider`,`provider_user_id`),
  KEY `idx_oauth_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

DROP TABLE IF EXISTS `sys_oauth_config`;
CREATE TABLE `sys_oauth_config` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `platform` varchar(20) NOT NULL COMMENT '平台标识：github/google/gitee/wechat 等',
  `platform_name` varchar(50) NOT NULL COMMENT '平台中文名：GitHub / 谷歌 / 码云',
  `icon` varchar(255) DEFAULT NULL COMMENT '平台图标：i-simple-icons-github 或图片 URL',
  `client_id` varchar(128) DEFAULT NULL COMMENT 'OAuth App Client ID',
  `client_secret` varchar(500) DEFAULT NULL COMMENT 'OAuth App Client Secret，建议加密存储',
  `redirect_url` varchar(500) DEFAULT NULL COMMENT 'OAuth 回调地址，留空则由请求自动推导（对应 NUXT_OAUTH_{PLATFORM}_REDIRECT_URL）',
  `scope` varchar(255) DEFAULT NULL COMMENT '申请权限范围，逗号分隔，例如 read:user,user:email',
  `default_role_id` varchar(36) DEFAULT NULL COMMENT '首次登录自动建号时分配的默认角色ID，关联 sys_role.id，留空表示不分配角色',
  `status` tinyint DEFAULT '1' COMMENT '是否启用：0-禁用，1-启用',
  `sort_order` int DEFAULT '0' COMMENT '显示顺序',
  `extra` json DEFAULT NULL COMMENT '扩展字段：平台特有参数。如 {"authorizationURL":"","tokenURL":"","apiURL":"","authorizationParams":{"allow_signup":"true"}}',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_config_platform` (`platform`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='第三方登录配置表';

DROP TABLE IF EXISTS `sys_oss`;
CREATE TABLE `sys_oss` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `config_id` varchar(36) DEFAULT NULL COMMENT 'OSS配置ID',
  `file_name` varchar(255) NOT NULL COMMENT '存储文件名',
  `original_name` varchar(255) NOT NULL COMMENT '原始文件名',
  `file_suffix` varchar(50) DEFAULT NULL COMMENT '文件后缀',
  `file_size` bigint DEFAULT '0' COMMENT '文件大小，单位字节',
  `content_type` varchar(100) DEFAULT NULL COMMENT '文件MIME类型',
  `bucket_name` varchar(100) DEFAULT NULL COMMENT '存储桶名称',
  `object_name` varchar(500) NOT NULL COMMENT '对象存储路径',
  `url` varchar(1000) NOT NULL COMMENT '文件访问地址',
  `md5` varchar(64) DEFAULT NULL COMMENT '文件MD5',
  `etag` varchar(255) DEFAULT NULL COMMENT '对象存储ETag',
  `service` varchar(50) NOT NULL COMMENT '存储服务类型：local/minio/aliyun/tencent/qiniu',
  `upload_user_id` varchar(36) DEFAULT NULL COMMENT '上传用户ID',
  `status` tinyint DEFAULT '1' COMMENT '状态：0-禁用，1-正常',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='文件管理表';

DROP TABLE IF EXISTS `sys_oss_config`;
CREATE TABLE `sys_oss_config` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `config_key` varchar(100) NOT NULL COMMENT '配置标识',
  `config_name` varchar(100) NOT NULL COMMENT '配置名称',
  `service` varchar(50) NOT NULL COMMENT '存储服务类型：local/minio/aliyun/tencent/qiniu',
  `endpoint` varchar(255) DEFAULT NULL COMMENT '访问端点',
  `region` varchar(100) DEFAULT NULL COMMENT '区域',
  `bucket_name` varchar(100) DEFAULT NULL COMMENT '存储桶名称',
  `access_key` varchar(255) DEFAULT NULL COMMENT 'AccessKey',
  `secret_key` varchar(500) DEFAULT NULL COMMENT 'SecretKey，建议加密存储',
  `domain` varchar(255) DEFAULT NULL COMMENT '自定义访问域名',
  `prefix` varchar(255) DEFAULT NULL COMMENT '文件路径前缀',
  `is_https` tinyint DEFAULT '1' COMMENT '是否HTTPS：0-否，1-是',
  `access_policy` tinyint DEFAULT '1' COMMENT '访问策略：0-私有，1-公共读',
  `is_default` tinyint DEFAULT '0' COMMENT '是否默认配置：0-否，1-是',
  `verify_status` tinyint DEFAULT '0' COMMENT '验证状态：0-未验证，1-已验证，2-验证失败',
  `verify_time` timestamp NULL DEFAULT NULL COMMENT '验证时间',
  `verify_message` varchar(500) DEFAULT NULL COMMENT '验证信息',
  `status` tinyint DEFAULT '1' COMMENT '状态：0-禁用，1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='文件存储配置表';

DROP TABLE IF EXISTS `sys_post`;
CREATE TABLE `sys_post` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `code` varchar(50) NOT NULL COMMENT '岗位编码',
  `name` varchar(50) NOT NULL COMMENT '岗位名称',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `status` tinyint DEFAULT '1' COMMENT '状态：0-停用，1-正常',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_post_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='岗位信息表';

DROP TABLE IF EXISTS `sys_role`;
CREATE TABLE `sys_role` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `name` varchar(50) NOT NULL COMMENT '角色名称',
  `code` varchar(50) NOT NULL COMMENT '角色权限字符串',
  `data_scope` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '数据范围（1：全部数据权限 2：自定数据权限 3：本部门数据权限 4：本部门及以下数据权限 5：仅本人数据权限 6：部门及以下或本人数据权限）',
  `description` text COMMENT '描述',
  `is_system` tinyint DEFAULT '0' COMMENT '是否系统内置: 0-否, 1-是',
  `sort_order` int DEFAULT '0' COMMENT '显示顺序',
  `status` tinyint DEFAULT '1' COMMENT '角色状态: 0-禁用, 1-启用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='角色信息表';

DROP TABLE IF EXISTS `sys_role_dept`;
CREATE TABLE `sys_role_dept` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `role_id` varchar(36) NOT NULL COMMENT '角色ID',
  `dept_id` varchar(36) NOT NULL COMMENT '部门ID',
  `status` tinyint DEFAULT '1' COMMENT '状态：0-停用，1-正常',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_dept` (`role_id`,`dept_id`),
  KEY `idx_role_dept_dept` (`dept_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='角色自定义数据权限部门表';

DROP TABLE IF EXISTS `sys_role_menu`;
CREATE TABLE `sys_role_menu` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `role_id` varchar(36) NOT NULL COMMENT '角色ID',
  `menu_id` varchar(36) NOT NULL COMMENT '菜单ID',
  `status` tinyint DEFAULT '1' COMMENT '状态',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='角色菜单关联表';

DROP TABLE IF EXISTS `sys_system_log`;
CREATE TABLE `sys_system_log` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `user_id` varchar(36) DEFAULT NULL COMMENT '操作用户ID',
  `username` varchar(50) DEFAULT NULL COMMENT '操作用户名',
  `ip` varchar(50) DEFAULT NULL COMMENT '请求IP',
  `user_agent` varchar(500) DEFAULT NULL COMMENT 'User-Agent',
  `browser` varchar(50) DEFAULT NULL COMMENT '浏览器',
  `os` varchar(50) DEFAULT NULL COMMENT '操作系统',
  `request_method` varchar(20) DEFAULT NULL COMMENT '请求方法',
  `request_path` varchar(255) DEFAULT NULL COMMENT '请求路径',
  `trpc_type` varchar(20) DEFAULT NULL COMMENT 'tRPC类型 query/mutation/subscription',
  `trpc_path` varchar(150) DEFAULT NULL COMMENT 'tRPC路径',
  `duration_ms` int DEFAULT NULL COMMENT '执行耗时毫秒',
  `request_params` json DEFAULT NULL COMMENT '请求参数',
  `error_code` varchar(80) DEFAULT NULL COMMENT '错误码',
  `trace_id` varchar(64) DEFAULT NULL COMMENT '链路追踪ID',
  `level` tinyint NOT NULL DEFAULT '0' COMMENT '日志等级: 0-info, 1-warn, 2-error, 3-fatal',
  `module` varchar(50) DEFAULT NULL COMMENT '所属模块',
  `message` text NOT NULL COMMENT '日志详细信息',
  `trace` text COMMENT '异常堆栈信息',
  `status` tinyint DEFAULT '1' COMMENT '状态: 0-无效, 1-有效',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  `request_result` json DEFAULT NULL COMMENT '响应结果',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='系统运行日志表';

DROP TABLE IF EXISTS `sys_user`;
CREATE TABLE `sys_user` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `username` varchar(50) NOT NULL COMMENT '登录账号',
  `password` varchar(255) NOT NULL COMMENT '登录密码',
  `email` varchar(100) NOT NULL COMMENT '用户邮箱',
  `nickname` varchar(50) DEFAULT NULL COMMENT '用户昵称',
  `avatar` varchar(255) DEFAULT NULL COMMENT '用户头像',
  `phone` varchar(20) DEFAULT NULL COMMENT '手机号码',
  `gender` tinyint DEFAULT '0' COMMENT '性别: 0-未知, 1-男, 2-女',
  `dept_id` varchar(36) DEFAULT NULL COMMENT '部门ID',
  `is_admin` tinyint DEFAULT '0' COMMENT '是否管理员: 0-否, 1-是',
  `last_login_time` timestamp NULL DEFAULT NULL COMMENT '最后登录时间',
  `last_login_ip` varchar(50) DEFAULT NULL COMMENT '最后登录IP',
  `login_fail_count` int NOT NULL DEFAULT '0' COMMENT '连续登录失败次数',
  `locked_until` datetime DEFAULT NULL COMMENT '锁定截止时间',
  `status` tinyint DEFAULT '1' COMMENT '帐号状态:  1-启用, 0-禁用',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除: 0-否, 1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_email` (`email`),
  KEY `idx_user_phone` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户信息表';

DROP TABLE IF EXISTS `sys_user_post`;
CREATE TABLE `sys_user_post` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `user_id` varchar(36) NOT NULL COMMENT '用户ID',
  `post_id` varchar(36) NOT NULL COMMENT '岗位ID',
  `status` tinyint DEFAULT '1' COMMENT '状态：0-停用，1-正常',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除：0-否，1-是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_post` (`user_id`,`post_id`),
  KEY `idx_user_post_post` (`post_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户岗位关联表';

DROP TABLE IF EXISTS `sys_user_role`;
CREATE TABLE `sys_user_role` (
  `id` varchar(36) NOT NULL COMMENT '主键UUID',
  `user_id` varchar(36) NOT NULL COMMENT '用户ID',
  `role_id` varchar(36) NOT NULL COMMENT '角色ID',
  `status` tinyint DEFAULT '1' COMMENT '状态',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `created_by` varchar(36) DEFAULT NULL COMMENT '创建人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by` varchar(36) DEFAULT NULL COMMENT '更新人ID',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint DEFAULT '0' COMMENT '是否删除',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户角色关联表';

DROP TABLE IF EXISTS `sys_user_session`;
CREATE TABLE `sys_user_session` (
  `id` varchar(36) NOT NULL COMMENT '会话ID（写入 nuxt-auth-utils session）',
  `user_id` varchar(36) NOT NULL COMMENT '用户ID',
  `username` varchar(50) NOT NULL COMMENT '登录账号',
  `ip` varchar(50) DEFAULT NULL COMMENT '登录IP',
  `user_agent` varchar(500) DEFAULT NULL COMMENT 'User-Agent',
  `browser` varchar(50) DEFAULT NULL COMMENT '浏览器',
  `os` varchar(50) DEFAULT NULL COMMENT '操作系统',
  `login_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '登录时间',
  `last_seen_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最后活跃时间',
  `expires_at` timestamp NULL DEFAULT NULL COMMENT '过期时间',
  `revoked_at` timestamp NULL DEFAULT NULL COMMENT '撤销时间',
  `revoked_by` varchar(36) DEFAULT NULL COMMENT '撤销人ID',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_session_user` (`user_id`),
  KEY `idx_user_session_revoked` (`revoked_at`),
  KEY `idx_user_session_last_seen` (`last_seen_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户在线会话表';

-- ============================================================================
-- 初始化数据
-- ============================================================================

-- demo (1 行)
INSERT INTO `demo` (`id`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`, `field1`, `field2`) VALUES
  ('fc1fd4c2-597f-436f-b0ec-c91259db30e5', 1, '', '30000000-0000-0000-0000-000000000001', '2026-09-29 09:15:59', '30000000-0000-0000-0000-000000000001', '2026-10-08 11:39:02', 0, '111', '111');

-- sys_config (9 行)
INSERT INTO `sys_config` (`id`, `config_name`, `config_key`, `config_value`, `config_type`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('09171958-f26f-4457-8cae-aeeb2ff45286', '是否开启注册', 'system_register_enable', 'yes', 1, 1, '', '30000000-0000-0000-0000-000000000001', '2026-07-30 13:18:01', '30000000-0000-0000-0000-000000000001', '2026-10-02 08:47:12', 0),
  ('09171960-f26f-4457-8cae-aeeb2ff45286', '是否开启登录验证码', 'system_captcha_enabled', 'true', 1, 1, '登录页图形验证码开关', NULL, '2026-11-16 11:25:12', NULL, '2026-11-16 11:25:12', 0),
  ('09171961-f26f-4457-8cae-aeeb2ff45286', '登录失败锁定次数', 'system_login_max_retry', '5', 1, 1, '连续密码错误达到该次数后锁定账号', NULL, '2026-11-16 11:25:12', NULL, '2026-11-16 11:25:12', 0),
  ('09171962-f26f-4457-8cae-aeeb2ff45286', '账号锁定时长（分钟）', 'system_login_lock_minutes', '10', 1, 1, '登录失败锁定后的解锁等待分钟数', NULL, '2026-11-16 11:25:12', NULL, '2026-11-16 11:25:12', 0),
  ('12ed0b2e-770f-4120-bb3a-88805384fa55', '总开关', 'system_rate_limit_enabled', 'true', 1, 1, '总开关；false 关闭全部默认限流', '30000000-0000-0000-0000-000000000001', '2026-11-24 10:17:33', '30000000-0000-0000-0000-000000000001', '2026-11-24 10:17:33', 0),
  ('2451665e-ddb9-4b23-8921-2af1a85a85d8', 'query 每用户每分钟上限', 'system_rate_limit_query_per_min', '120', 1, 1, '0 = 不限', '30000000-0000-0000-0000-000000000001', '2026-11-24 10:16:50', '30000000-0000-0000-0000-000000000001', '2026-11-24 10:20:49', 0),
  ('562df41c-1bfb-4a1b-ab68-f3cdfcb1b8ab', '是否启用其他登录', 'system_otherlogin_enable', 'true', 1, 1, '', '30000000-0000-0000-0000-000000000001', '2026-09-05 09:36:05', '30000000-0000-0000-0000-000000000001', '2026-09-29 16:18:21', 0),
  ('7b88ccb2-1a34-4cb5-b98f-f992c8143e57', 'NUXT_CODEGEN_TOKEN', 'NUXT_CODEGEN_TOKEN', 'CHANGE_ME', 1, 1, '', '30000000-0000-0000-0000-000000000001', '2026-11-16 16:06:38', '30000000-0000-0000-0000-000000000001', '2026-11-16 16:06:38', 0),
  ('9a0dac4a-4d3e-4040-ba41-c1b365fabb4a', 'mutation 每用户每分钟上限', 'system_rate_limit_mutation_per_min', '60', 1, 1, '0 = 不限', '30000000-0000-0000-0000-000000000001', '2026-11-24 10:17:06', '30000000-0000-0000-0000-000000000001', '2026-11-24 10:17:06', 0);

-- sys_department (3 行)
INSERT INTO `sys_department` (`id`, `name`, `code`, `parent_id`, `path`, `level`, `sort_order`, `leader`, `phone`, `email`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('50000000-0000-0000-0000-000000000001', '总部', 'HQ', NULL, '50000000-0000-0000-0000-000000000001', 0, 1, '管理员', '13800000000', 'hq@example.com', 1, '演示根部门', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('50000000-0000-0000-0000-000000000002', '研发中心', 'RD', '50000000-0000-0000-0000-000000000001', '50000000-0000-0000-0000-000000000001/50000000-0000-0000-0000-000000000002', 1, 10, '张三', '13800000001', 'rd@example.com', 1, '研发中心', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('50000000-0000-0000-0000-000000000003', '平台组', 'RD_PLATFORM', '50000000-0000-0000-0000-000000000002', '50000000-0000-0000-0000-000000000001/50000000-0000-0000-0000-000000000002/50000000-0000-0000-0000-000000000003', 2, 11, '李四', '13800000002', 'platform@example.com', 1, '平台研发组', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0);

-- sys_dict_data (42 行)
INSERT INTO `sys_dict_data` (`id`, `type_id`, `label`, `i18n_key`, `value`, `sort_order`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`, `list_class`) VALUES
  ('805c05d0-8a57-11f1-82f8-00163e031f61', '8052aac4-8a57-11f1-82f8-00163e031f61', 'Aliyun', 'module.system.ossConfig.serviceAliyun', 'aliyun', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c05f7-8a57-11f1-82f8-00163e031f61', '8052aac4-8a57-11f1-82f8-00163e031f61', 'Tencent', 'module.system.ossConfig.serviceTencent', 'tencent', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0609-8a57-11f1-82f8-00163e031f61', '8052aac4-8a57-11f1-82f8-00163e031f61', 'AWS', 'module.system.ossConfig.serviceAws', 'aws', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c062c-8a57-11f1-82f8-00163e031f61', '8052ad11-8a57-11f1-82f8-00163e031f61', 'Private', 'module.system.ossConfig.accessPolicyPrivate', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c063b-8a57-11f1-82f8-00163e031f61', '8052ad11-8a57-11f1-82f8-00163e031f61', 'Public', 'module.system.ossConfig.accessPolicyPublic', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c0657-8a57-11f1-82f8-00163e031f61', '8052ad82-8a57-11f1-82f8-00163e031f61', 'No', 'common.yesOrNo.no', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c0664-8a57-11f1-82f8-00163e031f61', '8052ad82-8a57-11f1-82f8-00163e031f61', 'Yes', 'common.yesOrNo.yes', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c0680-8a57-11f1-82f8-00163e031f61', '8052adcd-8a57-11f1-82f8-00163e031f61', 'Pending', 'module.system.ossConfig.verifyPending', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c068d-8a57-11f1-82f8-00163e031f61', '8052adcd-8a57-11f1-82f8-00163e031f61', 'Passed', 'module.system.ossConfig.verifyPassed', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c069a-8a57-11f1-82f8-00163e031f61', '8052adcd-8a57-11f1-82f8-00163e031f61', 'Failed', 'module.system.ossConfig.verifyFailed', '2', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'error'),
  ('805c06b4-8a57-11f1-82f8-00163e031f61', '8052ae13-8a57-11f1-82f8-00163e031f61', 'Unknown', 'module.system.user.gender.unknow', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'neutral'),
  ('805c06c2-8a57-11f1-82f8-00163e031f61', '8052ae13-8a57-11f1-82f8-00163e031f61', 'Male', 'module.system.user.gender.male', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c06ce-8a57-11f1-82f8-00163e031f61', '8052ae13-8a57-11f1-82f8-00163e031f61', 'Female', 'module.system.user.gender.female', '2', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'error'),
  ('805c06e9-8a57-11f1-82f8-00163e031f61', '8052ae58-8a57-11f1-82f8-00163e031f61', 'Enable', 'page.manage.common.status.enable', '1', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c06f6-8a57-11f1-82f8-00163e031f61', '8052ae58-8a57-11f1-82f8-00163e031f61', 'Disable', 'page.manage.common.status.disable', '0', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c0739-8a57-11f1-82f8-00163e031f61', '8052aef1-8a57-11f1-82f8-00163e031f61', 'Idle', 'module.system.job.runningStatus.idle', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'error'),
  ('805c0748-8a57-11f1-82f8-00163e031f61', '8052aef1-8a57-11f1-82f8-00163e031f61', 'Running', 'module.system.job.runningStatus.running', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0764-8a57-11f1-82f8-00163e031f61', '8052af37-8a57-11f1-82f8-00163e031f61', 'Running', 'module.system.jobLog.status.running', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0771-8a57-11f1-82f8-00163e031f61', '8052af37-8a57-11f1-82f8-00163e031f61', 'Success', 'module.system.jobLog.status.success', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'success'),
  ('805c077e-8a57-11f1-82f8-00163e031f61', '8052af37-8a57-11f1-82f8-00163e031f61', 'Failed', 'module.system.jobLog.status.failed', '2', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'error'),
  ('805c078b-8a57-11f1-82f8-00163e031f61', '8052af37-8a57-11f1-82f8-00163e031f61', 'Skipped', 'module.system.jobLog.status.skipped', '3', 4, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c07a7-8a57-11f1-82f8-00163e031f61', '8052af7e-8a57-11f1-82f8-00163e031f61', 'Schedule', 'module.system.jobLog.triggerType.schedule', 'schedule', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c07b6-8a57-11f1-82f8-00163e031f61', '8052af7e-8a57-11f1-82f8-00163e031f61', 'Manual', 'module.system.jobLog.triggerType.manual', 'manual', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c07d2-8a57-11f1-82f8-00163e031f61', '8052afc3-8a57-11f1-82f8-00163e031f61', 'Notice', 'module.system.notice.type.notice', '1', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c07df-8a57-11f1-82f8-00163e031f61', '8052afc3-8a57-11f1-82f8-00163e031f61', 'Announcement', 'module.system.notice.type.announcement', '2', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c07fc-8a57-11f1-82f8-00163e031f61', '8052b001-8a57-11f1-82f8-00163e031f61', 'Published', 'module.system.notice.publishStatus.published', '1', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'success'),
  ('805c080a-8a57-11f1-82f8-00163e031f61', '8052b001-8a57-11f1-82f8-00163e031f61', 'Draft', 'module.system.notice.publishStatus.draft', '2', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0822-8a57-11f1-82f8-00163e031f61', '8052b041-8a57-11f1-82f8-00163e031f61', 'All', 'module.system.role.dataScopeOptions.all', '1', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'error'),
  ('805c082f-8a57-11f1-82f8-00163e031f61', '8052b041-8a57-11f1-82f8-00163e031f61', 'Custom', 'module.system.role.dataScopeOptions.custom', '2', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c083c-8a57-11f1-82f8-00163e031f61', '8052b041-8a57-11f1-82f8-00163e031f61', 'Department', 'module.system.role.dataScopeOptions.dept', '3', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0849-8a57-11f1-82f8-00163e031f61', '8052b041-8a57-11f1-82f8-00163e031f61', 'Department And Children', 'module.system.role.dataScopeOptions.deptAndChild', '4', 4, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0855-8a57-11f1-82f8-00163e031f61', '8052b041-8a57-11f1-82f8-00163e031f61', 'Self', 'module.system.role.dataScopeOptions.self', '5', 5, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c0861-8a57-11f1-82f8-00163e031f61', '8052b041-8a57-11f1-82f8-00163e031f61', 'Department And Children Or Self', 'module.system.role.dataScopeOptions.deptAndChildOrSelf', '6', 6, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c08a6-8a57-11f1-82f8-00163e031f61', '8052b0bf-8a57-11f1-82f8-00163e031f61', 'Directory', 'module.system.menu.type.directory', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'secondary'),
  ('805c08b4-8a57-11f1-82f8-00163e031f61', '8052b0bf-8a57-11f1-82f8-00163e031f61', 'Menu', 'module.system.menu.type.menu', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'primary'),
  ('805c08c0-8a57-11f1-82f8-00163e031f61', '8052b0bf-8a57-11f1-82f8-00163e031f61', 'Button', 'module.system.menu.type.button', '2', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c08dc-8a57-11f1-82f8-00163e031f61', '8052b102-8a57-11f1-82f8-00163e031f61', 'Iconify', 'page.manage.menu.iconType.iconify', '1', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c08e9-8a57-11f1-82f8-00163e031f61', '8052b102-8a57-11f1-82f8-00163e031f61', 'Local', 'page.manage.menu.iconType.local', '2', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL),
  ('805c0903-8a57-11f1-82f8-00163e031f61', '8052b146-8a57-11f1-82f8-00163e031f61', 'Info', 'module.system.sysLog.level.0', '0', 1, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'secondary'),
  ('805c0910-8a57-11f1-82f8-00163e031f61', '8052b146-8a57-11f1-82f8-00163e031f61', 'Warning', 'module.system.sysLog.level.1', '1', 2, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'warning'),
  ('805c091d-8a57-11f1-82f8-00163e031f61', '8052b146-8a57-11f1-82f8-00163e031f61', 'Error', 'module.system.sysLog.level.2', '2', 3, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, 'error'),
  ('805c0929-8a57-11f1-82f8-00163e031f61', '8052b146-8a57-11f1-82f8-00163e031f61', 'Neutral', 'module.system.sysLog.level.3', '3', 4, 1, NULL, NULL, '2026-07-29 15:50:18', NULL, '2026-07-29 15:50:18', 0, NULL);

-- sys_dict_type (15 行)
INSERT INTO `sys_dict_type` (`id`, `name`, `code`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('8052aac4-8a57-11f1-82f8-00163e031f61', 'OSS服务商', 'oss_service', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052ad11-8a57-11f1-82f8-00163e031f61', 'OSS访问策略', 'oss_access_policy', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052ad82-8a57-11f1-82f8-00163e031f61', '是否', 'no_yes', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052adcd-8a57-11f1-82f8-00163e031f61', 'OSS验证状态', 'oss_verify_status', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052ae13-8a57-11f1-82f8-00163e031f61', '用户性别', 'user_gender', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052ae58-8a57-11f1-82f8-00163e031f61', '开关状态', 'enable_status', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052aef1-8a57-11f1-82f8-00163e031f61', '任务运行状态', 'job_running_status', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052af37-8a57-11f1-82f8-00163e031f61', '任务日志状态', 'job_log_status', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052af7e-8a57-11f1-82f8-00163e031f61', '任务触发方式', 'job_trigger_type', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052afc3-8a57-11f1-82f8-00163e031f61', '通知分类', 'notice_type', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052b001-8a57-11f1-82f8-00163e031f61', '通知状态', 'notice_publish_status', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052b041-8a57-11f1-82f8-00163e031f61', '数据范围', 'data_scope', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052b0bf-8a57-11f1-82f8-00163e031f61', '菜单类型', 'menu_type', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052b102-8a57-11f1-82f8-00163e031f61', '菜单图标类型', 'menu_icon_type', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0),
  ('8052b146-8a57-11f1-82f8-00163e031f61', '系统日志级别', 'sys_log_level', 1, NULL, NULL, '2026-07-29 15:50:18', '', '2026-07-29 15:50:18', 0);

-- sys_menu (112 行)
INSERT INTO `sys_menu` (`id`, `parent_id`, `name`, `i18n_key`, `code`, `type`, `path`, `component`, `external_link`, `query`, `icon`, `sort_order`, `visible`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('10000000-0000-0000-0000-000000000001', NULL, '首页', 'menu.system.home', 'system:home', 1, '/system/home', 'system/home/index', NULL, NULL, 'i-lucide-house', 1, 0, 1, '系统首页', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000100', NULL, '系统管理', 'menu.system', 'system', 0, NULL, NULL, NULL, NULL, 'i-lucide-settings', 10, 0, 1, '系统管理目录', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000101', '10000000-0000-0000-0000-000000000100', '用户管理', 'menu.system.user', 'system:user', 1, '/system/user', 'system/user/index', NULL, NULL, 'i-lucide-users', 101, 0, 1, '用户管理菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000102', '10000000-0000-0000-0000-000000000101', '用户查询', NULL, 'system:user:list', 2, '', '', NULL, NULL, '', 102, 1, 1, '用户查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000103', '10000000-0000-0000-0000-000000000101', '用户新增', NULL, 'system:user:add', 2, '', '', NULL, NULL, '', 103, 1, 1, '用户新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000104', '10000000-0000-0000-0000-000000000101', '用户编辑', NULL, 'system:user:edit', 2, '', '', NULL, NULL, '', 104, 1, 1, '用户编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000105', '10000000-0000-0000-0000-000000000101', '用户删除', NULL, 'system:user:del', 2, '', '', NULL, NULL, '', 105, 1, 1, '用户删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000106', '10000000-0000-0000-0000-000000000101', '用户解锁', NULL, 'system:user:unlock', 2, NULL, NULL, NULL, NULL, NULL, 106, 1, 1, '用户解锁权限', NULL, '2026-11-16 11:25:12', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000111', '10000000-0000-0000-0000-000000000100', '角色管理', 'menu.system.role', 'system:role', 1, '/system/role', 'system/role/index', NULL, NULL, 'i-lucide-shield-check', 111, 0, 1, '角色管理菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000112', '10000000-0000-0000-0000-000000000111', '角色查询', NULL, 'system:role:list', 2, NULL, NULL, NULL, NULL, NULL, 112, 1, 1, '角色查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000113', '10000000-0000-0000-0000-000000000111', '角色新增', NULL, 'system:role:add', 2, NULL, NULL, NULL, NULL, NULL, 113, 1, 1, '角色新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000114', '10000000-0000-0000-0000-000000000111', '角色编辑', NULL, 'system:role:edit', 2, NULL, NULL, NULL, NULL, NULL, 114, 1, 1, '角色编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000115', '10000000-0000-0000-0000-000000000111', '角色删除', NULL, 'system:role:del', 2, NULL, NULL, NULL, NULL, NULL, 115, 1, 1, '角色删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000116', '10000000-0000-0000-0000-000000000111', '分配用户', NULL, 'system:role:assign', 2, NULL, NULL, NULL, NULL, NULL, 116, 1, 1, '角色分配用户权限', NULL, '2026-11-16 13:02:38', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000121', '10000000-0000-0000-0000-000000000100', '部门管理', 'menu.system.dept', 'system:dept', 1, '/system/dept', 'system/dept/index', NULL, NULL, 'i-lucide-building-2', 121, 0, 1, '部门管理菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000122', '10000000-0000-0000-0000-000000000121', '部门查询', NULL, 'system:dept:list', 2, NULL, NULL, NULL, NULL, NULL, 122, 1, 1, '部门查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000123', '10000000-0000-0000-0000-000000000121', '部门新增', NULL, 'system:dept:add', 2, NULL, NULL, NULL, NULL, NULL, 123, 1, 1, '部门新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000124', '10000000-0000-0000-0000-000000000121', '部门编辑', NULL, 'system:dept:edit', 2, NULL, NULL, NULL, NULL, NULL, 124, 1, 1, '部门编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000125', '10000000-0000-0000-0000-000000000121', '部门删除', NULL, 'system:dept:del', 2, NULL, NULL, NULL, NULL, NULL, 125, 1, 1, '部门删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000131', '10000000-0000-0000-0000-000000000100', '菜单管理', 'menu.system.menu', 'system:menu', 1, '/system/menu', 'system/menu/index', NULL, NULL, 'i-lucide-menu', 131, 0, 1, '菜单管理菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000132', '10000000-0000-0000-0000-000000000131', '菜单查询', NULL, 'system:menu:list', 2, NULL, NULL, NULL, NULL, NULL, 132, 1, 1, '菜单查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000133', '10000000-0000-0000-0000-000000000131', '菜单新增', NULL, 'system:menu:add', 2, NULL, NULL, NULL, NULL, NULL, 133, 1, 1, '菜单新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000134', '10000000-0000-0000-0000-000000000131', '菜单编辑', NULL, 'system:menu:edit', 2, NULL, NULL, NULL, NULL, NULL, 134, 1, 1, '菜单编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000135', '10000000-0000-0000-0000-000000000131', '菜单删除', NULL, 'system:menu:del', 2, NULL, NULL, NULL, NULL, NULL, 135, 1, 1, '菜单删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:33', 0),
  ('10000000-0000-0000-0000-000000000141', '10000000-0000-0000-0000-000000000100', '岗位管理', 'menu.system.post', 'system:post', 1, '/system/post', 'system/post/index', NULL, NULL, 'i-lucide-briefcase-business', 141, 0, 1, '岗位管理菜单', NULL, '2026-11-16 13:02:38', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000142', '10000000-0000-0000-0000-000000000141', '岗位查询', NULL, 'system:post:list', 2, NULL, NULL, NULL, NULL, NULL, 142, 1, 1, '岗位查询权限', NULL, '2026-11-16 13:02:38', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000143', '10000000-0000-0000-0000-000000000141', '岗位新增', NULL, 'system:post:add', 2, NULL, NULL, NULL, NULL, NULL, 143, 1, 1, '岗位新增权限', NULL, '2026-11-16 13:02:38', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000144', '10000000-0000-0000-0000-000000000141', '岗位编辑', NULL, 'system:post:edit', 2, NULL, NULL, NULL, NULL, NULL, 144, 1, 1, '岗位编辑权限', NULL, '2026-11-16 13:02:38', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000145', '10000000-0000-0000-0000-000000000141', '岗位删除', NULL, 'system:post:del', 2, NULL, NULL, NULL, NULL, NULL, 145, 1, 1, '岗位删除权限', NULL, '2026-11-16 13:02:38', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000161', '10000000-0000-0000-0000-000000000100', '字典管理', 'menu.system.dictType', 'system:dictType', 1, '/system/dict-type', 'system/dict-type/index', NULL, NULL, 'i-lucide-list-tree', 161, 0, 1, '字典管理菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000162', '10000000-0000-0000-0000-000000000161', '字典类型查询', NULL, 'system:dictType:list', 2, '', '', NULL, NULL, '', 162, 1, 1, '字典类型查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000163', '10000000-0000-0000-0000-000000000161', '字典类型新增', NULL, 'system:dictType:add', 2, '', '', NULL, NULL, '', 163, 1, 1, '字典类型新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000164', '10000000-0000-0000-0000-000000000161', '字典类型编辑', NULL, 'system:dictType:edit', 2, '', '', NULL, NULL, '', 164, 1, 1, '字典类型编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000165', '10000000-0000-0000-0000-000000000161', '字典类型删除', NULL, 'system:dictType:del', 2, '', '', NULL, NULL, '', 165, 1, 1, '字典类型删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000171', '10000000-0000-0000-0000-000000000100', '参数配置', 'menu.system.config', 'system:config', 1, '/system/config', 'system/config/index', NULL, NULL, 'i-lucide-sliders-horizontal', 171, 0, 1, '参数配置菜单', NULL, '2026-07-30 15:14:25', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000172', '10000000-0000-0000-0000-000000000171', '参数查询', NULL, 'system:config:list', 2, NULL, NULL, NULL, NULL, NULL, 172, 1, 1, '参数配置查询权限', NULL, '2026-07-30 15:14:25', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000173', '10000000-0000-0000-0000-000000000171', '参数新增', NULL, 'system:config:add', 2, NULL, NULL, NULL, NULL, NULL, 173, 1, 1, '参数配置新增权限', NULL, '2026-07-30 15:14:25', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000174', '10000000-0000-0000-0000-000000000171', '参数编辑', NULL, 'system:config:edit', 2, NULL, NULL, NULL, NULL, NULL, 174, 1, 1, '参数配置编辑权限', NULL, '2026-07-30 15:14:25', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000175', '10000000-0000-0000-0000-000000000171', '参数删除', NULL, 'system:config:del', 2, NULL, NULL, NULL, NULL, NULL, 175, 1, 1, '参数配置删除权限', NULL, '2026-07-30 15:14:25', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000181', '10000000-0000-0000-0000-000000000100', '通知公告', 'menu.system.notice', 'system:notice', 1, '/system/notice', 'system/notice/index', NULL, NULL, 'i-lucide-bell', 181, 0, 1, '通知公告菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000182', '10000000-0000-0000-0000-000000000181', '通知查询', NULL, 'system:notice:list', 2, '', '', NULL, NULL, '', 182, 1, 1, '通知查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000183', '10000000-0000-0000-0000-000000000181', '通知新增', NULL, 'system:notice:add', 2, '', '', NULL, NULL, '', 183, 1, 1, '通知新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000184', '10000000-0000-0000-0000-000000000181', '通知编辑', NULL, 'system:notice:edit', 2, '', '', NULL, NULL, '', 184, 1, 1, '通知编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000185', '10000000-0000-0000-0000-000000000181', '通知删除', NULL, 'system:notice:del', 2, '', '', NULL, NULL, '', 185, 1, 1, '通知删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000190', NULL, '文件管理', 'menu.system.file', 'system:file', 0, NULL, NULL, NULL, NULL, 'i-lucide-folder-open', 20, 0, 1, '文件管理目录', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000191', '10000000-0000-0000-0000-000000000190', '文件列表', 'menu.system.oss', 'system:oss', 1, '/system/oss', 'system/oss/index', NULL, NULL, 'i-lucide-file', 1, 0, 1, '文件列表菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000192', '10000000-0000-0000-0000-000000000191', '文件查询', NULL, 'system:oss:list', 2, NULL, NULL, NULL, NULL, NULL, 192, 1, 1, '文件查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000193', '10000000-0000-0000-0000-000000000191', '文件新增', NULL, 'system:oss:add', 2, NULL, NULL, NULL, NULL, NULL, 193, 1, 1, '文件新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000194', '10000000-0000-0000-0000-000000000191', '文件编辑', NULL, 'system:oss:edit', 2, NULL, NULL, NULL, NULL, NULL, 194, 1, 1, '文件编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000195', '10000000-0000-0000-0000-000000000191', '文件删除', NULL, 'system:oss:del', 2, NULL, NULL, NULL, NULL, NULL, 195, 1, 1, '文件删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0);

INSERT INTO `sys_menu` (`id`, `parent_id`, `name`, `i18n_key`, `code`, `type`, `path`, `component`, `external_link`, `query`, `icon`, `sort_order`, `visible`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('10000000-0000-0000-0000-000000000201', '10000000-0000-0000-0000-000000000190', '存储配置', 'menu.system.ossConfig', 'system:ossConfig', 1, '/system/oss-config', 'system/oss-config/index', NULL, NULL, 'i-lucide-hard-drive', 2, 0, 1, '存储配置菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000202', '10000000-0000-0000-0000-000000000201', '存储配置查询', NULL, 'system:ossConfig:list', 2, NULL, NULL, NULL, NULL, NULL, 202, 1, 1, '存储配置查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000203', '10000000-0000-0000-0000-000000000201', '存储配置新增', NULL, 'system:ossConfig:add', 2, NULL, NULL, NULL, NULL, NULL, 203, 1, 1, '存储配置新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000204', '10000000-0000-0000-0000-000000000201', '存储配置编辑', NULL, 'system:ossConfig:edit', 2, NULL, NULL, NULL, NULL, NULL, 204, 1, 1, '存储配置编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000205', '10000000-0000-0000-0000-000000000201', '存储配置删除', NULL, 'system:ossConfig:del', 2, NULL, NULL, NULL, NULL, NULL, 205, 1, 1, '存储配置删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000210', NULL, '日志管理', 'menu.system.log', 'system:log', 0, NULL, NULL, NULL, NULL, 'i-lucide-scroll-text', 30, 0, 1, '日志管理目录', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000211', '10000000-0000-0000-0000-000000000210', '登录日志', 'menu.system.loginLog', 'system:loginLog', 1, '/system/login-log', 'system/login-log/index', NULL, NULL, 'i-lucide-log-in', 2, 0, 1, '登录日志菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000212', '10000000-0000-0000-0000-000000000211', '登录日志查询', NULL, 'system:loginLog:list', 2, NULL, NULL, NULL, NULL, NULL, 212, 1, 1, '登录日志查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000213', '10000000-0000-0000-0000-000000000211', '登录日志新增', NULL, 'system:loginLog:add', 2, NULL, NULL, NULL, NULL, NULL, 213, 1, 1, '登录日志新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000214', '10000000-0000-0000-0000-000000000211', '登录日志编辑', NULL, 'system:loginLog:edit', 2, NULL, NULL, NULL, NULL, NULL, 214, 1, 1, '登录日志编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000215', '10000000-0000-0000-0000-000000000211', '登录日志删除', NULL, 'system:loginLog:del', 2, NULL, NULL, NULL, NULL, NULL, 215, 1, 1, '登录日志删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000221', '10000000-0000-0000-0000-000000000210', '操作日志', 'menu.system.systemLog', 'system:systemLog', 1, '/system/sys-log', 'system/sys-log/index', NULL, NULL, 'i-lucide-file-text', 1, 0, 1, '操作日志菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000222', '10000000-0000-0000-0000-000000000221', '操作日志查询', NULL, 'system:systemLog:list', 2, NULL, NULL, NULL, NULL, NULL, 222, 1, 1, '操作日志查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000223', '10000000-0000-0000-0000-000000000221', '操作日志新增', NULL, 'system:systemLog:add', 2, NULL, NULL, NULL, NULL, NULL, 223, 1, 1, '操作日志新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000224', '10000000-0000-0000-0000-000000000221', '操作日志编辑', NULL, 'system:systemLog:edit', 2, NULL, NULL, NULL, NULL, NULL, 224, 1, 1, '操作日志编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000225', '10000000-0000-0000-0000-000000000221', '操作日志删除', NULL, 'system:systemLog:del', 2, NULL, NULL, NULL, NULL, NULL, 225, 1, 1, '操作日志删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:34', 0),
  ('10000000-0000-0000-0000-000000000230', '10000000-0000-0000-0000-000000000100', '第三方账号', 'menu.system.oauthAccount.list', 'system:oauthAccount:list', 1, '/system/oauth-account', 'system/oauth-account/index', NULL, NULL, 'i-lucide-link', 3, 0, 1, '第三方账号绑定列表权限', NULL, '2026-09-29 12:07:01', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000231', '10000000-0000-0000-0000-000000000230', '绑定新增', NULL, 'system:oauthAccount:add', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '第三方账号绑定新增权限', NULL, '2026-09-29 12:07:01', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000232', '10000000-0000-0000-0000-000000000230', '绑定编辑', NULL, 'system:oauthAccount:edit', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '第三方账号绑定编辑权限', NULL, '2026-09-29 12:07:01', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000233', '10000000-0000-0000-0000-000000000230', '绑定删除', NULL, 'system:oauthAccount:del', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '第三方账号绑定删除权限', NULL, '2026-09-29 12:07:01', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000240', '10000000-0000-0000-0000-000000000100', '第三方配置', 'menu.system.oauthConfig.list', 'system:oauthConfig:list', 1, '/system/oauth-config', 'system/oauth-config/index', NULL, NULL, 'i-lucide-settings-2', 4, 0, 1, '第三方配置列表权限', NULL, '2026-09-29 14:45:28', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000241', '10000000-0000-0000-0000-000000000240', '配置新增', NULL, 'system:oauthConfig:add', 2, NULL, NULL, NULL, NULL, NULL, 1, 1, 1, '第三方配置新增权限', NULL, '2026-09-29 14:45:28', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000242', '10000000-0000-0000-0000-000000000240', '配置编辑', NULL, 'system:oauthConfig:edit', 2, NULL, NULL, NULL, NULL, NULL, 2, 1, 1, '第三方配置编辑权限', NULL, '2026-09-29 14:45:28', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000243', '10000000-0000-0000-0000-000000000240', '配置删除', NULL, 'system:oauthConfig:del', 2, NULL, NULL, NULL, NULL, NULL, 3, 1, 1, '第三方配置删除权限', NULL, '2026-09-29 14:45:28', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000300', NULL, '示例', 'menu.demo', 'demo', 1, '/demo', 'demo/index', NULL, NULL, 'i-lucide-flask-conical', 40, 0, 1, 'Demo 示例菜单', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000301', '10000000-0000-0000-0000-000000000300', '示例查询', NULL, 'demo:list', 2, NULL, NULL, NULL, NULL, NULL, 301, 1, 1, 'Demo 查询权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000302', '10000000-0000-0000-0000-000000000300', '示例新增', NULL, 'demo:add', 2, NULL, NULL, NULL, NULL, NULL, 302, 1, 1, 'Demo 新增权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000303', '10000000-0000-0000-0000-000000000300', '示例编辑', NULL, 'demo:edit', 2, NULL, NULL, NULL, NULL, NULL, 303, 1, 1, 'Demo 编辑权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000304', '10000000-0000-0000-0000-000000000300', '示例删除', NULL, 'demo:del', 2, NULL, NULL, NULL, NULL, NULL, 304, 1, 1, 'Demo 删除权限', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000400', NULL, '展示案例', 'menu.show-case', 'show-case', 0, NULL, NULL, NULL, NULL, 'i-lucide-layout-template', 50, 0, 1, '展示案例目录', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000401', '10000000-0000-0000-0000-000000000400', '分栏布局', 'menu.show-case.split-layout', 'show-case:split-layout', 1, '/show-case/split-layout', 'show-case/split-layout', NULL, NULL, 'i-lucide-panels-top-left', 401, 0, 1, '分栏布局示例', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000402', '10000000-0000-0000-0000-000000000400', '能力与配额', 'menu.show-case.entitlement', 'show-case:entitlement', 1, '/show-case/entitlement', 'show-case/entitlement', NULL, NULL, 'i-lucide-toy-brick', 402, 0, 1, '能力与配额演示', NULL, '2026-11-21 09:34:11', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000500', NULL, '系统监控', 'menu.system.monitor', 'system:monitor', 0, NULL, NULL, NULL, NULL, 'i-lucide-activity', 60, 0, 1, '系统监控目录', NULL, '2026-11-16 11:25:12', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000501', '10000000-0000-0000-0000-000000000500', '在线用户', 'menu.system.online', 'system:online', 1, '/system/online', 'system/online/index', NULL, NULL, 'i-lucide-radio', 601, 0, 1, '在线用户菜单', NULL, '2026-11-16 11:25:12', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000502', '10000000-0000-0000-0000-000000000501', '在线用户查询', NULL, 'system:online:list', 2, NULL, NULL, NULL, NULL, NULL, 602, 1, 1, '在线用户查询权限', NULL, '2026-11-16 11:25:12', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000503', '10000000-0000-0000-0000-000000000501', '强制下线', NULL, 'system:online:forceLogout', 2, NULL, NULL, NULL, NULL, NULL, 603, 1, 1, '在线用户强制下线权限', NULL, '2026-11-16 11:25:12', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000510', '10000000-0000-0000-0000-000000000500', '系统监控', 'menu.system.monitor.view', 'system:monitor:view', 1, '/system/monitor', 'system/monitor/index', NULL, NULL, 'i-lucide-activity', 620, 0, 1, '系统监控页面', NULL, '2026-11-16 18:12:45', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000511', '10000000-0000-0000-0000-000000000510', '系统监控查询', NULL, 'system:monitor:list', 2, NULL, NULL, NULL, NULL, NULL, 621, 1, 1, '系统监控查询权限', NULL, '2026-11-16 18:12:45', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000600', NULL, '系统工具', 'menu.system.tool', 'system:tool', 0, NULL, NULL, NULL, NULL, 'i-lucide-wrench', 70, 0, 1, '系统工具目录', NULL, '2026-11-16 14:22:11', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000601', '10000000-0000-0000-0000-000000000600', '代码生成 V2', 'menu.system.gen', 'system:gen', 1, '/system/gen', 'system/gen/index', NULL, NULL, 'i-lucide-wand-sparkles', 701, 0, 1, '代码生成 V2（AI 接入，不调用大模型）', NULL, '2026-11-16 14:22:11', NULL, '2026-12-24 11:57:08', 0),
  ('10000000-0000-0000-0000-000000000602', '10000000-0000-0000-0000-000000000601', '生成列表查询', NULL, 'system:gen:list', 2, NULL, NULL, NULL, NULL, NULL, 702, 1, 1, '代码生成查询权限', NULL, '2026-11-16 14:22:11', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000603', '10000000-0000-0000-0000-000000000601', '导入表', NULL, 'system:gen:import', 2, NULL, NULL, NULL, NULL, NULL, 703, 1, 1, '导入数据库表权限', NULL, '2026-11-16 14:22:11', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000604', '10000000-0000-0000-0000-000000000601', '编辑生成配置', NULL, 'system:gen:edit', 2, NULL, NULL, NULL, NULL, NULL, 704, 1, 1, '编辑生成配置权限', NULL, '2026-11-16 14:22:12', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000605', '10000000-0000-0000-0000-000000000601', '预览代码', NULL, 'system:gen:preview', 2, NULL, NULL, NULL, NULL, NULL, 705, 1, 1, '预览生成代码权限', NULL, '2026-11-16 14:22:12', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000606', '10000000-0000-0000-0000-000000000601', '下载代码', NULL, 'system:gen:download', 2, NULL, NULL, NULL, NULL, NULL, 706, 1, 1, '下载生成代码权限', NULL, '2026-11-16 14:22:12', NULL, '2026-12-24 11:58:35', 0),
  ('10000000-0000-0000-0000-000000000607', '10000000-0000-0000-0000-000000000601', '删除生成配置', NULL, 'system:gen:del', 2, NULL, NULL, NULL, NULL, NULL, 707, 1, 1, '删除生成配置权限', NULL, '2026-11-16 14:22:12', NULL, '2026-12-24 11:58:35', 0),
  ('20b0b1fe-da4a-4101-9f17-eaafc436fe45', '10000000-0000-0000-0000-000000000181', '通知状态变更', NULL, 'system:notice:push', 2, '', '', NULL, NULL, '', 186, 1, 1, '', NULL, '2026-07-29 16:55:01', NULL, '2026-12-24 11:58:37', 0),
  ('2f6c49ce-2f15-420d-9a70-fcbbc2fbb491', '10000000-0000-0000-0000-000000000400', '错误展示', 'menu.show-case.error-demo', '/show-case/error-demo', 1, '/show-case/error-demo', '', NULL, NULL, 'i-bxs:error', 1, 0, 1, '', '30000000-0000-0000-0000-000000000001', '2026-10-08 16:24:22', '30000000-0000-0000-0000-000000000001', '2026-12-24 12:49:47', 0),
  ('35933315-5f73-469c-a455-5c595dfb2ea2', '6afe10c4-ba69-4115-98f4-ed4ec077d77f', '编辑任务', NULL, 'system:job:edit', 2, '', '', NULL, NULL, '', 2, 1, 1, '', NULL, '2026-07-29 16:52:43', NULL, '2026-12-24 11:58:37', 0),
  ('4297dbf6-681d-46dc-8d76-c0bff129bfc1', '10000000-0000-0000-0000-000000000100', 'API 文档', 'menu.system.openapi', '/system/openapi', 1, '/system/openapi', '', NULL, NULL, 'i-lucide-file-json', 100, 0, 1, '', '30000000-0000-0000-0000-000000000001', '2026-09-30 17:42:41', '30000000-0000-0000-0000-000000000001', '2026-12-24 12:49:47', 0);

INSERT INTO `sys_menu` (`id`, `parent_id`, `name`, `i18n_key`, `code`, `type`, `path`, `component`, `external_link`, `query`, `icon`, `sort_order`, `visible`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('51314c96-7403-495d-bc8d-fb67ff3105ed', '6afe10c4-ba69-4115-98f4-ed4ec077d77f', '删除任务', NULL, 'system:job:del', 2, '', '', NULL, NULL, '', 4, 1, 1, '', NULL, '2026-07-29 16:52:43', NULL, '2026-12-24 11:58:37', 0),
  ('6afe10c4-ba69-4115-98f4-ed4ec077d77f', '0', '定时任务', 'menu.system.job', '/system/job', 1, '/system/job', '', NULL, NULL, 'selfhst:cronicle-dark', 25, 0, 1, '', NULL, '2026-07-29 16:48:55', NULL, '2026-12-24 12:49:47', 0),
  ('7ddbc81f-efa9-4b43-8e3e-00bacf92f314', '10000000-0000-0000-0000-000000000161', '字典数据删除', NULL, 'system:dictData:del', 2, '', '', NULL, NULL, '', 8, 1, 1, '', NULL, '2026-07-29 16:54:10', NULL, '2026-12-24 11:58:37', 0),
  ('957a36e9-608a-4dbf-8402-b58962d3ef2f', '10000000-0000-0000-0000-000000000101', '分配角色', NULL, 'system:user:asrole', 2, '', '', NULL, NULL, '', 107, 1, 1, '', NULL, '2026-07-29 16:58:22', NULL, '2026-12-24 11:58:37', 0),
  ('9750a5b0-fd6e-4f9b-b132-b53f8e490b89', '10000000-0000-0000-0000-000000000100', '缓存管理', 'menu.system.storage', '/system/storage', 1, '/system/storage', '', NULL, NULL, '', 150, 0, 1, '', '30000000-0000-0000-0000-000000000001', '2026-09-05 13:58:12', '30000000-0000-0000-0000-000000000001', '2026-12-24 12:49:47', 0),
  ('ac74c958-b9be-46bd-8df2-38f54267eabd', '10000000-0000-0000-0000-000000000161', '字典数据新增', NULL, 'system:dictData:add', 2, '', '', NULL, NULL, '', 6, 1, 1, '', NULL, '2026-07-29 16:54:10', NULL, '2026-12-24 11:58:37', 0),
  ('b985f317-ecdc-4db0-b2cc-bb2c9fe8ac35', '10000000-0000-0000-0000-000000000161', '字典数据编辑', NULL, 'system:dictData:edit', 2, '', '', NULL, NULL, '', 7, 1, 1, '', NULL, '2026-07-29 16:54:10', NULL, '2026-12-24 11:58:37', 0),
  ('dfda7d00-3ebf-42ea-af81-0a81110cb4b6', '6afe10c4-ba69-4115-98f4-ed4ec077d77f', '运行任务', NULL, 'system:job:run', 2, '', '', NULL, NULL, '', 5, 1, 1, '', NULL, '2026-07-29 16:52:43', NULL, '2026-12-24 11:58:37', 0),
  ('e8c1cbf4-b577-41fb-b111-97673aa4df28', '10000000-0000-0000-0000-000000000161', '字典数据查询', NULL, 'system:dictData:list', 2, '', '', NULL, NULL, '', 5, 1, 1, '', NULL, '2026-07-29 16:54:10', NULL, '2026-12-24 11:58:37', 0),
  ('e8d1abfb-95cf-4360-bd3f-f5dcaeef4e2b', '6afe10c4-ba69-4115-98f4-ed4ec077d77f', '任务查询', NULL, 'system:job:list', 2, '', '', NULL, NULL, '', 3, 1, 1, '', NULL, '2026-07-29 16:52:43', NULL, '2026-12-24 11:58:38', 0),
  ('e91d123d-282a-4134-b5bb-4fda22785fa9', '6afe10c4-ba69-4115-98f4-ed4ec077d77f', '新增任务', NULL, 'system:job:add', 2, '', '', NULL, NULL, '', 1, 1, 1, '', NULL, '2026-07-29 16:52:43', NULL, '2026-12-24 11:58:38', 0),
  ('fa74abc0-3643-4110-a9b3-03301d20a111', '10000000-0000-0000-0000-000000000101', '重置密码', NULL, 'system:user:reset', 2, '', '', NULL, NULL, '', 106, 1, 1, '', NULL, '2026-07-29 16:58:22', NULL, '2026-12-24 11:58:38', 0);

-- sys_oauth_config (2 行)
INSERT INTO `sys_oauth_config` (`id`, `platform`, `platform_name`, `icon`, `client_id`, `client_secret`, `redirect_url`, `scope`, `default_role_id`, `status`, `sort_order`, `extra`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('9bbfbfea-8815-44a3-9998-b81843230abe', 'linuxdo', 'Linux.do', 'https://wiki.linux.do/_next/image?url=%2Ffavicon.ico&w=32&q=75', 'CHANGE_ME', 'CHANGE_ME', 'http://localhost:3001/auth/linuxdo', '', '20000000-0000-0000-0000-000000000005', 1, 0, NULL, '', '30000000-0000-0000-0000-000000000001', '2026-10-08 17:05:51', '30000000-0000-0000-0000-000000000001', '2026-10-08 17:07:10', 0),
  ('a82c8bb5-9417-4275-8e0f-79cbc9395cc3', 'GITHUB', 'github', 'i-akar-icons:github-fill', 'CHANGE_ME', 'CHANGE_ME', 'http://localhost:3001/auth/github', '1', '20000000-0000-0000-0000-000000000005', 1, 0, NULL, '', '30000000-0000-0000-0000-000000000001', '2026-09-29 15:49:25', '30000000-0000-0000-0000-000000000001', '2026-09-29 19:26:13', 0);

-- sys_oss_config (1 行)
INSERT INTO `sys_oss_config` (`id`, `config_key`, `config_name`, `service`, `endpoint`, `region`, `bucket_name`, `access_key`, `secret_key`, `domain`, `prefix`, `is_https`, `access_policy`, `is_default`, `verify_status`, `verify_time`, `verify_message`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('646d0825-81b8-4e41-b140-b581cc3333f0', '阿里云', '阿里云', 'aliyun', 'CHANGE_ME', '', 'CHANGE_ME', 'CHANGE_ME', 'CHANGE_ME', 'CHANGE_ME', '', 1, 1, 1, 0, NULL, '', 1, '', NULL, '2026-07-29 15:50:18', '30000000-0000-0000-0000-000000000001', '2026-10-02 15:54:07', 0);

-- sys_role (5 行)
INSERT INTO `sys_role` (`id`, `name`, `code`, `data_scope`, `description`, `is_system`, `sort_order`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('20000000-0000-0000-0000-000000000001', '管理员', 'admin', '1', '系统管理员角色，拥有全部数据权限。', 1, 1, 1, '初始化内置角色', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('20000000-0000-0000-0000-000000000002', '部门经理', 'dept_manager', '4', '可管理本部门及下级部门数据。', 0, 2, 1, '演示角色', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('20000000-0000-0000-0000-000000000003', '业务运营', 'operator', '3', '可维护本部门业务数据。', 0, 3, 1, '演示角色', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('20000000-0000-0000-0000-000000000004', '审计员', 'auditor', '5', '只读审计和日志数据。', 0, 4, 1, '演示角色', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('20000000-0000-0000-0000-000000000005', '访客', 'guest', '5', '仅可查看首页和示例页面。', 0, 5, 1, '演示角色', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0);

-- sys_role_menu (38 行)
INSERT INTO `sys_role_menu` (`id`, `role_id`, `menu_id`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('60000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000100', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000101', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000004', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000102', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000005', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000103', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000006', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000104', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000007', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000111', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000008', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000112', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000009', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000121', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000010', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000122', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000011', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000123', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000012', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000124', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000013', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000300', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000014', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000301', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000015', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000302', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000016', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000303', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000017', '20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000304', 1, '部门经理菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000018', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000001', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000019', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000100', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000020', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000181', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000021', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000182', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000022', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000183', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000023', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000184', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000024', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000185', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000025', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000300', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000026', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000301', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000027', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000302', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000028', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000303', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000029', '20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000304', 1, '业务运营菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000030', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000001', 1, '审计员菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000031', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000210', 1, '审计员菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000032', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000211', 1, '审计员菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000033', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000212', 1, '审计员菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000034', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000221', 1, '审计员菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000035', '20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000222', 1, '审计员菜单授权', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('60000000-0000-0000-0000-000000000036', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000000001', 1, '访客菜单授权', NULL, '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', 0),
  ('60000000-0000-0000-0000-000000000037', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000000300', 1, '访客菜单授权', NULL, '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:36:49', 0),
  ('60000000-0000-0000-0000-000000000038', '20000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000000301', 1, '访客菜单授权', NULL, '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-10-03 15:42:24', 0);

-- sys_user (6 行)
INSERT INTO `sys_user` (`id`, `username`, `password`, `email`, `nickname`, `avatar`, `phone`, `gender`, `dept_id`, `is_admin`, `last_login_time`, `last_login_ip`, `login_fail_count`, `locked_until`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('30000000-0000-0000-0000-000000000001', 'admin', '$scrypt$n=16384,r=8,p=1$HxGLv9pemrhkp5r7EqE2ow$jfnRFSSfX/hASpPFQO0ipZ/sZ4n/KrWuSvrDoM4qOHZSp7bkWrP2NivJG5eCmcXSlZwRIZtW0z58zIx7idip9Q', 'admin@example.com', '管理员', '', '13800000000', 0, '50000000-0000-0000-0000-000000000001', 1, NULL, NULL, 0, NULL, 1, '初始化管理员账号', NULL, '2026-07-23 00:00:00', NULL, '2026-12-24 14:27:03', 0),
  ('30000000-0000-0000-0000-000000000002', 'zhangsan', '$scrypt$n=16384,r=8,p=1$HxGLv9pemrhkp5r7EqE2ow$jfnRFSSfX/hASpPFQO0ipZ/sZ4n/KrWuSvrDoM4qOHZSp7bkWrP2NivJG5eCmcXSlZwRIZtW0z58zIx7idip9Q', 'zhangsan@example.com', '张三', '', '13810000001', 1, '50000000-0000-0000-0000-000000000002', 0, NULL, NULL, 0, NULL, 1, '研发中心部门经理', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000002', '2026-07-29 17:30:09', 0),
  ('30000000-0000-0000-0000-000000000003', 'lisi', '$scrypt$n=16384,r=8,p=1$HxGLv9pemrhkp5r7EqE2ow$jfnRFSSfX/hASpPFQO0ipZ/sZ4n/KrWuSvrDoM4qOHZSp7bkWrP2NivJG5eCmcXSlZwRIZtW0z58zIx7idip9Q', 'lisi@example.com', '李四', '', '13810000002', 1, '50000000-0000-0000-0000-000000000003', 0, NULL, NULL, 0, NULL, 1, '平台组业务运营', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-11-16 11:38:02', 0),
  ('30000000-0000-0000-0000-000000000004', 'wangwu', '$scrypt$n=16384,r=8,p=1$HxGLv9pemrhkp5r7EqE2ow$jfnRFSSfX/hASpPFQO0ipZ/sZ4n/KrWuSvrDoM4qOHZSp7bkWrP2NivJG5eCmcXSlZwRIZtW0z58zIx7idip9Q', 'wangwu@example.com', '王五', '', '13810000003', 1, '50000000-0000-0000-0000-000000000002', 0, NULL, NULL, 0, NULL, 1, '产品组业务运营', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', 0),
  ('30000000-0000-0000-0000-000000000005', 'zhaoliu', '$scrypt$n=16384,r=8,p=1$HxGLv9pemrhkp5r7EqE2ow$jfnRFSSfX/hASpPFQO0ipZ/sZ4n/KrWuSvrDoM4qOHZSp7bkWrP2NivJG5eCmcXSlZwRIZtW0z58zIx7idip9Q', 'zhaoliu@example.com', '赵六', '', '13810000004', 1, '50000000-0000-0000-0000-000000000003', 0, NULL, NULL, 0, NULL, 1, '销售中心部门经理', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', 0),
  ('30000000-0000-0000-0000-000000000006', 'sunqi', '$scrypt$n=16384,r=8,p=1$HxGLv9pemrhkp5r7EqE2ow$jfnRFSSfX/hASpPFQO0ipZ/sZ4n/KrWuSvrDoM4qOHZSp7bkWrP2NivJG5eCmcXSlZwRIZtW0z58zIx7idip9Q', 'sunqi@example.com', '孙七', '', '13810000005', 2, '50000000-0000-0000-0000-000000000002', 0, NULL, NULL, 0, NULL, 1, '华东销售运营', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', '30000000-0000-0000-0000-000000000001', '2026-07-23 00:00:00', 0);

-- sys_user_role (6 行)
INSERT INTO `sys_user_role` (`id`, `user_id`, `role_id`, `status`, `remark`, `created_by`, `created_at`, `updated_by`, `updated_at`, `is_deleted`) VALUES
  ('40000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 1, '管理员角色绑定', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('40000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 1, '部门经理角色绑定', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('40000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000003', 1, '业务运营角色绑定', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('40000000-0000-0000-0000-000000000004', '30000000-0000-0000-0000-000000000004', '20000000-0000-0000-0000-000000000004', 1, '审计员角色绑定', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('40000000-0000-0000-0000-000000000005', '30000000-0000-0000-0000-000000000005', '20000000-0000-0000-0000-000000000005', 1, '访客角色绑定', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0),
  ('40000000-0000-0000-0000-000000000006', '30000000-0000-0000-0000-000000000006', '20000000-0000-0000-0000-000000000003', 1, '业务运营角色绑定', NULL, '2026-07-23 00:00:00', NULL, '2026-07-23 00:00:00', 0);

SET FOREIGN_KEY_CHECKS = 1;
