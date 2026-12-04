---
title: Python 质量规范
description: 本知识库项目的 Ruff 检查与格式规则。
navigation:
  group: 工程规范
  parent: standards
  label: Python 质量规范
  order: 1
---

# Python 质量规范

本项目使用 Ruff 检查和格式化 Python 文件。Ruff 不处理 Astro、JavaScript、TypeScript、YAML 或 Markdown。

## 安装

    python -m venv .venv
    . .venv/bin/activate
    python -m pip install -r requirements-dev.txt

Windows PowerShell 激活命令为 .venv\Scripts\Activate.ps1。

## 常用命令

    pnpm python:lint
    pnpm python:lint:fix
    pnpm python:format
    pnpm python:format:check

自动修复后检查 diff，再提交。规则例外应尽量限定在单个文件，并说明原因；不要为了一个问题关闭全局规则。公共接口优先写清类型，函数保持单一职责，资源使用 context manager，行为变更配套测试；不要把凭据放入源代码。

## 启用规则

- E4、E7、E9：语法与 pycodestyle 正确性检查。
- F：未定义名称、未使用导入等 Pyflakes 检查。
- I：导入排序。
- UP：按目标 Python 版本进行安全现代化。
- B：常见错误模式。
- SIM：保持语义前提下简化代码。

格式约定为 88 字符行宽、四空格缩进、双引号。配置见根目录 pyproject.toml，官方参考：[Ruff 配置](https://docs.astral.sh/ruff/configuration/)。
