---
title: 基础设施 Infra
description: 记录主机、Linux、Docker、网络入口和基础服务运行所需的运维知识。
navigation:
  group: 运维手册
  key: infra
  label: 基础设施
  subtitle: Infra
  icon: "01"
  order: 1
  overviewLabel: 基础设施概览
homeCard:
  subtitle: Infrastructure
  summary: 主机、Linux、Docker、网络入口与基础服务运行手册。
  tags: [Linux, Docker, 网络]
---

# 基础设施 Infra

记录主机、Linux、Docker、网络入口和基础服务运行所需的运维知识。跨多个领域的完整部署流程放在[平台集成手册](/runbook/platform/)。

## 主题

- Linux 主机初始化、系统服务、磁盘与权限
- Docker Engine、Compose、镜像和网络
- DNS、Nginx、TLS 证书和外部访问
- 主机安全、升级、备份和恢复

## 当前手册与样例

- [单机 Docker 平台集成 MOP](/runbook/platform/)
- [Nginx Compose](/runbook/examples/infra/nginx/compose.yaml)
- [DNS 审核期间 HTTP 路由](/runbook/examples/infra/nginx/conf.d/default.conf)
- [DNS ready HTTPS 路由](/runbook/examples/infra/nginx/dns-ready/default.conf)

建议每篇操作手册包含适用范围、前置条件、实施步骤、验证方式、回退步骤和故障排查。
