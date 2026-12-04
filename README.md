# Astro Notes Framework

可复用的 Astro 笔记站框架。主题布局在 `packages/astro-notes-theme`；笔记、首页文案和源码样例在独立的 `content/` 目录。首页卡片、分类导航和文章路由都根据内容目录生成。

## 内容结构

~~~text
content/
├── site/
│   └── home.md                 # 可选：首页文案；缺省时根据分类生成
├── notes/
│   ├── infra/
│   │   ├── index.md            # 分类首页与首页卡片
│   │   └── nginx.md            # 下级笔记，自动进入导航
│   ├── persistence/
│   │   ├── index.md
│   │   └── postgres-compose.md
│   └── standards/
│       ├── index.md
│       └── python-quality.md
└── examples/
    ├── infra/
    ├── persistence/
    └── monitoring/
~~~

在已有分类目录中添加 Markdown 文件，写上标题和说明即可；它会自动成为下级导航页面。新增分类时，新增一个 `<分类>/index.md`，首页卡片和左侧分类也会自动生成。分类顺序、名称、图标和首页标签可通过 frontmatter 的可选字段调整。首页自定义文案放在 `content/site/home.md`。

源码样例放在 `content/examples/`。原有 `/examples/<路径>` 地址会显示统一布局和代码块，并带有复制、下载按钮。

## 本地开发

需要 Node.js 22 和 pnpm：

~~~sh
pnpm install --frozen-lockfile
pnpm dev
~~~

本地构建：

~~~sh
pnpm build
pnpm preview
~~~

## Docker 镜像与内容 volume

镜像只包含 Astro 框架、公共主题和站点运行代码；`.dockerignore` 会排除 `content/`。容器启动时把只读挂载的笔记复制到临时工作目录，生成静态站点并启动内置静态服务器。

~~~sh
docker compose build
docker compose up -d
docker compose logs -f astro-notes
~~~

Compose 将 Astro 容器加入已存在的 Docker `proxy` 网络，供同网络中的 Nginx 以 `astro-notes:4321` 访问；应用端口不直接映射到宿主机。运行前先创建 `proxy` 网络，并设置 `ASTRO_NOTES_CONTENT_PATH` 指向服务器上的笔记目录。完整服务器部署步骤见 `docs/deploy-proxy-network.md`。内容更新后重启容器以重新生成站点：

~~~sh
docker compose restart astro-notes
~~~

可独立构建和标记框架镜像：

~~~sh
docker build -t astro-notes-framework:latest .
~~~

## 在其他 Astro 项目复用主题

主题包暴露共享布局、首页组件和样式：

- `@ops-runbook/astro-notes-theme/layout`
- `@ops-runbook/astro-notes-theme/home`
- `@ops-runbook/astro-notes-theme/theme.css`

同一 pnpm workspace 中，把 `packages/astro-notes-theme` 加入新项目的 workspace 并添加 `workspace:*` 依赖。独立仓库可以复制该 package，或发布到 npm 兼容的私有/公共 registry 后安装。

## 笔记 frontmatter

普通下级笔记只需：

~~~yaml
---
title: 笔记标题
description: 一句话说明内容
tags: []
---
~~~

分类首页可选填导航和首页卡片元数据：

~~~yaml
navigation:
  group: 运维手册
  label: 基础设施
  subtitle: Infra
  icon: "01"
  order: 1
homeCard:
  summary: 主机、Linux 和基础设施运行手册。
  tags: [Linux, Docker]
~~~

更多运维手册章节见 `docs/templates/runbook-template.md`。
