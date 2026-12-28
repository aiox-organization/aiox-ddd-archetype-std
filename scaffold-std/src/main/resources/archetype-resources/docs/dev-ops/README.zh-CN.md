# dev-ops：本地环境与应用部署

[English](README.md) | 简体中文

本目录包含两部分：

- **environment/**：本地开发所需的中间件（MySQL、Redis、Nacos、XXL-JOB、RocketMQ 及管理界面），用 Docker Compose 一键启动。
- **app/**：把应用打成镜像后，以容器方式运行的配置和脚本。

```text
docs/dev-ops
├── environment/
│   ├── docker-compose.yml        # 中间件编排（所有说明以文件头注释为准）
│   ├── .env.example              # 不含密码的配置模板
│   ├── InitEnv.java              # 用 JDK 生成含随机密码的 .env
│   ├── sql/                      # MySQL 首次初始化脚本，按文件名顺序执行
│   │   ├── nacos.sql / xxl_job.sql / aiox_ddd_archetype_std_0*.sql
│   │   └── zz_users.sh           # 为各服务创建独立账号（最后执行）
│   ├── migrations/               # 旧版 Nacos / XXL-JOB 表结构升级脚本
│   ├── redis/                    # redis.conf、ACL 模板 users.acl 和启动脚本 start.sh
│   └── rocketmq/
│       ├── init.sh               # 自动创建 Topic 和消费者组
│       ├── create-topic.sh / create-group.sh   # 手动创建（可选）
│       └── data/                 # broker.conf、消息存储、Dashboard 数据
└── app/
    ├── docker-compose-1.0.yml    # 应用容器，接入本地中间件网络
    └── start.sh / stop.sh        # 启动、停止应用容器
```

---

## 一、本地环境（environment）

### 1. 前置条件

- Docker Desktop（或 Docker Engine）及 Docker Compose v2，即 `docker compose` 命令。
- 建议给 Docker 分配至少 6 GB 内存。全部服务的内存上限合计约 5 GB，空闲时实际占用约 3 GB。

### 2. 首次启动

以下命令都在 `docs/dev-ops/environment` 目录执行。

```shell
java InitEnv.java             # 生成 .env，每个账号使用独立的随机密码
docker compose up -d --wait   # 等所有服务健康检查通过后返回，首次约 1～2 分钟
```

已有 `.env` 时 `InitEnv.java` 不会覆盖它。请对照 `.env.example` 补齐新增变量，否则 Compose 会报缺少变量。

首次启动时会自动完成：

1. MySQL 导入 `sql/` 下的建库脚本，并由 `zz_users.sh` 创建应用、Nacos、XXL-JOB 各自的账号。
2. `rocketmq-init` 等待 Broker 注册后，创建 Topic `test-mq` 和消费者组 `test-group`。

需要管理界面时，加上 `tools` profile：

```shell
docker compose --profile tools up -d --wait
```

也可以在 `.env` 中设置 `COMPOSE_PROFILES=tools`，之后的所有命令都会自动包含管理界面。

### 3. 服务一览

所有端口只绑定 `127.0.0.1`，局域网内的其他机器无法访问。

| 服务 | 镜像版本 | 本机地址 | 账号 | 说明 |
|---|---|---|---|---|
| MySQL | 8.4.13 | `127.0.0.1:13306` | root / 应用账号见 `.env` | 数据保存在命名卷 `mysql-data` |
| Redis | 7.4.12 | `127.0.0.1:6379` | `app` 和 `REDIS_PASSWORD` | 启用 ACL，默认账号已禁用。不持久化，重建容器后数据清空 |
| Nacos | 3.1.1 | 控制台 http://localhost:8082 ，客户端 `8848`、`9848` | nacos / nacos | 单机模式，数据存于 MySQL |
| XXL-JOB Admin | 3.5.0 | http://localhost:9090/xxl-job-admin | admin / 123456 | 调度中心 |
| RocketMQ NameServer | 5.3.1 | `127.0.0.1:9876` | — | |
| RocketMQ Broker | 5.3.1 | `127.0.0.1:10911` 等 | — | 通告地址为 `127.0.0.1`，应用容器通过 `rocketmq-forward` 连接，见[常见问题](#7-常见问题) |
| phpMyAdmin *（tools）* | 5.2.3 | http://localhost:8899 | MySQL 账号 | |
| Redis Commander *（tools）* | 0.9.1 | http://localhost:8081 | 见 `.env` | |
| RocketMQ Dashboard *（tools）* | 2.1.0 | http://localhost:8080 | admin / admin | 账号在 `rocketmq/data/console/store/users.properties` |

### 4. 常用命令

| 操作 | 命令 |
|---|---|
| 启动 | `docker compose up -d --wait` |
| 启动（含管理界面） | `docker compose --profile tools up -d --wait` |
| 查看状态 | `docker compose ps -a` |
| 查看日志 | `docker compose logs -f nacos` |
| 停止并删除容器（保留数据） | `docker compose --profile tools down` |
| 停止并清空所有数据 | `docker compose --profile tools down -v` |
| 进入 MySQL | `docker compose exec mysql mysql -uroot -p` |
| 手动创建 Topic | `sh rocketmq/create-topic.sh`（先修改脚本中的名称） |

停止时要带上 `--profile tools`。不带的话，`docker compose down` 会把三个管理界面的容器留下。

### 5. 配置说明（.env）

| 变量 | 作用 |
|---|---|
| `COMPOSE_PROJECT_NAME` | 项目名，作为容器名和数据卷名的前缀（如 `<项目名>-mysql-1`）。每个工程应唯一，多个工程的环境才能共存 |
| `COMPOSE_PROFILES` | 设为 `tools` 时默认启动管理界面 |
| `MYSQL_ROOT_PASSWORD` | MySQL root 密码，只用于管理、迁移和 phpMyAdmin |
| `APP_DB_USER` / `APP_DB_PASSWORD` | 应用账号，只能访问 `aiox_ddd_archetype_std_00`、`aiox_ddd_archetype_std_01`。应用在 `dev`、`test` 下直接读取 |
| `NACOS_DB_USER` / `NACOS_DB_PASSWORD` | Nacos 账号，只能访问 `nacos_config` |
| `XXL_JOB_DB_USER` / `XXL_JOB_DB_PASSWORD` | XXL-JOB 账号，只能访问 `xxl_job` |
| `NACOS_AUTH_*` | Nacos 服务端身份标识和 JWT 签名密钥 |
| `REDIS_PASSWORD` | Redis 中 `app` 账号的密码，应用和健康检查使用 |
| `REDIS_ADMIN_PASSWORD` | Redis 中 `commander` 账号的密码，管理工具连接 Redis 时使用 |
| `REDIS_COMMANDER_USER` / `REDIS_COMMANDER_PASSWORD` | Redis Commander 网页登录账号 |
| `APP_DB_PORT` / `REDIS_PORT` | 宿主机访问 MySQL、Redis 的端口，默认 13306、6379 |
| `APP_PORT` | 应用容器在本机的访问端口，默认 8091 |
| `ENV_NETWORK` | 应用容器要加入的网络。启动应用时覆盖了环境项目名的话，填 `<项目名>_my-network` |

缺少 `.env` 或其中的密码为空时，Compose 会直接报错，不会用空密码启动。

**修改 MySQL 账号密码后：**

- 新数据卷：直接生效。
- 已有数据卷：执行下面的命令同步账号和密码。root 密码只在首次初始化时生效，之后需在 MySQL 中自行修改。

  ```shell
  docker compose exec mysql sh -c 'sh /docker-entrypoint-initdb.d/zz_users.sh'
  ```

  命令写成 `sh -c '…'` 的形式，是为了避免 Git Bash 把 `/docker-entrypoint-…` 改写成 Windows 路径。

**修改 RocketMQ Topic 或消费者组：** 编辑 `docker-compose.yml` 中 `rocketmq-init` 服务的 `ROCKETMQ_TOPICS` 和 `ROCKETMQ_GROUPS`（多个名称用空格分隔），然后执行 `docker compose up -d`。

### 6. 运行策略

- **健康检查与启动顺序**：Nacos 和 XXL-JOB 等 MySQL 健康后才启动，Broker 等 NameServer 健康后才启动。`up --wait` 会等到所有服务健康后才返回。
- **重启策略**：常驻服务使用 `unless-stopped`，手动停止后不会随 Docker 启动而自动拉起。一次性的 `*-init` 服务不会重启。
- **日志**：所有容器的日志按 10 MB × 3 个文件轮转。
- **内存**：各 Java 服务都限制了堆大小和容器内存上限，避免占满宿主机内存。

  | 服务 | JVM 堆 | 容器上限 |
  |---|---|---|
  | Nacos | 256m～512m | 1G |
  | XXL-JOB | 128m～256m | 512M |
  | RocketMQ NameServer | 256m | 512M |
  | RocketMQ Broker | 512m + 直接内存 256m | 1536M |
  | RocketMQ Dashboard | 128m～256m | 512M |
  | MySQL | — | 512M |
  | Redis | `maxmemory` 192m | 256M |

- **数据位置**：MySQL 数据在命名卷 `<项目名>_mysql-data`。RocketMQ 消息存储在 `rocketmq/data/rocketmq/store`，XXL-JOB 日志在 `data/`，这两处都已被 git 忽略。

### 7. 常见问题

**`up --wait` 成功了，但 Topic 没有创建？**
`up --wait` 不会因一次性服务失败而报错，请执行 `docker compose logs rocketmq-init` 查看结果。成功时会输出两行 `... success.`。

**应用运行在容器里时连不上 RocketMQ？**
Broker 向客户端通告的地址是 `127.0.0.1`（`rocketmq/data/rocketmq/conf/broker.conf` 中的 `brokerIP1`）。`docs/dev-ops/app` 中的编排用 `rocketmq-forward` 处理了这一点。用其他方式运行应用容器时，需要做同样的端口转发。

**端口被占用？**
同时运行多个工程的环境时，容器名和数据卷已按项目名隔离，但宿主机端口仍会冲突。请停掉另一个环境，或修改 `docker-compose.yml` 中的端口映射。

**`.sh` 脚本在容器中报 `\r` 相关错误？**
脚本必须是 LF 换行。仓库的 `.gitattributes` 已对 `*.sh` 强制使用 LF；如果是在此之前检出的文件，请重新检出。

### 8. 从旧版本升级

旧版环境使用固定容器名、`mysql-job-dbdata` 匿名卷、Nacos 2.2.3 和 XXL-JOB 2.4.0。升级需要执行一次以下步骤，**先备份数据**。旧版的项目名默认是目录名 `environment`。

```shell
java InitEnv.java
# 把 .env 中的 MYSQL_ROOT_PASSWORD 改为旧环境的 root 密码，旧数据沿用它
OLD=$(docker inspect -f '{{range .Mounts}}{{.Name}}{{end}}' mysql-job-dbdata)
docker compose -p environment --profile tools down --remove-orphans
docker compose run --rm --no-deps --entrypoint sh -v "$OLD":/from mysql -c 'cp -a /from/. /var/lib/mysql/'
docker compose up -d --wait mysql
docker compose exec mysql mysql -uroot -p -e "source /migrations/nacos-2.2.3-to-3.1.1.sql"
docker compose exec mysql mysql -uroot -p -e "source /migrations/xxl-job-2.4.0-to-3.5.0.sql"
docker compose exec mysql sh -c 'sh /docker-entrypoint-initdb.d/zz_users.sh'
docker compose up -d --wait
# 确认数据完整后删除旧卷
docker volume rm "$OLD"
```

如果旧数据中的 Nacos、XXL-JOB 表结构已经是新版本，跳过两条 `source /migrations/...` 命令。

---

## 二、应用（app）

### 1. 配置文件与环境

`dev`、`test` 从工程根目录或 app 模块目录启动时，会读取 `docs/dev-ops/environment/.env`，系统环境变量优先。`prod` 不读取本地文件。

应用的 Spring 配置在 `<artifactId>-app/src/main/resources/`，**打包时**通过 Maven profile 决定使用哪个配置：

| Maven profile | Spring 配置 | 用途 | 中间件地址 |
|---|---|---|---|
| `dev`（默认） | `application-dev.yml` | 本地开发，连接上面的本地环境 | 默认 `127.0.0.1`，账号密码取自 `.env` |
| `test` | `application-test.yml` | 测试环境 | 从环境变量读取，未设置时使用本地默认值 |
| `prod` | `application-prod.yml` | 生产环境 | 从环境变量读取，数据库主机、账号和密码必须设置 |

应用使用的变量：

| 变量 | 默认值 | 说明 |
|---|---|---|
| `APP_DB_HOST` / `APP_DB_PORT` | `127.0.0.1` / `13306`（`prod`：主机必填，端口 `3306`） | 分库分表数据源地址 |
| `APP_DB_USER` / `APP_DB_PASSWORD` | `aiox_ddd` / 空（`prod` 均必填） | 数据库账号。`prod` 缺少主机、账号或密码时启动直接失败 |
| `REDIS_HOST` / `REDIS_PORT` | `127.0.0.1` / `6379` | Redis 地址 |
| `REDIS_USERNAME` / `REDIS_PASSWORD` | `app` / 空 | 密码为空时不发送认证信息 |
| `NACOS_ADDR` | `127.0.0.1:8848` | Dubbo 注册中心 |
| `ROCKETMQ_NAME_SERVER` | `127.0.0.1:9876` | RocketMQ NameServer |
| `XXL_JOB_ADMIN_ADDRESSES` | `http://localhost:9090/xxl-job-admin` | 调度中心地址 |
| `XXL_JOB_ACCESS_TOKEN` | `default_token` | 调度中心通信令牌，需与调度中心一致 |

应用占用的端口：HTTP `8091`，XXL-JOB 执行器 `9999`，Dubbo 端口自动分配。

### 2. 本地开发运行

1. 按[第一部分](#一本地环境environment)启动本地环境。
2. 在 IDE 中直接运行应用的 `Application` 主类，或者先打包再运行 JAR（工程根目录执行）：

   ```shell
   mvn clean package -DskipTests
   java -jar <artifactId>-app/target/<artifactId>-app.jar
   ```

默认的 `dev` profile 已经指向本地环境，并从 `.env` 读取密码。

运行单元测试需要中间件已启动。测试默认跳过，执行时把 app 模块 `pom.xml` 中 surefire 的 `skipTests` 改为 `false`。

### 3. 构建镜像

在 `<artifactId>-app` 目录执行：

```shell
mvn -f ../pom.xml clean package -DskipTests
sh build.sh          # 生成镜像 aiox/<artifactId>-app:<version>
```

- `Dockerfile` 基于 `eclipse-temurin:25-jre`，时区为 PRC，把 `target/*-app.jar` 复制为 `/app.jar`。
- 运行时可通过环境变量传入 JVM 参数 `JAVA_OPTS`（如 `-Xms256m -Xmx512m`）和应用参数 `PARAMS`。
- 推送到自己的仓库时，修改 `build.sh` 和 `docker-compose-1.0.yml` 中的 `aiox` 前缀。需要同时构建 amd64 和 arm64 镜像时，使用脚本中注释掉的 `docker buildx` 命令。

### 4. 以容器方式运行

先按[第一部分](#一本地环境environment)启动中间件，再在 `docs/dev-ops/app` 目录执行：

```shell
sh start.sh          # 启动应用并等待健康检查通过
sh stop.sh           # 停止应用
```

两个脚本都使用 `docker-compose-1.0.yml`：

- 应用使用 `prod` 配置，数据库和 Redis 的密码取自 `../environment/.env`。
- 应用加入中间件网络，用服务名访问 MySQL、Redis、Nacos、XXL-JOB 和 RocketMQ NameServer。
- `rocketmq-forward` 把容器内的 `127.0.0.1:10911` 转发给 Broker，宿主机上的应用和容器中的应用因此都能连接 RocketMQ。
- HTTP 端口只绑定 `127.0.0.1`，日志写到 `docs/dev-ops/app/log/`。

Windows 下在 Git Bash 中运行脚本，或直接执行：

```shell
docker compose -p <artifactId>-app --env-file ../environment/.env -f docker-compose-1.0.yml up -d --wait
```

这套编排用于在本机验证镜像。部署到服务器时，通过环境变量指向服务器上的中间件。
