# 部署配置样例

样例源码位于 `content/examples/`，站点会用公共布局、代码块和复制/下载按钮展示。样例用于审阅和调整，不会自动部署；替换占位符并核对权限、网络、路径和版本后再使用。不要在此保存 secret 内容。

- `infra/nginx/`：Nginx 网关、DNS 审核期间和 DNS ready 路由
- PostgreSQL 样例位于 persistence/postgres/，包含 Compose、conf 配置目录与可重复运行的初始化任务；站点中的 PostgreSQL Compose 部署说明介绍操作步骤。
- `monitoring/`：Prometheus、Grafana、Node Exporter 和 PostgreSQL Exporter

跨领域部署顺序、网络拓扑和 DNS 切换步骤见站点的 `/platform/` 页面。应用服务的 Compose 尚未提供，需根据实际应用补齐。
