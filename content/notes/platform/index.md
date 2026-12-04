---
title: 单机应用与监控平台部署手册
description: 使用 Docker Compose 部署 PostgreSQL、Grafana、Prometheus、Exporter 与 Nginx。
navigation:
  group: 运维手册
  key: platform
  label: 单机平台集成
  subtitle: MOP
  icon: "05"
  order: 5
  overviewLabel: 单机平台部署手册
homeCard:
  subtitle: MOP
  summary: 将应用、数据库、监控与反向代理串成可执行部署流程。
  tags: [Docker Compose, 部署, 验证]
---

# 单机应用与监控平台部署手册

本文整理一台 Ubuntu Server 上的应用、PostgreSQL、Prometheus、Grafana 和 Nginx 部署方案。Nginx 是唯一浏览器入口；Prometheus、PostgreSQL 和 Exporter 只在 Docker 内部网络通信。应用服务的具体 Compose 未在需求材料中提供，需按实际应用补齐；若应用容器连接数据库，应加入 pg_backend 并使用 postgres:5432。

## 目标与组件

- 应用服务连接 PostgreSQL。
- Grafana 使用 PostgreSQL 保存自己的数据。
- Node Exporter 采集 Linux 主机指标。
- PostgreSQL Exporter 连接数据库并导出统计指标。
- Prometheus 主动抓取 Exporter。
- Grafana 查询 Prometheus 并展示指标。
- 一个域名通过 Nginx 发布 Grafana。
- DNS 审批期间用本机端口/SSH Tunnel 测试；审核通过后切换 HTTPS。

## Docker 网络

| 网络 | 服务 | 用途 |
|---|---|---|
| proxy | Nginx、Grafana | Nginx 代理 Grafana |
| pg_backend | PostgreSQL、Grafana、PostgreSQL Exporter | 私有数据库连接 |
| monitoring | Prometheus、Grafana、PostgreSQL Exporter | 指标抓取与 Grafana 查询 |

Node Exporter 使用 host 网络模式，Prometheus 访问 host.docker.internal:9100。不要将 9090、9100、9187、5432 暴露到公网；主机防火墙限制 9100 的来源。

创建网络（不存在时）：

    for net in proxy pg_backend monitoring; do docker network inspect $net >/dev/null 2>&1 || docker network create $net; done

检查 pg_backend 实际子网，并将该 CIDR 写入 pg_hba.conf 的监控访问规则：

    docker network inspect pg_backend --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'

规则将可连接来源限制为 pg_backend 子网并使用 scram-sha-256；可按实际数据库和角色再缩小 HBA 范围。

检查网络成员：

    docker network inspect proxy pg_backend monitoring

## 文件结构

将项目根目录替换为服务器部署根目录：

    <DEPLOY_ROOT>/
      postgres/
      grafana/
      monitoring/
      nginx/

源码样例按领域存放在 content/examples/：PostgreSQL 属于 persistence，Nginx 属于 infra，Grafana、Prometheus 和 Exporter 属于 monitoring；站点通过统一页面展示代码块并提供复制和下载。PostgreSQL 脚本按角色拆分；样例使用通用名称和路径，部署前映射到现场值。

- [PostgreSQL Compose 部署说明](/runbook/persistence/postgres-compose/)
- [Compose YAML 原文件](/runbook/examples/persistence/postgres/pg18_compose.yaml)
- [PostgreSQL 配置](/runbook/examples/persistence/postgres/conf/config.ini)
- [PostgreSQL HBA](/runbook/examples/persistence/postgres/conf/pg_hba.conf)
- [Grafana Compose](/runbook/examples/monitoring/grafana/compose.yaml)
- [Monitoring Compose](/runbook/examples/monitoring/compose.yaml)
- [Prometheus scrape 配置](/runbook/examples/monitoring/prometheus/prometheus.yml)
- [Nginx Compose](/runbook/examples/infra/nginx/compose.yaml)
- [DNS 审核期间 HTTP 路由](/runbook/examples/infra/nginx/conf.d/default.conf)
- [DNS ready HTTPS 路由](/runbook/examples/infra/nginx/dns-ready/default.conf)

## 部署顺序

1. 盘点 PostgreSQL 现有数据目录并备份；不要把既有数据改挂到空目录。
2. 准备数据库、WAL、归档、日志、Grafana 和 Prometheus 数据目录及正确属主。
3. 在服务器创建 secret 文件并限制权限，不把密码放在 Compose 或 Git 中：

       umask 077
       mkdir -p secrets
       openssl rand -hex 32 > secrets/postgres_password

   Exporter secret 挂载到 UID/GID 65534 的进程，可设置为 root:65534、0440；Grafana 官方容器使用 UID 472、GID 0，可设置 Grafana secret 为 root:0、0440。先确认现场镜像用户和文件权限；不要使用 chmod 777。
4. 启动 PostgreSQL，等待健康检查通过。
5. 运行可重复数据库维护任务：

       docker compose -f pg18_compose.yaml --profile db-maintenance run --rm postgres-setup

6. 启动 Grafana，确认 PostgreSQL 后端连接正常。
7. 启动 Prometheus、Node Exporter、PostgreSQL Exporter。
8. 在 Grafana 添加 Prometheus 数据源，URL 为 http://prometheus:9090。
9. 检查 targets 和指标。
10. 启动 Nginx，先按 DNS 审核期间方案验证。
11. DNS 通过后切换 HTTPS 正式入口。

PostgreSQL 官方镜像的首次初始化脚本只在空数据目录上运行。重复维护由 profile 任务完成；run --rm 删除一次性任务容器，不会删除 PostgreSQL 数据目录。主调度脚本 10-create-roles.sh 读取 secrets、探测已有超级用户，再按顺序调用独立角色 SQL 和数据库任务。监控账号单独授予 pg_monitor。

## DNS 审批期间

Nginx 先只绑定服务器 loopback：

    ports:
      - "127.0.0.1:8080:80"

服务器本机验证：

    curl -i -H 'Host: <DOMAIN>' http://127.0.0.1:8080/grafana/

客户端建立 SSH Tunnel：

    ssh -L 8080:127.0.0.1:8080 <SSH_USER>@<SERVER_PUBLIC_IP>

客户端 hosts 临时增加：

    127.0.0.1 <DOMAIN>

浏览器打开 http://<DOMAIN>:8080/grafana/，Grafana 的 root_url 必须与浏览器地址一致。Windows hosts 文件位于 C:/Windows/System32/drivers/etc/hosts，需要管理员权限；测试完成后移除临时记录。

如直接用公网 IP 临时测试，将 Nginx 映射设为 8080:80，并限制可信源 IP。HTTP 只用于短时验证，不传真实凭据。SSH Tunnel 和公网 IP 模式只改变客户端到 Nginx 的入口；Docker 内 Nginx 到 Grafana 仍使用 grafana:3000。

## DNS 审核通过后

1. 为域名设置 A 记录指向服务器公网 IPv4；服务器 IPv6 确实可用时再设置 AAAA。
2. 在云安全组和主机防火墙开放 TCP 80/443。
3. Nginx 端口改为 80:80、443:443，并将配置挂载从 ./conf.d 切换为 ./dns-ready。
4. 确保 HTTP 的 /.well-known/acme-challenge/ 指向 Certbot 共享 webroot。
5. 使用 Certbot webroot 签发证书：

       docker compose --profile tls run --rm certbot certonly --webroot --webroot-path=/var/www/certbot -d <DOMAIN> --email <EMAIL> --agree-tos --no-eff-email

6. Grafana root_url 改成 https://<DOMAIN>/grafana/，重建 Grafana。
7. 设置 Certbot renew 定时任务；续期后 reload Nginx。
8. 验证证书、HTTPS 跳转、Grafana 登录和 Dashboard。
9. 删除临时 hosts 与测试端口。

公网只开放 Nginx 的 80/443。Grafana、PostgreSQL、Prometheus 和 Exporter 不直接暴露公网。

当前路由会移除 /grafana/ 前缀再代理到 Grafana 根路径，所以 GF_SERVER_SERVE_FROM_SUB_PATH 应为 false。GF_SERVER_ROOT_URL、Nginx rewrite 和 Grafana 子路径设置必须一致。

## Prometheus 验证

等待一个 scrape interval 后，在 Grafana Explore 查询：

    up
    up{job="node"}
    up{job="postgres"}
    pg_up
    node_cpu_seconds_total

up 为 1 表示抓取成功；pg_up 为 1 表示 PostgreSQL Exporter 能连接数据库。

Exporter v0.21.1 使用 DATA_SOURCE_USER 设置 PostgreSQL 用户，使用 --datasource.pass-file 读取密码；不要设置无效的 --datasource.user 参数。Grafana 和 Prometheus 必须共享 monitoring 网络。Nginx 不参与 Grafana 到 Prometheus 的 API 请求。

## 故障排查记录

- Grafana 报 lookup prometheus：检查 Grafana 与 Prometheus 是否都加入 monitoring，并确认 Prometheus healthy。
- monitoring 网络只有 Grafana：Prometheus 没有加入该网络，修正 Compose 网络后重建容器。
- Prometheus 因 prometheus.yml permission denied 重启：检查 bind mount 文件的权限；样例用 0644，父目录也要可遍历。
- PostgreSQL Exporter 重启：查看日志、DATA_SOURCE_USER、密码 secret、数据库角色权限和 pg_backend。
- Nginx 502：检查 Grafana 健康状态、proxy 网络成员和 upstream DNS。
- 浏览器重定向循环：核对 root_url、serve_from_sub_path 和 Nginx 前缀处理。

本次排查中，Prometheus 配置权限修正后用户报告服务已启动；Exporter 参数改正后用户报告容器状态 Up。未执行生产负载测试或备份恢复演练。

## 质量规则

本项目使用 Ruff 管理 Python 文件的 lint 和格式。Ruff 不负责格式化 Astro、JavaScript、TypeScript、YAML 或 Markdown。配置在根 pyproject.toml，开发依赖在 requirements-dev.txt，详见 [Python 质量规范](/runbook/standards/python-quality/)。
