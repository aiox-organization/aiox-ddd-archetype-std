#!/bin/sh
# 为 Nacos、XXL-JOB 和应用创建只能访问各自库的 MySQL 账号，可重复执行（会把密码同步为当前环境变量的值）。
# 新数据卷：MySQL 镜像初始化时按文件名顺序自动执行（zz_ 前缀保证在建库脚本之后）。
# 已有数据卷：docker compose exec mysql sh -c 'sh /docker-entrypoint-initdb.d/zz_users.sh'
# 注意：初始化时本文件会被入口脚本 source 执行，因此不要使用 set -u、exit 或 export。

: "${MYSQL_ROOT_PASSWORD:?缺少 MYSQL_ROOT_PASSWORD}"
: "${MYSQL_USER:?缺少 MYSQL_USER}" "${MYSQL_PASSWORD:?缺少 MYSQL_PASSWORD}"
: "${NACOS_DB_USER:?缺少 NACOS_DB_USER}" "${NACOS_DB_PASSWORD:?缺少 NACOS_DB_PASSWORD}"
: "${XXL_JOB_DB_USER:?缺少 XXL_JOB_DB_USER}" "${XXL_JOB_DB_PASSWORD:?缺少 XXL_JOB_DB_PASSWORD}"

MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot <<SQL
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
ALTER USER '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`aiox_ddd_archetype_std_00\`.* TO '${MYSQL_USER}'@'%';
GRANT ALL PRIVILEGES ON \`aiox_ddd_archetype_std_01\`.* TO '${MYSQL_USER}'@'%';

CREATE USER IF NOT EXISTS '${NACOS_DB_USER}'@'%' IDENTIFIED BY '${NACOS_DB_PASSWORD}';
ALTER USER '${NACOS_DB_USER}'@'%' IDENTIFIED BY '${NACOS_DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`nacos_config\`.* TO '${NACOS_DB_USER}'@'%';

CREATE USER IF NOT EXISTS '${XXL_JOB_DB_USER}'@'%' IDENTIFIED BY '${XXL_JOB_DB_PASSWORD}';
ALTER USER '${XXL_JOB_DB_USER}'@'%' IDENTIFIED BY '${XXL_JOB_DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`xxl_job\`.* TO '${XXL_JOB_DB_USER}'@'%';
SQL
