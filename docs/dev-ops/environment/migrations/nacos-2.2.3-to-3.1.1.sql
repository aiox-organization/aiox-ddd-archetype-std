-- Apply once to the existing Nacos 2.2.3 database from this Compose project
-- before starting Nacos 3.1.1. Keep legacy beta/tag tables for Nacos data migration.
-- https://nacos.io/docs/v3.1/manual/admin/upgrading/
USE `nacos_config`;

CREATE TABLE IF NOT EXISTS `config_info_gray` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `data_id` varchar(255) NOT NULL,
  `group_id` varchar(128) NOT NULL,
  `content` longtext NOT NULL,
  `md5` varchar(32) DEFAULT NULL,
  `src_user` text,
  `src_ip` varchar(100) DEFAULT NULL,
  `gmt_create` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `gmt_modified` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `app_name` varchar(128) DEFAULT NULL,
  `tenant_id` varchar(128) DEFAULT '',
  `gray_name` varchar(128) NOT NULL,
  `gray_rule` text NOT NULL,
  `encrypted_data_key` varchar(256) NOT NULL DEFAULT '',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_configinfogray_datagrouptenantgray` (`data_id`,`group_id`,`tenant_id`,`gray_name`),
  KEY `idx_dataid_gmt_modified` (`data_id`,`gmt_modified`),
  KEY `idx_gmt_modified` (`gmt_modified`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

ALTER TABLE `config_info`
  MODIFY COLUMN `encrypted_data_key` text NOT NULL DEFAULT (''),
  MODIFY COLUMN `src_ip` varchar(50) DEFAULT NULL,
  MODIFY COLUMN `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  MODIFY COLUMN `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE `his_config_info`
  MODIFY COLUMN `encrypted_data_key` text NOT NULL DEFAULT (''),
  MODIFY COLUMN `src_ip` varchar(50) DEFAULT NULL,
  MODIFY COLUMN `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  MODIFY COLUMN `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ADD COLUMN `publish_type` varchar(50) DEFAULT 'formal',
  ADD COLUMN `gray_name` varchar(50) DEFAULT NULL,
  ADD COLUMN `ext_info` longtext DEFAULT NULL;

ALTER TABLE `group_capacity`
  MODIFY COLUMN `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  MODIFY COLUMN `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE `tenant_capacity`
  MODIFY COLUMN `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  MODIFY COLUMN `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP;
