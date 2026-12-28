-- Apply to the previous Compose database with xxl-job-admin stopped.
-- Based on the 3.2.0, 3.4.0 and 3.5.0 upgrade notes in
-- https://github.com/xuxueli/xxl-job/blob/3.5.0/doc/XXL-JOB官方文档.md
USE `xxl_job`;

DROP PROCEDURE IF EXISTS `migrate_xxl_job_240_to_350`;
DELIMITER //
CREATE PROCEDURE `migrate_xxl_job_240_to_350`()
BEGIN
    -- Preserve registrations and tasks. Resolve any duplicates before retrying.
    IF EXISTS (SELECT 1 FROM xxl_job_group GROUP BY app_name HAVING COUNT(*) > 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Resolve duplicate xxl_job_group.app_name entries before upgrading';
    END IF;
    IF EXISTS (SELECT 1 FROM xxl_job_registry GROUP BY registry_group, registry_key, registry_value HAVING COUNT(*) > 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Resolve duplicate xxl_job_registry registrations before upgrading';
    END IF;

    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE()
               AND table_name = 'xxl_job_group' AND column_name = 'title') THEN
        ALTER TABLE xxl_job_group
            CHANGE title name VARCHAR(64) NOT NULL COMMENT '执行器名称',
            ADD COLUMN access_token VARCHAR(255) DEFAULT NULL COMMENT '执行器AccessToken' AFTER address_list,
            ADD UNIQUE KEY i_app_name (app_name);
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.statistics WHERE table_schema = DATABASE()
               AND table_name = 'xxl_job_registry' AND index_name = 'i_g_k_v' AND non_unique = 1) THEN
        ALTER TABLE xxl_job_registry
            MODIFY id BIGINT NOT NULL AUTO_INCREMENT,
            DROP INDEX i_g_k_v,
            ADD UNIQUE KEY i_g_k_v (registry_group, registry_key, registry_value);
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE()
               AND table_name = 'xxl_job_info' AND column_name = 'job_desc') THEN
        ALTER TABLE xxl_job_info
            CHANGE job_desc name VARCHAR(255) NOT NULL COMMENT '任务描述',
            MODIFY executor_param TEXT DEFAULT NULL COMMENT '任务参数';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.statistics WHERE table_schema = DATABASE()
                   AND table_name = 'xxl_job_log' AND index_name = 'i_alarm_status') THEN
        ALTER TABLE xxl_job_log
            MODIFY executor_param TEXT DEFAULT NULL COMMENT '任务参数',
            ADD KEY i_alarm_status (alarm_status),
            ADD KEY i_job_group (job_group),
            ADD KEY i_job_id (job_id);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE()
                   AND table_name = 'xxl_job_user' AND column_name = 'token') THEN
        ALTER TABLE xxl_job_user
            MODIFY password VARCHAR(100) NOT NULL COMMENT '密码加密信息',
            ADD COLUMN token VARCHAR(100) DEFAULT NULL COMMENT '登录token' AFTER password;
    END IF;
END//
DELIMITER ;
CALL migrate_xxl_job_240_to_350();
DROP PROCEDURE migrate_xxl_job_240_to_350;

START TRANSACTION;
-- The previous Compose server used default_token for every executor.
UPDATE xxl_job_group SET access_token = 'default_token' WHERE access_token IS NULL;
UPDATE xxl_job_log SET alarm_status = 1 WHERE alarm_status = 0 AND handle_code = 200;
UPDATE xxl_job_user SET password = SHA2('123456', 256) WHERE password = MD5('123456');
COMMIT;

-- Existing custom passwords need a new SHA-256 digest for the chosen password.
SELECT username AS account_requiring_password_reset FROM xxl_job_user WHERE CHAR_LENGTH(password) = 32;
