#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
${symbol_pound} ${artifactId}

English | [简体中文](README.zh-CN.md)

This project was generated from the `aiox-ddd-archetype-std` Maven archetype. It is a Spring Boot project organised into DDD (domain-driven design) layers.

For the local middleware environment, building the app and running it in containers, see **[docs/dev-ops/README.md](docs/dev-ops/README.md)**.

${symbol_pound}${symbol_pound} Tech stack

| Area | Choice |
|---|---|
| Foundation | JDK 25, Maven 3.10.x, Spring Boot 4.2 |
| Persistence | MySQL 8.4, MyBatis, ShardingSphere-JDBC (the sample shards across 2 databases) |
| Cache | Redis + Redisson |
| RPC and registry | Dubbo + Nacos 3 |
| Messaging | RocketMQ 5 |
| Job scheduling | XXL-JOB 3 |
| Utilities | Guava, Fastjson |

${symbol_pound}${symbol_pound} Project layout

```text
${artifactId}
├── ${artifactId}-app             ${symbol_pound} Startup and configuration
├── ${artifactId}-trigger         ${symbol_pound} Trigger layer: HTTP, RPC, MQ listeners, scheduled jobs
├── ${artifactId}-api             ${symbol_pound} Public interface definitions (RPC interfaces, DTOs)
├── ${artifactId}-domain          ${symbol_pound} Domain layer: business logic
├── ${artifactId}-infrastructure  ${symbol_pound} Infrastructure layer: database, cache, external calls
├── ${artifactId}-types           ${symbol_pound} Shared types: constants, exceptions, standard response
└── docs/dev-ops                 ${symbol_pound} Local environment and deployment; see docs/dev-ops/README.md
```

${symbol_pound}${symbol_pound} Layered architecture

${symbol_pound}${symbol_pound}${symbol_pound} Module responsibilities

| Module | Responsibility | Examples | Depends on |
|---|---|---|---|
| `app` | Entry point, global configuration, per-environment config files | `Application`, Redis/thread-pool/XXL-JOB config, `application-{dev,test,prod}.yml`, sharding config | trigger, infrastructure |
| `trigger` | Receives external requests and calls domain services; holds no business logic | `http/Controller`, `rpc/UserService`, `listener/MQListener`, `job/XXLJob` | api, domain, types |
| `api` | Interfaces and data objects exposed to callers; can be packaged separately for them | `IUserService`, `model/` | types |
| `domain` | Core business: aggregates, entities, value objects, domain services, plus the **interfaces** for repositories and external adapters | `domain/xxx/{model,service,repository,adapter}` | types |
| `infrastructure` | Implements the interfaces the domain defines: database, cache, external gateways | `persistent/{dao,po,repository}`, `redis/RedissonService`, `gateway/` | domain |
| `types` | Basic types shared by every layer | `Constants`, `AppException`, `Response` | — |

${symbol_pound}${symbol_pound}${symbol_pound} Dependencies

```text
app ──→ trigger ──→ api ──────┐
 │         │                  ↓
 │         └──────→ domain ──→ types
 │                    ↑
 └──→ infrastructure ─┘
```

- **Dependency inversion**: `domain` only defines the repository (`repository`) and external adapter (`adapter`) interfaces; `infrastructure` implements them. The domain layer therefore doesn't depend on MyBatis, Redis or any other specific technology, and swapping an implementation doesn't touch business code.
- **Call direction**: `trigger` → `domain` service → `repository` interface → `infrastructure` implementation.
- **Adding a business domain**: create a package under `domain` modelled on `xxx` and `yyy`, organised into `model/aggregate`, `model/entity`, `model/valobj`, `service`, `repository` and `adapter`.
- **Application service layer**: the template has no application/case layer. If the project grows large enough to need orchestration across several domains, add that module yourself.

${symbol_pound}${symbol_pound} Quick start

1. Check your toolchain: `mvn -version` should show Maven 3.10.x and Java 25.
2. Start the local middleware; see [docs/dev-ops/README.md](docs/dev-ops/README.md${symbol_pound}part-1-local-environment):

   ```shell
   cd docs/dev-ops/environment
   java InitEnv.java
   docker compose up -d --wait
   ```

3. Build and run from the project root. The default `dev` profile connects to the environment started in the previous step:

   ```shell
   mvn clean package -DskipTests
   java -jar ${artifactId}-app/target/${artifactId}-app.jar
   ```

   The app serves HTTP on port `8091`. You can also run `Application` directly from your IDE.

The tests under `${artifactId}-app/src/test` connect to MySQL and Redis, so start the local environment before running them.

In IntelliJ IDEA, set the project SDK to JDK 25 and select the same Maven installation and local repository your terminal uses.

${symbol_pound}${symbol_pound} Development and deployment

Starting, configuring and upgrading the local middleware environment (MySQL, Redis, Nacos, XXL-JOB, RocketMQ), and building and running the app as a container, are covered in **[docs/dev-ops/README.md](docs/dev-ops/README.md)**.
