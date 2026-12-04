---
title: PostgreSQL 18 Compose 部署说明
description: PostgreSQL 18 Compose 样例的目录结构、配置说明、启动步骤、维护任务与验证方法。
navigation:
  group: 运维手册
  parent: persistence
  label: PostgreSQL Compose 手册
  order: 1
---

# PostgreSQL 18 Compose 部署说明

本文解释 PostgreSQL 18 单机 Docker Compose 样例的组成、运行方式和维护入口。配置代码使用 YAML 代码块展示；原始文件和配套文件列在文末。

> 这是一份部署样例。使用前需准备 secret、宿主机数据目录、外部 Docker 网络，并按现场网段修改 pg_hba.conf。不要把示例直接当作已完成生产验收的配置。

## 这个 Compose 做什么

- 启动 PostgreSQL 18，并将数据、WAL 和归档分别保存到宿主机目录。
- 数据库端口只绑定到宿主机的 127.0.0.1，供本机程序或 SSH 隧道访问。
- 将数据库接入预先创建的 pg_backend 网络，供同一网络中的应用、Grafana 和 Exporter 使用。
- 提供一个默认不启动的维护任务，用于初始化或更新数据库角色及相关数据库对象。

## 目录结构与路径约定

所有相对路径都以 Compose 文件所在目录为基准。请将样例目录整体复制到服务器，并保持下面的文件关系：

~~~text
postgres/
├── pg18_compose.yaml
├── conf/
│   ├── config.ini
│   └── pg_hba.conf
├── init/
│   ├── bash_common.sh
│   ├── 10-create-roles.sh
│   ├── roles/
│   └── tasks/
└── secrets/                 # 在服务器上创建，不提交到仓库
    ├── postgres_password
    ├── dba_password
    └── grafana_app_password

../../monitoring/secrets/
└── postgres_exporter_password
~~~

数据库数据不放在样例目录中，而是分别挂载到服务器的 /srv/postgres/data、/srv/postgres/wal 和 /srv/postgres/archive。部署前创建这些目录，并按实际镜像中 postgres 用户的 UID/GID 设置属主和权限。

## 完整 Compose 配置

~~~yaml
services:
  postgres:
    image: postgres:18
    container_name: postgres_18
    restart: unless-stopped
    environment:
      POSTGRES_DB: postgres
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD_FILE: /run/secrets/postgres_password
      PGDATA: /var/lib/postgresql/data
      POSTGRES_INITDB_WALDIR: /var/lib/postgresql/wal
      PGPORT: "5432"
    secrets:
      - postgres_password
    ports:
      - "127.0.0.1:5432:5432"
    networks:
      - pg_backend
    volumes:
      - /srv/postgres/data:/var/lib/postgresql/data
      - /srv/postgres/wal:/var/lib/postgresql/wal
      - /srv/postgres/archive:/var/lib/postgresql/archive
      - ./conf/pg_hba.conf:/etc/postgresql/pg_hba.conf:ro
      - ./conf/config.ini:/etc/postgresql/config.ini:ro
    command:
      - postgres
      - -c
      - port=5432
      - -c
      - hba_file=/etc/postgresql/pg_hba.conf
      - -c
      - wal_level=replica
      - -c
      - archive_mode=on
      - -c
      - "archive_command=test -f /var/lib/postgresql/archive/wal/%f || cp %p /var/lib/postgresql/archive/wal/%f"
      - -c
      - logging_collector=on
      - -c
      - log_directory=/var/lib/postgresql/archive/pglog
      - -c
      - log_filename=postgresql-%Y-%m-%d.log
      - -c
      - log_rotation_age=1d
      - -c
      - log_rotation_size=0
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d postgres"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s

  postgres-setup:
    image: postgres:18
    container_name: postgres_setup
    profiles:
      - db-maintenance
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      PGHOST: postgres
      PGPORT: "5432"
      PG_CONFIG_FILE: /etc/postgresql/config.ini
      POSTGRES_DB: postgres
    secrets:
      - postgres_password
      - dba_password
      - grafana_app_password
      - prometheus_exporter_password
    volumes:
      - ./conf/config.ini:/etc/postgresql/config.ini:ro
      - ./init/bash_common.sh:/opt/pg/bash_common.sh:ro
      - ./init/10-create-roles.sh:/opt/pg/init/10-create-roles.sh:ro
      - ./init/roles:/opt/pg/init/roles:ro
      - ./init/tasks:/opt/pg/init/tasks:ro
    command:
      - /bin/bash
      - /opt/pg/init/10-create-roles.sh
    restart: "no"
    networks:
      - pg_backend

secrets:
  postgres_password:
    file: ./secrets/postgres_password
  dba_password:
    file: ./secrets/dba_password
  grafana_app_password:
    file: ./secrets/grafana_app_password
  prometheus_exporter_password:
    file: ../../monitoring/secrets/postgres_exporter_password

networks:
  pg_backend:
    external: true
    name: pg_backend
~~~

## 按配置区块理解服务

### postgres：数据库主服务

- image 使用 PostgreSQL 18 主版本；升级镜像前应确认升级路径并备份数据。
- POSTGRES_DB 和 POSTGRES_USER 只在空数据目录首次初始化时用于建库和创建初始用户。已有数据目录不会因修改它们而自动更新数据库。
- POSTGRES_PASSWORD_FILE 从 Docker secret 读取初始超级用户密码。轮换已有数据库密码仍需在数据库中执行 ALTER ROLE。
- PGDATA 指向数据目录；POSTGRES_INITDB_WALDIR 将新集群的 WAL 放到独立挂载目录。改动时要考虑现有数据目录的布局。
- restart: unless-stopped 让容器异常退出后自动重启；手动停止后不会自行拉起。

### 端口、网络与访问范围

端口映射使用 127.0.0.1:5432:5432，因此宿主机之外不能直接通过服务器公网地址访问数据库。同机客户端连接 localhost:5432；其他容器通过 postgres:5432 连接，并加入 pg_backend 网络。

pg_backend 声明为 external: true，Compose 不会替你创建它。部署前检查或创建：

~~~bash
docker network inspect pg_backend >/dev/null 2>&1 || docker network create pg_backend
~~~

postgres-setup 也加入 pg_backend，否则它无法通过服务名 postgres 连接数据库。

### volumes：持久化和配置挂载

| 宿主机路径 | 容器路径 | 用途 |
| --- | --- | --- |
| /srv/postgres/data | /var/lib/postgresql/data | 数据库数据文件 |
| /srv/postgres/wal | /var/lib/postgresql/wal | 独立 WAL 目录 |
| /srv/postgres/archive | /var/lib/postgresql/archive | WAL 归档与 PostgreSQL 日志 |
| ./conf/pg_hba.conf | /etc/postgresql/pg_hba.conf | 客户端认证规则，只读挂载 |
| ./conf/config.ini | /etc/postgresql/config.ini | 初始化和维护脚本读取的设置，只读挂载 |

宿主机目录必须预先创建并检查属主、权限和磁盘空间。不要把已有数据库目录改挂到新建的空目录，否则容器会看到一个新的空集群。

### WAL 归档和日志

wal_level=replica 与 archive_mode=on 打开 WAL 归档能力。archive_command 将 WAL 文件复制到 /var/lib/postgresql/archive/wal；日志写入同一宿主机归档卷下的 pglog 目录。

WAL 归档不是完整备份。可恢复方案还需要基线备份、归档保留策略、异机副本和定期恢复演练。样例没有自动清理归档文件，需监控 /srv/postgres/archive 容量并制定保留策略。

### healthcheck：判断服务是否就绪

pg_isready 检查 postgres 用户能否连接 postgres 数据库。Compose 每 10 秒检查一次，单次超时 5 秒，连续失败 5 次判定不健康，并为初始化预留 30 秒。postgres-setup 的 depends_on 会等待此检查通过。

## postgres-setup：按需运行的维护任务

该服务设置了 db-maintenance profile，因此普通 docker compose up -d 不会启动它。它读取四个 secret，检查 postgres 或 dbadmin 超级用户凭据，然后执行角色 SQL 和数据库任务：

| 脚本 | 用途 |
| --- | --- |
| roles/10-postgres.sql | 创建或更新 postgres 超级用户密码 |
| roles/20-dbadmin.sql | 建立受限的日常管理账号 |
| roles/30-grafana-app.sql | 建立 Grafana 应用账号 |
| roles/40-metrics-reader.sql | 建立指标只读账号并授予 pg_monitor |
| tasks/20-create-databases.sql | 创建所需数据库 |
| tasks/30-grafana-schema.sql | 初始化 Grafana 数据库对象 |

维护任务可重复运行，不等同于 PostgreSQL 首次初始化。官方镜像的首次初始化只在空数据目录上运行。执行维护任务：

~~~bash
docker compose -f pg18_compose.yaml --profile db-maintenance run --rm postgres-setup
~~~

## 部署步骤

### 1. 准备网络、目录和配置

在 PostgreSQL 样例目录中执行：

~~~bash
docker network inspect pg_backend >/dev/null 2>&1 || docker network create pg_backend
sudo install -d -m 0750 /srv/postgres/data /srv/postgres/wal /srv/postgres/archive/wal /srv/postgres/archive/pglog
~~~

将宿主机数据目录属主设为镜像中 postgres 用户对应的 UID/GID。先从实际镜像查询 UID/GID，不要假定所有镜像变体的用户 ID 相同。

打开 conf/pg_hba.conf，将 <PG_BACKEND_CIDR> 替换成 pg_backend 的实际子网。查询子网：

~~~bash
docker network inspect pg_backend --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'
~~~

pg_hba.conf 按顺序匹配规则。仅放行确有需要的数据库、用户和来源网段。

### 2. 创建 secret 文件

在服务器创建密码文件，不要将它们提交到仓库：

~~~bash
umask 077
mkdir -p secrets ../../monitoring/secrets
openssl rand -hex 32 > secrets/postgres_password
openssl rand -hex 32 > secrets/dba_password
openssl rand -hex 32 > secrets/grafana_app_password
openssl rand -hex 32 > ../../monitoring/secrets/postgres_exporter_password
chmod 600 secrets/* ../../monitoring/secrets/postgres_exporter_password
~~~

Compose 会将这些文件挂到容器内的 /run/secrets/。postgres_password 是初始超级用户密码；其他密码供维护任务创建管理、Grafana 和 Exporter 角色使用。连接密码也必须配置到对应应用服务的 secret，保证上下游使用一致。

### 3. 检查并启动数据库

~~~bash
docker compose -f pg18_compose.yaml config
docker compose -f pg18_compose.yaml up -d postgres
docker compose -f pg18_compose.yaml ps
docker compose -f pg18_compose.yaml logs --tail=100 postgres
~~~

首次初始化完成后，健康状态应显示 healthy。然后运行维护任务并确认退出码为 0：

~~~bash
docker compose -f pg18_compose.yaml --profile db-maintenance run --rm postgres-setup
~~~

### 4. 验证连接

~~~bash
docker exec postgres_18 pg_isready -U postgres -d postgres
docker exec postgres_18 psql -U postgres -d postgres -c 'SELECT version();'
~~~

宿主机本地连接使用 127.0.0.1:5432。远程访问优先使用 SSH 隧道或受控应用网络；不要为了方便把端口改为监听所有宿主机网卡。

## 常见故障

| 现象 | 优先检查 |
| --- | --- |
| 容器反复重启或 unhealthy | PostgreSQL 日志、数据目录权限、secret 文件和磁盘空间 |
| 第一次启动失败 | PGDATA 和 WAL 目录是否符合既有集群布局；初始化 secret 是否存在 |
| 维护任务找不到 postgres | 两个服务是否都加入 pg_backend，健康检查是否通过 |
| 连接被拒绝 | 端口映射、网络、pg_hba.conf 来源网段和数据库用户 |
| WAL 归档持续失败 | archive 目录权限、剩余容量和 archive_command 日志 |
| 修改密码后仍无法连接 | 各服务使用的 secret 是否一致；初始化密码不会自动更新已有角色 |

## 关联文件

- [Compose 原始 YAML](/runbook/examples/persistence/postgres/pg18_compose.yaml)
- [PostgreSQL 配置参数](/runbook/examples/persistence/postgres/conf/config.ini)
- [客户端访问规则 pg_hba.conf](/runbook/examples/persistence/postgres/conf/pg_hba.conf)
- [角色初始化主脚本](/runbook/examples/persistence/postgres/init/10-create-roles.sh)
- [平台集成部署顺序](/runbook/platform/)
