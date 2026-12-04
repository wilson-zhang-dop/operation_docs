---
title: 持久化 Persistence
description: 记录数据库、持久化存储、备份恢复和数据生命周期管理。
navigation:
  group: 运维手册
  key: persistence
  label: 持久化
  subtitle: Persistence
  icon: "02"
  order: 2
  overviewLabel: 持久化概览
homeCard:
  subtitle: Persistence
  summary: 数据库、存储、备份恢复与数据生命周期管理。
  tags: [PostgreSQL, 备份, 恢复]
---

# 持久化 Persistence

记录数据库、持久化存储、备份恢复和数据生命周期管理。当前可用示例以 PostgreSQL 18 为主。

## 主题

- PostgreSQL 部署、配置、角色与数据库维护
- WAL、归档、备份、恢复和迁移
- 数据目录、权限、容量与性能
- 持久化组件的可用性和灾难恢复

## 当前手册与样例

- [单机 Docker 平台集成 MOP](/runbook/platform/)
- [PostgreSQL Compose 部署说明](/runbook/persistence/postgres-compose/)
- [Compose YAML 原文件](/runbook/examples/persistence/postgres/pg18_compose.yaml)
- [PostgreSQL 配置](/runbook/examples/persistence/postgres/conf/config.ini)
- [pg_hba.conf](/runbook/examples/persistence/postgres/conf/pg_hba.conf)
- [模块化初始化脚本](/runbook/examples/persistence/postgres/init/10-create-roles.sh)

数据库专项手册应明确版本、数据目录、备份恢复验证和回退路径；部署示例中的凭据仅通过 secret 文件提供。
