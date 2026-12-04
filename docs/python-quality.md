# Python 质量规范

本项目使用 Ruff 检查和格式化 Python 文件。Ruff 不负责 Astro、JavaScript、TypeScript、YAML 或 Markdown。

## 安装

    python -m venv .venv
    . .venv/bin/activate
    python -m pip install -r requirements-dev.txt

Windows PowerShell 可用 .venv\Scripts\Activate.ps1 激活虚拟环境。

## 命令

    ruff check .
    ruff check . --fix
    ruff format --check .
    ruff format .

提交 Python 代码前运行 lint 和 format check。检查自动修复的 diff 后再暂存。

## 规则组

- E4、E7、E9：pycodestyle 正确性和语法问题。
- F：未定义名称、未使用导入等 Pyflakes 问题。
- I：导入排序。
- UP：面向目标 Python 版本的安全现代化。
- B：常见 bug 模式。
- SIM：语义不变的简化。

规则例外保持局部并说明原因。不要为了单个 lint 告警关闭全局规则。公共模块接口优先提供类型提示；函数保持单一职责；资源使用 context manager；行为变化应配套测试；不要提交凭据。

规则位于根 pyproject.toml；Ruff 官方配置参考：https://docs.astral.sh/ruff/configuration/
