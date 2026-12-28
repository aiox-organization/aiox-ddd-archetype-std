# dev-ops: local environment and deployment

English | [简体中文](README.zh-CN.md)

This directory has two parts:

- **environment/**: the middleware needed for local development (MySQL, Redis, Nacos, XXL-JOB, RocketMQ and admin UIs), started together with Docker Compose.
- **app/**: configuration and scripts for running the application as a container once it has been built into an image.

```text
docs/dev-ops
├── environment/
│   ├── docker-compose.yml        # Middleware stack (the header comments are the reference)
│   ├── .env.example              # Configuration template without passwords
│   ├── InitEnv.java              # Generates .env with random passwords using the JDK
│   ├── sql/                      # MySQL first-run init scripts, run in file-name order
│   │   ├── nacos.sql / xxl_job.sql / aiox_ddd_archetype_std_0*.sql
│   │   └── zz_users.sh           # Creates a separate account per service (runs last)
│   ├── migrations/               # Schema upgrades for older Nacos / XXL-JOB versions
│   ├── redis/                    # redis.conf, ACL template users.acl and start.sh
│   └── rocketmq/
│       ├── init.sh               # Creates topics and consumer groups automatically
│       ├── create-topic.sh / create-group.sh   # Manual creation (optional)
│       └── data/                 # broker.conf, message store, Dashboard data
└── app/
    ├── docker-compose-1.0.yml    # App container, joined to the local middleware network
    └── start.sh / stop.sh        # Start and stop the app container
```

---

## Part 1: Local environment

### 1. Prerequisites

- Docker Desktop (or Docker Engine) with Docker Compose v2, i.e. the `docker compose` command.
- Give Docker at least 6 GB of memory. The services' memory limits add up to about 5 GB; at idle they use about 3 GB.

### 2. First start

Run all of the following from `docs/dev-ops/environment`.

```shell
java InitEnv.java             # Creates .env with a separate random password per account
docker compose up -d --wait   # Returns once every health check passes; about 1–2 minutes the first time
```

`InitEnv.java` never overwrites an existing `.env`. Add any new variables from `.env.example` yourself, or Compose will report them as missing.

On the first start, these happen automatically:

1. MySQL imports the database scripts in `sql/`, and `zz_users.sh` creates separate accounts for the app, Nacos and XXL-JOB.
2. `rocketmq-init` waits for the broker to register, then creates the topic `test-mq` and the consumer group `test-group`.

To include the admin UIs, add the `tools` profile:

```shell
docker compose --profile tools up -d --wait
```

Or set `COMPOSE_PROFILES=tools` in `.env`, and every command will include the admin UIs.

### 3. Services

Every port is bound to `127.0.0.1`, so other machines on your network can't reach them.

| Service | Image version | Local address | Login | Notes |
|---|---|---|---|---|
| MySQL | 8.4.13 | `127.0.0.1:13306` | root / app account in `.env` | Data lives in the named volume `mysql-data` |
| Redis | 7.4.12 | `127.0.0.1:6379` | `app` with `REDIS_PASSWORD` | ACL enabled, default user off. Not persisted; data is lost when the container is recreated |
| Nacos | 3.1.1 | Console http://localhost:8082 , clients `8848`, `9848` | nacos / nacos | Standalone mode, data stored in MySQL |
| XXL-JOB Admin | 3.5.0 | http://localhost:9090/xxl-job-admin | admin / 123456 | Job scheduler |
| RocketMQ NameServer | 5.3.1 | `127.0.0.1:9876` | — | |
| RocketMQ Broker | 5.3.1 | `127.0.0.1:10911` and others | — | Advertises `127.0.0.1`; app containers connect through `rocketmq-forward`, see the [FAQ](#7-faq) |
| phpMyAdmin *(tools)* | 5.2.3 | http://localhost:8899 | A MySQL account | |
| Redis Commander *(tools)* | 0.9.1 | http://localhost:8081 | See `.env` | |
| RocketMQ Dashboard *(tools)* | 2.1.0 | http://localhost:8080 | admin / admin | Accounts in `rocketmq/data/console/store/users.properties` |

### 4. Common commands

| Task | Command |
|---|---|
| Start | `docker compose up -d --wait` |
| Start with admin UIs | `docker compose --profile tools up -d --wait` |
| Show status | `docker compose ps -a` |
| Follow logs | `docker compose logs -f nacos` |
| Stop and remove containers (keep data) | `docker compose --profile tools down` |
| Stop and delete all data | `docker compose --profile tools down -v` |
| Open a MySQL shell | `docker compose exec mysql mysql -uroot -p` |
| Create a topic manually | `sh rocketmq/create-topic.sh` (edit the name in the script first) |

Include `--profile tools` when stopping. Without it, `docker compose down` leaves the three admin UI containers behind.

### 5. Configuration (.env)

| Variable | Purpose |
|---|---|
| `COMPOSE_PROJECT_NAME` | Project name, used as the prefix for container and volume names (e.g. `<project>-mysql-1`). Make it unique per project so several projects' environments can coexist |
| `COMPOSE_PROFILES` | Set to `tools` to start the admin UIs by default |
| `MYSQL_ROOT_PASSWORD` | MySQL root password, used only for admin work, migrations and phpMyAdmin |
| `APP_DB_USER` / `APP_DB_PASSWORD` | App account, limited to `aiox_ddd_archetype_std_00` and `aiox_ddd_archetype_std_01`. The app reads it directly in `dev` and `test` |
| `NACOS_DB_USER` / `NACOS_DB_PASSWORD` | Nacos account, limited to `nacos_config` |
| `XXL_JOB_DB_USER` / `XXL_JOB_DB_PASSWORD` | XXL-JOB account, limited to `xxl_job` |
| `NACOS_AUTH_*` | Nacos server identity and JWT signing key |
| `REDIS_PASSWORD` | Password of the Redis `app` user, used by the application and the health check |
| `REDIS_ADMIN_PASSWORD` | Password of the Redis `commander` user, used by the admin UI to reach Redis |
| `REDIS_COMMANDER_USER` / `REDIS_COMMANDER_PASSWORD` | Redis Commander web login |
| `APP_DB_PORT` / `REDIS_PORT` | Host ports for MySQL and Redis, default 13306 and 6379 |
| `APP_PORT` | Host port of the app container, default 8091 |
| `ENV_NETWORK` | Network the app container joins. Set it to `<project>_my-network` if you override the environment's project name |

If `.env` is missing or a password in it is empty, Compose stops with an error instead of starting with blank passwords.

**After changing a MySQL password:**

- New data volume: the change takes effect on its own.
- Existing data volume: run the command below to sync the accounts and passwords. The root password only applies at first initialisation; after that, change it inside MySQL yourself.

  ```shell
  docker compose exec mysql sh -c 'sh /docker-entrypoint-initdb.d/zz_users.sh'
  ```

  The `sh -c '…'` wrapper stops Git Bash on Windows from rewriting `/docker-entrypoint-…` into a Windows path.

**Changing RocketMQ topics or consumer groups:** edit `ROCKETMQ_TOPICS` and `ROCKETMQ_GROUPS` on the `rocketmq-init` service in `docker-compose.yml` (separate names with spaces), then run `docker compose up -d`.

### 6. How the stack runs

- **Health checks and startup order**: Nacos and XXL-JOB start only after MySQL is healthy, and the broker only after the NameServer is healthy. `up --wait` returns once every service is healthy.
- **Restart policy**: long-running services use `unless-stopped`, so a service you stopped by hand stays stopped when Docker restarts. The one-off `*-init` services never restart.
- **Logs**: every container's logs rotate at 10 MB × 3 files.
- **Memory**: each Java service has a fixed heap size and a container memory limit, so none can take over the host's memory.

  | Service | JVM heap | Container limit |
  |---|---|---|
  | Nacos | 256m–512m | 1G |
  | XXL-JOB | 128m–256m | 512M |
  | RocketMQ NameServer | 256m | 512M |
  | RocketMQ Broker | 512m + 256m direct memory | 1536M |
  | RocketMQ Dashboard | 128m–256m | 512M |
  | MySQL | — | 512M |
  | Redis | `maxmemory` 192m | 256M |

- **Where data lives**: MySQL data is in the named volume `<project>_mysql-data`. RocketMQ messages are in `rocketmq/data/rocketmq/store` and XXL-JOB logs in `data/`; git ignores both.

### 7. FAQ

**`up --wait` succeeded, but the topic wasn't created?**
`up --wait` doesn't report failures of one-off services. Run `docker compose logs rocketmq-init` to see the result; on success it prints two `... success.` lines.

**An app running in a container can't connect to RocketMQ?**
The broker tells clients to connect to `127.0.0.1` (`brokerIP1` in `rocketmq/data/rocketmq/conf/broker.conf`). The Compose file in `docs/dev-ops/app` handles this with `rocketmq-forward`. If you run the app container another way, it needs the same port forwarding.

**A port is already in use?**
When several projects' environments run at once, container and volume names are kept apart by the project name, but host ports still clash. Stop the other environment, or change the port mappings in `docker-compose.yml`.

**A `.sh` script fails in the container with an error mentioning `\r`?**
Scripts must use LF line endings. The repository's `.gitattributes` forces LF for `*.sh`; if your files were checked out before that, check them out again.

### 8. Upgrading from the old layout

The old environment used fixed container names, the anonymous volume of `mysql-job-dbdata`, Nacos 2.2.3 and XXL-JOB 2.4.0. Run these steps once, **after backing up your data**. The old project name defaults to the directory name, `environment`.

```shell
java InitEnv.java
# Set MYSQL_ROOT_PASSWORD in .env to the old root password; the copied data keeps it
OLD=$(docker inspect -f '{{range .Mounts}}{{.Name}}{{end}}' mysql-job-dbdata)
docker compose -p environment --profile tools down --remove-orphans
docker compose run --rm --no-deps --entrypoint sh -v "$OLD":/from mysql -c 'cp -a /from/. /var/lib/mysql/'
docker compose up -d --wait mysql
docker compose exec mysql mysql -uroot -p -e "source /migrations/nacos-2.2.3-to-3.1.1.sql"
docker compose exec mysql mysql -uroot -p -e "source /migrations/xxl-job-2.4.0-to-3.5.0.sql"
docker compose exec mysql sh -c 'sh /docker-entrypoint-initdb.d/zz_users.sh'
docker compose up -d --wait
# Once you've confirmed the data is intact, remove the old volume
docker volume rm "$OLD"
```

If the Nacos and XXL-JOB tables in your old data already use the new schemas, skip the two `source /migrations/...` commands.

---

## Part 2: Application

### 1. Profiles and configuration

`dev` and `test` read `docs/dev-ops/environment/.env` when started from the project root or the app module directory; system environment variables take precedence. `prod` does not read local files.

The Spring configuration is in `<artifactId>-app/src/main/resources/`. The Maven profile chosen **at build time** decides which configuration is used:

| Maven profile | Spring config | Purpose | Middleware addresses |
|---|---|---|---|
| `dev` (default) | `application-dev.yml` | Local development against the environment above | `127.0.0.1` by default; accounts and passwords come from `.env` |
| `test` | `application-test.yml` | Test environment | Read from environment variables, falling back to local defaults |
| `prod` | `application-prod.yml` | Production | Read from environment variables; the database host, user and password are required |

Variables read by the application (`dev` uses the MySQL and Redis ones):

| Variable | Default | Purpose |
|---|---|---|
| `APP_DB_HOST` / `APP_DB_PORT` | `127.0.0.1` / `13306` (`prod`: host required, port `3306`) | Sharded data source address |
| `APP_DB_USER` / `APP_DB_PASSWORD` | `aiox_ddd` / empty (both required in `prod`) | Database account. In `prod`, a missing host, user or password stops startup with an error |
| `REDIS_HOST` / `REDIS_PORT` | `127.0.0.1` / `6379` | Redis address |
| `REDIS_USERNAME` / `REDIS_PASSWORD` | `app` / empty | No authentication is sent when the password is empty |
| `NACOS_ADDR` | `127.0.0.1:8848` | Dubbo registry |
| `ROCKETMQ_NAME_SERVER` | `127.0.0.1:9876` | RocketMQ NameServer |
| `XXL_JOB_ADMIN_ADDRESSES` | `http://localhost:9090/xxl-job-admin` | Job scheduler address |
| `XXL_JOB_ACCESS_TOKEN` | `default_token` | Scheduler access token; must match the scheduler |

Ports used by the app: HTTP `8091`, XXL-JOB executor `9999`, and a Dubbo port assigned automatically.

### 2. Running locally

1. Start the local environment as described in [Part 1](#part-1-local-environment).
2. Run the app's `Application` class from your IDE, or build and run the JAR from the project root:

   ```shell
   mvn clean package -DskipTests
   java -jar <artifactId>-app/target/<artifactId>-app.jar
   ```

The default `dev` profile already points at the local environment and reads the passwords from `.env`.

Unit tests need the middleware running. They are skipped by default; set surefire's `skipTests` to `false` in the app module's `pom.xml` to run them.

### 3. Building the image

From the `<artifactId>-app` directory:

```shell
mvn -f ../pom.xml clean package -DskipTests
sh build.sh          # Builds the image aiox/<artifactId>-app:<version>
```

- The `Dockerfile` is based on `eclipse-temurin:25-jre`, sets the time zone to PRC, and copies `target/*-app.jar` to `/app.jar`.
- At run time, pass JVM options in `JAVA_OPTS` (e.g. `-Xms256m -Xmx512m`) and application arguments in `PARAMS`.
- To push to your own registry, change the `aiox` prefix in `build.sh` and `docker-compose-1.0.yml`. To build amd64 and arm64 images together, use the commented-out `docker buildx` command in the script.

### 4. Running as a container

Start the middleware as described in [Part 1](#part-1-local-environment), then run from `docs/dev-ops/app`:

```shell
sh start.sh          # Starts the app and waits for its health check
sh stop.sh           # Stops the app
```

Both scripts use `docker-compose-1.0.yml`:

- The app runs with the `prod` profile and takes the database and Redis passwords from `../environment/.env`.
- It joins the middleware network and reaches MySQL, Redis, Nacos, XXL-JOB and the RocketMQ NameServer by service name.
- `rocketmq-forward` forwards `127.0.0.1:10911` inside the container to the broker, so apps on the host and in containers can both use RocketMQ.
- The HTTP port is bound to `127.0.0.1` only, and logs go to `docs/dev-ops/app/log/`.

On Windows, run the scripts in Git Bash, or run:

```shell
docker compose -p <artifactId>-app --env-file ../environment/.env -f docker-compose-1.0.yml up -d --wait
```

This setup is for checking the image on your machine. On a server, point the environment variables at that server's middleware.
