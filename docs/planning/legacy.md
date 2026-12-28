---
maintenance: living
status: done
---

# Legacy Archive Rules

用途：规划顶层 `legacy/` 目录的边界，收纳已退出正式产品线、但仍保留作对照或历史的代码、资源与工具。`docs/archive/` 继续收纳文档历史，两者不混。

工程 Step 3 已获确认并落地，顶层归档入口见 [legacy/README.md](../../legacy/README.md)。

## 规则

- `game/` 运行时禁止 import `legacy/`（由 `scripts/check-game.py` 机械检查）。
- 归档不是删除：先移动、再更新引用，保留可回查路径。
- 原根目录 `client/` 已整体迁入 `legacy/client-demo/`，旧二维检查脚本已迁入 `legacy/checks-2d/`。
- 归档目录不参与正式客户端导出或发布打包。

## 已落地与预留子目录

- `legacy/client-demo/`：旧 Godot Demo（已于 2026-12-28 Step 3 从 `client/` 迁入）。
- `legacy/checks-2d/`：旧 2D / ARPG 检查脚本（已从 `scripts/` 迁入）。
- `legacy/assets-2d/`、`legacy/tools-2d/`：后续如拆分旧二维资产与样板工具时按需启用。

## 当前状态

Step 3 已完成；正式项目重置见 [Formal Project Reset V1](formal-project-reset-v1.md)。
