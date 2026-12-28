---
maintenance: living
status: open
---

# Legacy Archive Rules

用途：规划未来顶层 `legacy/` 目录的边界，收纳已退出正式产品线、但仍保留作对照或历史的代码、资源与工具。`docs/archive/` 继续收纳文档历史，两者不混。

顶层 `legacy/` 目录待工程 Step 3 获确认并实际迁入 `client/` 时再创建。

## 规则

- `game/` 运行时禁止 import `legacy/`。
- 归档不是删除：先移动、再更新引用，保留可回查路径。
- 旧 Demo 保留在 `client/` 供对照。[Step 2 评审](current.md#第一里程碑)通过且确认迁移后，才在 Step 3 整体迁入 `legacy/client-demo/`。
- 旧 2D 资产、2D 检查、旧 ARPG 代码按批次迁入 `legacy/assets-2d/`、`legacy/checks-2d/`、`legacy/client-demo/`。
- 归档目录不参与正式客户端导出、正式检查或发布打包。

## 计划中的子目录

- `client-demo/`：旧 Godot Demo（未来从 `client/` 迁入）。
- `checks-2d/`：旧 2D / ARPG 检查脚本。
- `assets-2d/`：旧 sprites / tiles / portraits / themes。
- `tools-2d/`：旧 2D 样板与归一工具。

## 当前状态

`client/` 仍在原位，作为内核提取对照；Step 3 前不要移动。正式项目重置见 [Formal Project Reset V1](formal-project-reset-v1.md)。
