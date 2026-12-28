#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
${symbol_pound} ${artifactId}

[English](README.md) | 简体中文

本工程由 Maven 脚手架 `aiox-ddd-archetype-std` 生成，是一个基于 DDD（领域驱动设计）分层的 Spring Boot 工程。

本地中间件环境、应用打包和容器部署的说明见 **[docs/dev-ops/README.zh-CN.md](docs/dev-ops/README.zh-CN.md)**。

${symbol_pound}${symbol_pound} 技术栈

| 类别 | 选型 |
|---|---|
| 基础 | JDK 25、Maven 3.10.x、Spring Boot 4.2 |
| 持久化 | MySQL 8.4、MyBatis、ShardingSphere-JDBC（示例为 2 库分库分表） |
| 缓存 | Redis + Redisson |
| RPC 与注册中心 | Dubbo + Nacos 3 |
| 消息 | RocketMQ 5 |
| 任务调度 | XXL-JOB 3 |
| 工具 | Guava、Fastjson |

${symbol_pound}${symbol_pound} 工程结构

```text
${artifactId}
├── ${artifactId}-app             ${symbol_pound} 启动与配置
├── ${artifactId}-trigger         ${symbol_pound} 触发层：HTTP、RPC、MQ 监听、定时任务
├── ${artifactId}-api             ${symbol_pound} 对外接口定义（RPC 接口、DTO）
├── ${artifactId}-domain          ${symbol_pound} 领域层：业务逻辑
├── ${artifactId}-infrastructure  ${symbol_pound} 基础设施层：数据库、缓存、外部调用
├── ${artifactId}-types           ${symbol_pound} 通用类型：常量、异常、统一响应
└── docs/dev-ops                 ${symbol_pound} 本地环境与部署，见 docs/dev-ops/README.zh-CN.md
```

${symbol_pound}${symbol_pound} 分层架构

${symbol_pound}${symbol_pound}${symbol_pound} 模块职责

| 模块 | 职责 | 示例内容 | 依赖 |
|---|---|---|---|
| `app` | 应用入口、全局配置、各环境的配置文件 | `Application`、Redis/线程池/XXL-JOB 配置、`application-{dev,test,prod}.yml`、分库分表配置 | trigger、infrastructure |
| `trigger` | 接收外部请求并调用领域服务，不写业务逻辑 | `http/Controller`、`rpc/UserService`、`listener/MQListener`、`job/XXLJob` | api、domain、types |
| `api` | 对外暴露的接口和数据对象，可单独打包给调用方 | `IUserService`、`model/` | types |
| `domain` | 核心业务：聚合、实体、值对象、领域服务，以及仓储和外部适配的**接口** | `domain/xxx/{model,service,repository,adapter}` | types |
| `infrastructure` | 实现领域层定义的接口：数据库、缓存、外部网关 | `persistent/{dao,po,repository}`、`redis/RedissonService`、`gateway/` | domain |
| `types` | 各层共用的基础类型 | `Constants`、`AppException`、`Response` | — |

${symbol_pound}${symbol_pound}${symbol_pound} 依赖关系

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
- **应用服务层**：模板没有提供 application/case 层。工程较大、需要编排多个领域时，可自行新增该模块。

${symbol_pound}${symbol_pound} 快速开始

1. 确认工具链：`mvn -version` 应显示 Maven 3.10.x，Java 版本为 25。
2. 启动本地中间件，参见 [docs/dev-ops/README.zh-CN.md](docs/dev-ops/README.zh-CN.md${symbol_pound}一本地环境environment)：

   ```shell
   cd docs/dev-ops/environment
   java InitEnv.java
   docker compose up -d --wait
   ```

3. 在工程根目录构建并运行（默认使用 `dev` 配置，连接上一步启动的本地环境）：

   ```shell
   mvn clean package -DskipTests
   java -jar ${artifactId}-app/target/${artifactId}-app.jar
   ```

   应用 HTTP 端口为 `8091`。也可以在 IDE 中直接运行 `Application`。

`${artifactId}-app/src/test` 下的测试会连接 MySQL 和 Redis，运行前请先启动本地环境。

使用 IntelliJ IDEA 时，将项目 SDK 设为 JDK 25，并选择终端正在使用的 Maven 安装及本地仓库。

${symbol_pound}${symbol_pound} 开发与部署

本地中间件环境（MySQL、Redis、Nacos、XXL-JOB、RocketMQ）的启动、配置、升级，以及应用的镜像构建和容器运行，见 **[docs/dev-ops/README.zh-CN.md](docs/dev-ops/README.zh-CN.md)**。
