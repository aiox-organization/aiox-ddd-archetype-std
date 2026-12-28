# aiox-ddd-archetype-std - DDD 脚手架

## 安装脚手架

在仓库根目录运行以下命令。确认 `mvn -version` 的输出显示环境中的 Maven 3.10.x 和 JDK 25。

```shell
mvn -version
mvn -f scaffold-std/pom.xml clean install
```

## 生成 Spring Boot 4.2 工程

在存放新项目的目录中生成 `order-service`，然后构建应用。默认 Java 根包为 `dev.aiox`，也可以用 `-Dpackage` 指定其他包名。

```shell
mvn -B archetype:generate "-DarchetypeCatalog=local" "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-std" "-DarchetypeVersion=1.0" "-DgroupId=dev.aiox" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT"
cd order-service
mvn clean package -DskipTests
```

可执行 JAR 位于 `order-service-app/target/order-service-app.jar`。使用 IntelliJ IDEA 时，将项目 SDK 设为 JDK 25，并选择终端正在使用的 Maven 安装及本地仓库。
