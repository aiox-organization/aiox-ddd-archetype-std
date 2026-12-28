# aiox-ddd-archetype-std：DDD 工程脚手架

[English](README.md) | 简体中文

本仓库提供一套基于 DDD（领域驱动设计）分层的 Spring Boot 工程模板，包含两部分：

- **示例工程**（仓库根目录的 6 个模块）：可直接构建、运行的参考实现，用来开发和验证模板本身。
- **Maven 脚手架 `aiox-ddd-archetype-std`**（`scaffold-std/`）：由示例工程整理而成的 Maven Archetype，一条命令即可生成结构相同的新工程。

本地中间件环境、应用打包和容器部署的说明见 **[docs/dev-ops/README.zh-CN.md](docs/dev-ops/README.zh-CN.md)**。

## 技术栈

| 类别 | 选型 |
|---|---|
| 基础 | JDK 25、Maven 3.10.x、Spring Boot 4.2 |
| 持久化 | MySQL 8.4、MyBatis、ShardingSphere-JDBC（示例为 2 库分库分表） |
| 缓存 | Redis + Redisson |
| RPC 与注册中心 | Dubbo + Nacos 3 |
| 消息 | RocketMQ 5 |
| 任务调度 | XXL-JOB 3 |
| 工具 | Guava、Fastjson |

## 仓库结构

```text
aiox-ddd-archetype-std
├── aiox-ddd-archetype-std-app             # 启动与配置
├── aiox-ddd-archetype-std-trigger         # 触发层：HTTP、RPC、MQ 监听、定时任务
├── aiox-ddd-archetype-std-api             # 对外接口定义（RPC 接口、DTO）
├── aiox-ddd-archetype-std-domain          # 领域层：业务逻辑
├── aiox-ddd-archetype-std-infrastructure  # 基础设施层：数据库、缓存、外部调用
├── aiox-ddd-archetype-std-types           # 通用类型：常量、异常、统一响应
├── docs/dev-ops                             # 本地环境与部署，见 docs/dev-ops/README.zh-CN.md
└── scaffold-std                             # Maven 脚手架 aiox-ddd-archetype-std
    └── src/main/resources
        ├── META-INF/maven/archetype-metadata.xml   # 脚手架描述：哪些文件、是否替换变量
        └── archetype-resources/                    # 生成新工程时使用的模板文件
```

## 分层架构

### 模块职责

| 模块 | 职责 | 示例内容 | 依赖 |
|---|---|---|---|
| `app` | 应用入口、全局配置、各环境的配置文件 | `Application`、Redis/线程池/XXL-JOB 配置、`application-{dev,test,prod}.yml`、分库分表配置 | trigger、infrastructure |
| `trigger` | 接收外部请求并调用领域服务，不写业务逻辑 | `http/Controller`、`rpc/UserService`、`listener/MQListener`、`job/XXLJob` | api、domain、types |
| `api` | 对外暴露的接口和数据对象，可单独打包给调用方 | `IUserService`、`model/` | types |
| `domain` | 核心业务：聚合、实体、值对象、领域服务，以及仓储和外部适配的**接口** | `domain/xxx/{model,service,repository,adapter}` | types |
| `infrastructure` | 实现领域层定义的接口：数据库、缓存、外部网关 | `persistent/{dao,po,repository}`、`redis/RedissonService`、`gateway/` | domain |
| `types` | 各层共用的基础类型 | `Constants`、`AppException`、`Response` | — |

### 依赖关系

```text
app ──→ trigger ──→ api ──────┐
 │         │                  ↓
 │         └──────→ domain ──→ types
 │                    ↑
 └──→ infrastructure ─┘
```

- **依赖倒置**：`domain` 只定义仓储（`repository`）和外部适配（`adapter`）接口，由 `infrastructure` 实现。领域层因此不依赖 MyBatis、Redis 等具体技术，替换实现时不影响业务代码。
- **调用方向**：`trigger` → `domain` 领域服务 → `repository` 接口 → `infrastructure` 实现。
- **新增业务领域**：在 `domain` 下参照 `xxx`、`yyy` 新建一个包，按 `model/aggregate`、`model/entity`、`model/valobj`、`service`、`repository`、`adapter` 组织代码。
- **应用服务层**：模板没有提供 application/case 层。工程较大、需要编排多个领域时，可在生成工程后自行新增该模块。

## 快速开始（示例工程）

1. 确认工具链：`mvn -version` 应显示 Maven 3.10.x，Java 版本为 25。
2. 启动本地中间件，参见 [docs/dev-ops/README.zh-CN.md](docs/dev-ops/README.zh-CN.md#一本地环境environment)：

   ```shell
   cd docs/dev-ops/environment
   java InitEnv.java
   docker compose up -d --wait
   ```

3. 在仓库根目录构建并运行（默认使用 `dev` 配置，连接上一步启动的本地环境）：

   ```shell
   mvn clean package -DskipTests
   java -jar aiox-ddd-archetype-std-app/target/aiox-ddd-archetype-std-app.jar
   ```

   应用 HTTP 端口为 `8091`。也可以在 IDE 中直接运行 `Application`。

## 使用脚手架生成新工程

在存放新项目的目录中执行。Maven 会从 [Maven Central](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-std/1.0) 下载脚手架，无需先克隆或安装本仓库。示例生成 `order-service`：

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-std" "-DarchetypeVersion=1.0" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
cd order-service
mvn clean package -DskipTests
```

要验证对模板的本地改动，先执行 `mvn -f scaffold-std/pom.xml clean install`，再给上面的命令加上 `-DarchetypeCatalog=local`。

| 参数 | 说明 |
|---|---|
| `groupId` | 新工程的 groupId |
| `artifactId` | 新工程名，也是各模块名前缀（`order-service-app`、`order-service-domain`……） |
| `version` | 新工程版本 |
| `package` | Java 包名，默认 `dev.aiox`，可用 `-Dpackage=com.example.order` 指定 |

### 3. 生成结果

- 与示例工程相同的 6 个模块，Java 包名替换为 `package` 参数。
- `docs/dev-ops`：本地环境和部署配置。`.env.example` 中的 `COMPOSE_PROJECT_NAME` 自动取 `artifactId`，所以多个工程的环境可以共存。
- `.gitignore`、`.gitattributes`（`*.sh` 强制 LF 换行，保证脚本能在 Linux 容器中执行）。
- 可执行 JAR 位于 `order-service-app/target/order-service-app.jar`。

使用 IntelliJ IDEA 时，将项目 SDK 设为 JDK 25，并选择终端正在使用的 Maven 安装及本地仓库。更多说明见 [scaffold-std/README.md](scaffold-std/README.md)。

## 维护脚手架

示例工程和 `archetype-resources/` 是**两份需要同步维护**的文件。修改示例工程后，要把相同的改动同步到模板中，否则生成的新工程会与示例工程不一致。

**模板变量**：被过滤（filtered）的文件会经过 Velocity 处理，`${artifactId}`、`${rootArtifactId}`、`${version}`、`${package}` 等会被替换。是否过滤由 `archetype-metadata.xml` 决定：

| 是否过滤 | 文件 |
|---|---|
| 过滤 | `*.java`、`pom.xml` 及其他 `*.xml`、`*.properties`、`*.txt`、`README.md`（根目录）、`build.sh`、`docs/dev-ops/app/*.sh`、`docs/dev-ops/app/*.yml`、`docs/dev-ops/environment/.env.example`、app 模块的 `META-INF/spring.factories` |
| 不过滤 | `src/main/resources` 下的 `*.yml`、`*.yaml`，以及 `docs/dev-ops` 下的 `*.yml`、`*.sql`、`*.conf`、`*.sh`、`*.acl`、`InitEnv.java`、`README*.md` |

**注意事项：**

- 被过滤的文件中，`#` 开头的 Velocity 指令和 `##` 注释会被处理。需要保留字面 `#`、`$` 时，参照现有模板使用 `${symbol_pound}`、`${symbol_dollar}`。Markdown 文件因为标题使用 `##`，应放在不过滤的文件集中。
- `.gitignore`、`.gitattributes` 属于 Maven 打包时默认排除的文件，不会进入脚手架。因此它们在模板中命名为 `__gitignore__`、`__gitattributes__`，生成工程时再重命名。
- `docs/dev-ops/environment` 两份应保持一致，只有 `.env.example` 中的 `COMPOSE_PROJECT_NAME` 不同（模板中为 `${rootArtifactId}`）。可以用下面的命令检查：

  ```shell
  diff -r -x data -x .env.example docs/dev-ops/environment scaffold-std/src/main/resources/archetype-resources/docs/dev-ops/environment
  ```

**验证改动**：重新安装脚手架，生成一个临时工程并构建：

```shell
mvn -f scaffold-std/pom.xml clean install
cd <临时目录>
mvn -B archetype:generate "-DarchetypeCatalog=local" "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-std" "-DarchetypeVersion=1.0" "-DgroupId=demo" "-DartifactId=demo-app" "-Dversion=1.0"
cd demo-app && mvn clean package -DskipTests
```

## 发布到 Maven Central

只发布 `scaffold-std/pom.xml`。已发布的版本无法修改或删除，每次发布使用新版本号，并同步更新生成命令中的 `archetypeVersion`。`1.0` 的签名密钥指纹为 `CDD5BEDFB6F108FFC9D760732BB0C632D09C6A91`。

配置好 [Maven GPG 签名](https://maven.apache.org/plugins/maven-gpg-plugin/sign-mojo.html)，私钥和口令保存在仓库外。`release` profile 默认只生成带签名的发布包，跳过上传：

```shell
mvn -f scaffold-std/pom.xml -Prelease clean deploy
jar --create --file scaffold-std/target/central-publishing/aiox-central.zip --no-manifest -C scaffold-std/target/central-staging dev
```

第二条命令保证 ZIP 内的路径使用 `/`，适用于 Windows。把 `aiox-central.zip` 上传到 [Central Portal](https://central.sonatype.com/publishing/deployments)，校验通过后手动确认发布。

## 开发与部署

本地中间件环境（MySQL、Redis、Nacos、XXL-JOB、RocketMQ）的启动、配置、升级，以及应用的镜像构建和容器运行，见 **[docs/dev-ops/README.zh-CN.md](docs/dev-ops/README.zh-CN.md)**。
