---
title: 监控与可观测性 Monitoring
description: 记录指标采集、时序数据、Dashboard、告警和监控组件自身运维。
navigation:
  group: 运维手册
  key: monitoring
  label: 监控与可观测性
  subtitle: Monitoring
  icon: "04"
  order: 4
  overviewLabel: 监控主题概览
homeCard:
  subtitle: Monitoring
  summary: 指标采集、Dashboard、告警和监控组件运维。
  tags: [Prometheus, Grafana, 告警]
---

# 监控与可观测性 Monitoring

记录指标采集、时序数据、Dashboard、告警和监控组件自身运维。监控帮助 Infra、Persistence、Cache 等领域验证服务状态。

## 主题

- Prometheus 抓取、查询、保留周期和配置
- Exporter 的部署、权限和目标健康
- Grafana 数据源、Dashboard、告警和持久化
- 指标命名、告警信号、容量与故障排查

## 当前手册与样例

- [单机 Docker 平台集成 MOP](/runbook/platform/)
- [Prometheus、Node Exporter 和 PostgreSQL Exporter Compose](/runbook/examples/monitoring/compose.yaml)
- [Grafana Compose](/runbook/examples/monitoring/grafana/compose.yaml)
- [Prometheus 抓取配置](/runbook/examples/monitoring/prometheus/prometheus.yml)

优先记录采集链路、所需权限和验收查询；Dashboard 应链接到对应服务手册，避免成为脱离运行流程的孤立配置。
