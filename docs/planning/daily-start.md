# Daily Start

更新时间：2026-12-02

## 启动读取

先检查 `dev` 工作区并遵循 `AGENTS.md`，再读 [Current Plan](current.md)、[Formal Project Reset V1](formal-project-reset-v1.md)、[Game README](../../game/README.md) 和 [Legacy README](../../legacy/README.md)。旧 Demo 细节只在回查时展开 [W48 周志](../devlogs/2026-W48.md) 与[归档的 Demo 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)。

## 当前交接

Step 1 结构定稿已落地；Step 2 的内核与正式存档已通过：内核在 `game/scripts/core/`（13 个文件），schema v1 与 store 在 `game/scripts/save/`，存档探针 18 项断言 0 失败；旧 codec 只保留在 `game/tests/legacy_save/`。证据见 [W49 周志](../devlogs/2026-W49.md)。

下一步：接最小 3D 视图、HUD 与 5 步任务，形成 10–15 分钟切片。

## Step 2 顺序

1. 已通过：`game/tests/kernel_probe.gd` 的 base / integrated / codec headless 探针（20 项）。
2. 已收窄：运行时内核在 `game/scripts/core/`（13 个文件）；旧 codec 只留 V1 / V9 与必要 validator，作为 `tests/legacy_save/` 测试夹具。
3. 已通过：`game/tests/save_probe.gd` 的正式 schema v1 + store（18 项），覆盖创建、保存、读回、继续与备份恢复。
4. 下一步：最小 3D 视图、HUD 和 5 步任务，形成 10–15 分钟切片。
5. 切片可玩后，才进入 Step 3 归档 `client/`。

## 边界与验证

- `game/` 运行时禁止 import `client/` 或 `legacy/`；旧代码只通过提取加测试进入。
- `client/` 在 Step 2 通过前不移动；旧 schema 只作测试夹具。
- 启动 Godot、安装依赖、打包、推送和发布仍须另行授权。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 和 `git diff --check`；Step 2 起增加 `game/` 的静态与 headless 检查。
- 探针命令：`/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/kernel_probe.gd`；存档探针为同目录 `save_probe.gd`。结果见 [W49 周志](../devlogs/2026-W49.md)。
- 旧 Demo 的玩家体验证据仍以 [W48 周志](../devlogs/2026-W48.md) 为准；正式项目的第一份玩家证据来自新切片试玩。

## 回查

- [归档的 Daily Start 2026-11-28](../archive/planning-demo-v1/daily-start-2026-11-28.md)
- 旧 Demo 的 D1 / D2 隔离入口与证据见 [W48 周志](../devlogs/2026-W48.md) 与归档快照。
