# aiox-ddd-archetype-std - DDD 脚手架

[Maven Central](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-std/1.0) 坐标为 `dev.aiox:aiox-ddd-archetype-std:1.0`。生成的工程使用 JDK 25、Spring Boot 4.2、MySQL 8.4（ShardingSphere 分库分表）、MyBatis、Redis（Redisson）、Dubbo + Nacos、RocketMQ 和 XXL-JOB，并附带 Docker Compose 管理的本地中间件环境。

只需要 MySQL 和 Redis 时，请使用轻量版 [aiox-ddd-archetype-lite](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-lite)。

## 生成工程

先用 `mvn -version` 确认 Maven 3.10.x 和 JDK 25。在存放新项目的目录中执行以下命令，无需克隆本仓库或先安装脚手架。`archetypeVersion` 指定脚手架版本，`version` 指定新工程的版本；`package` 省略时为 `dev.aiox`。

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-std" "-DarchetypeVersion=1.0" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
```

## 启动生成的工程

启动本地中间件，然后构建并运行应用。Docker 建议分配至少 6 GB 内存。

```shell
cd order-service/docs/dev-ops/environment
java InitEnv.java
docker compose up -d --wait
cd ../../..
mvn clean package
java -jar order-service-app/target/order-service-app.jar
```

`java InitEnv.java` 生成独立的随机密码，已有 `.env` 会保留。`dev` 和 `test` 从工程根目录或 app 模块启动时会自动载入这个文件。应用 HTTP 端口为 8091。单元测试需要中间件，默认跳过；启用方法、端口、账号和容器部署见生成工程中的 `docs/dev-ops/README.zh-CN.md`。

Nacos、XXL-JOB 控制台和 RocketMQ Dashboard 使用默认账号，本地环境只绑定 `127.0.0.1`。部署到服务器前请修改这些账号。

使用 IntelliJ IDEA 时，将项目 SDK 设为 JDK 25，并选择终端正在使用的 Maven 安装和本地仓库。
