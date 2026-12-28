# aiox-ddd-archetype-std: DDD project scaffold

English | [简体中文](README.zh-CN.md)

This repository provides a Spring Boot project template organised into DDD (domain-driven design) layers. It has two parts:

- **The sample project** (the six modules at the repository root): a reference implementation you can build and run, used to develop and test the template itself.
- **The Maven archetype `aiox-ddd-archetype-std`** (`scaffold-std/`): a Maven Archetype derived from the sample project. One command generates a new project with the same structure.

For the local middleware environment, building the app and running it in containers, see **[docs/dev-ops/README.md](docs/dev-ops/README.md)**.

## Tech stack

| Area | Choice |
|---|---|
| Foundation | JDK 25, Maven 3.10.x, Spring Boot 4.2 |
| Persistence | MySQL 8.4, MyBatis, ShardingSphere-JDBC (the sample shards across 2 databases) |
| Cache | Redis + Redisson |
| RPC and registry | Dubbo + Nacos 3 |
| Messaging | RocketMQ 5 |
| Job scheduling | XXL-JOB 3 |
| Utilities | Guava, Fastjson |

## Repository layout

```text
aiox-ddd-archetype-std
├── aiox-ddd-archetype-std-app             # Startup and configuration
├── aiox-ddd-archetype-std-trigger         # Trigger layer: HTTP, RPC, MQ listeners, scheduled jobs
├── aiox-ddd-archetype-std-api             # Public interface definitions (RPC interfaces, DTOs)
├── aiox-ddd-archetype-std-domain          # Domain layer: business logic
├── aiox-ddd-archetype-std-infrastructure  # Infrastructure layer: database, cache, external calls
├── aiox-ddd-archetype-std-types           # Shared types: constants, exceptions, standard response
├── docs/dev-ops                             # Local environment and deployment; see docs/dev-ops/README.md
└── scaffold-std                             # Maven archetype aiox-ddd-archetype-std
    └── src/main/resources
        ├── META-INF/maven/archetype-metadata.xml   # Archetype descriptor: which files, and whether variables are replaced
        └── archetype-resources/                    # Template files used to generate new projects
```

## Layered architecture

### Module responsibilities

| Module | Responsibility | Examples | Depends on |
|---|---|---|---|
| `app` | Entry point, global configuration, per-environment config files | `Application`, Redis/thread-pool/XXL-JOB config, `application-{dev,test,prod}.yml`, sharding config | trigger, infrastructure |
| `trigger` | Receives external requests and calls domain services; holds no business logic | `http/Controller`, `rpc/UserService`, `listener/MQListener`, `job/XXLJob` | api, domain, types |
| `api` | Interfaces and data objects exposed to callers; can be packaged separately for them | `IUserService`, `model/` | types |
| `domain` | Core business: aggregates, entities, value objects, domain services, plus the **interfaces** for repositories and external adapters | `domain/xxx/{model,service,repository,adapter}` | types |
| `infrastructure` | Implements the interfaces the domain defines: database, cache, external gateways | `persistent/{dao,po,repository}`, `redis/RedissonService`, `gateway/` | domain |
| `types` | Basic types shared by every layer | `Constants`, `AppException`, `Response` | — |

### Dependencies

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
- **Application service layer**: the template has no application/case layer. If a project grows large enough to need orchestration across several domains, add that module after generating the project.

## Quick start (sample project)

1. Check your toolchain: `mvn -version` should show Maven 3.10.x and Java 25.
2. Start the local middleware; see [docs/dev-ops/README.md](docs/dev-ops/README.md#part-1-local-environment):

   ```shell
   cd docs/dev-ops/environment
   java InitEnv.java
   docker compose up -d --wait
   ```

3. Build and run from the repository root. The default `dev` profile connects to the environment started in the previous step:

   ```shell
   mvn clean package -DskipTests
   java -jar aiox-ddd-archetype-std-app/target/aiox-ddd-archetype-std-app.jar
   ```

   The app serves HTTP on port `8091`. You can also run `Application` directly from your IDE.

## Generating a new project with the archetype

Run this in the directory that will hold the new project. Maven downloads the archetype from [Maven Central](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-std/1.0), so there is nothing to clone or install first. The example generates `order-service`:

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-std" "-DarchetypeVersion=1.0" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
cd order-service
mvn clean package -DskipTests
```

To try local changes to the template, install it with `mvn -f scaffold-std/pom.xml clean install` and add `-DarchetypeCatalog=local` to the command above.

| Parameter | Meaning |
|---|---|
| `groupId` | The new project's groupId |
| `artifactId` | The new project's name, also the prefix of every module (`order-service-app`, `order-service-domain`, …) |
| `version` | The new project's version |
| `package` | Java root package; defaults to `dev.aiox`, set it with e.g. `-Dpackage=com.example.order` |

### 3. What you get

- The same six modules as the sample project, with Java packages renamed to the `package` parameter.
- `docs/dev-ops`: local environment and deployment configuration. `COMPOSE_PROJECT_NAME` in `.env.example` is set to the `artifactId`, so several projects' environments can coexist.
- `.gitignore` and `.gitattributes` (which forces LF line endings for `*.sh`, so the scripts run inside Linux containers).
- The executable JAR at `order-service-app/target/order-service-app.jar`.

In IntelliJ IDEA, set the project SDK to JDK 25 and select the same Maven installation and local repository your terminal uses. More details are in [scaffold-std/README.md](scaffold-std/README.md) (in Chinese).

## Maintaining the archetype

The sample project and `archetype-resources/` are **two copies that must be kept in sync**. After changing the sample project, make the same change in the template; otherwise newly generated projects will differ from the sample.

**Template variables**: filtered files are processed by Velocity, which replaces `${artifactId}`, `${rootArtifactId}`, `${version}`, `${package}` and so on. `archetype-metadata.xml` decides which files are filtered:

| Filtered? | Files |
|---|---|
| Yes | `*.java`, `pom.xml` and other `*.xml`, `*.properties`, `*.txt`, the root `README.md`, `build.sh`, `docs/dev-ops/app/*.sh`, `docs/dev-ops/app/*.yml`, `docs/dev-ops/environment/.env.example`, the app module's `META-INF/spring.factories` |
| No | `*.yml` and `*.yaml` under `src/main/resources`, plus `*.yml`, `*.sql`, `*.conf`, `*.sh`, `*.acl`, `InitEnv.java` and `README*.md` under `docs/dev-ops` |

**Things to watch:**

- In filtered files, Velocity processes directives starting with `#` and comments starting with `##`. To keep a literal `#` or `$`, use `${symbol_pound}` or `${symbol_dollar}` as the existing templates do. Markdown files use `##` for headings, so keep them in an unfiltered file set.
- Maven leaves `.gitignore` and `.gitattributes` out of packages by default, so they never reach the archetype. That's why the template names them `__gitignore__` and `__gitattributes__` and renames them when generating a project.
- The two copies of `docs/dev-ops/environment` should be identical except for `COMPOSE_PROJECT_NAME` in `.env.example` (`${rootArtifactId}` in the template). Check with:

  ```shell
  diff -r -x data -x .env.example docs/dev-ops/environment scaffold-std/src/main/resources/archetype-resources/docs/dev-ops/environment
  ```

**Testing a change**: reinstall the archetype, generate a throwaway project and build it:

```shell
mvn -f scaffold-std/pom.xml clean install
cd <temporary directory>
mvn -B archetype:generate "-DarchetypeCatalog=local" "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-std" "-DarchetypeVersion=1.0" "-DgroupId=demo" "-DartifactId=demo-app" "-Dversion=1.0"
cd demo-app && mvn clean package -DskipTests
```

## Publishing to Maven Central

Publish only `scaffold-std/pom.xml`. Released versions can't be changed or removed, so pick a new version each time and update `archetypeVersion` in the examples. The signing key for `1.0` has the fingerprint `CDD5BEDFB6F108FFC9D760732BB0C632D09C6A91`.

Set up [Maven GPG signing](https://maven.apache.org/plugins/maven-gpg-plugin/sign-mojo.html) with the private key and passphrase kept outside the repository. The `release` profile builds the signed bundle and skips the upload by default:

```shell
mvn -f scaffold-std/pom.xml -Prelease clean deploy
jar --create --file scaffold-std/target/central-publishing/aiox-central.zip --no-manifest -C scaffold-std/target/central-staging dev
```

The second command keeps `/` as the path separator inside the ZIP on Windows. Upload `aiox-central.zip` to the [Central Portal](https://central.sonatype.com/publishing/deployments), then publish manually after validation passes.

## Development and deployment

Starting, configuring and upgrading the local middleware environment (MySQL, Redis, Nacos, XXL-JOB, RocketMQ), and building and running the app as a container, are covered in **[docs/dev-ops/README.md](docs/dev-ops/README.md)**.
