# Legacy Archive

本目录收纳已完成工程 Step 3 归档的旧 Demo 工程与旧二维检查脚本，供内核对照与历史回查；文档历史继续留在 [docs/archive/](../docs/archive/README.md)，两者不混。

## 目录结构

- [client-demo/](client-demo/README.md)：原根目录 `client/` 的旧 Godot Demo 工程（保留作只读对照）。
- `checks-2d/`：原根目录 `scripts/` 下的旧 `check-client*`、`check-godot-client.ps1` 与 `run-slice-save-review-worlds.*` 检查脚本。

## 规则与入口

- 正式工程 [game/](../game/README.md) 运行时严禁 import `legacy/`；由 `scripts/check-game.py` 机械检查。
- 归档目录不参与正式客户端导出或发布打包。
- 如需对旧 Demo 执行静态复查（显式禁用 Godot）：
  - macOS / Linux：`CHECK_CLIENT_WITH_GODOT=0 sh ./legacy/checks-2d/check-client.sh`
  - Windows：`pwsh ./legacy/checks-2d/check-client.ps1`（独立进程设置 `$env:CHECK_CLIENT_WITH_GODOT = "0"`）
- 归档背景与退出条件见 [Formal Project Reset V1](../docs/planning/formal-project-reset-v1.md#三步迁移) 与 [旧线归档规则](../docs/planning/legacy.md)。
