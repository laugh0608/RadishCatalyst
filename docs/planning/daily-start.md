# Daily Start

更新时间：2026-12-12

## 启动读取

先检查 `dev` 工作区并遵循 `AGENTS.md`，再读 [Current Plan](current.md)、[Formal Project Reset V1](formal-project-reset-v1.md)、[Game README](../../game/README.md) 和 [Legacy README](../../legacy/README.md)。旧 Demo 细节只在回查时展开 [W48 周志](../devlogs/2026-W48.md) 与[归档的 Demo 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)。

<a id="next-day-tasks"></a>

## 当前交接

先看[接下来的事项](current.md#next-actions)和[阶段进度图](current.md#progress)。Step 2 继续，优先验证玩家能否独立完成[制剂、开路和带回富晶](../features/factory-first-journey-guidance-v1.md#用催化剂打通外矿道)，随后用新档复核[完整首程](formal-project-reset-v1.md#首程试玩与续档)。[W50 提交回顾](../devlogs/2026-W50.md#daily-review-1212)列出真人、合成路线和内核对照各自的范围。旧周志中的接续事项回查[Demo 阶段评审](../archive/planning-demo-v1/daily-start-2026-11-28.md#next-day-tasks)。

<a id="review-copy"></a>

## 下次试玩用档

本机已保留未改装副本 `passage_1212_seq5`。下次萝卜SAMA方便时，按[隔离试玩](../../game/tests/README.md#隔离试玩)使用 `-- review passage_1212_seq5`，从普通窗口 Boot 点「继续」。关窗后不自动重开。

| 批次 | 存档状态 | 用途 |
| --- | --- | --- |
| `pace_1212c_1805` | 序号 4，接带并网、发电机关闭，供给 v2 | 保留人工原档 |
| `catalyst_1212_seq4` | 序号 5，西南线已投产，供给 v3 | 保留人工原档 |
| `passage_1212_seq5` | 序号 5 的独立副本，专仓 5 份催化剂、背包 1 个矿壳样本 | 外矿道短试玩，确认改装后为 v4 |

批次位于 `tools/runtime-intake/review-worlds/formal-first-run-<批次>/`。以实际存档序号和[供给标识](../../game/scripts/save/README.md#首程供给)为准，例如 `catalyst_1212_seq4` 从序号 4 复制，实际进度已到序号 5。若副本已使用，另建新批次复制原档，原档只读。整段试玩另用全新批次点「新游戏」。

[首玩计时](../../game/tests/README.md#如何读首玩计时)分开记录前台时间和模型时间。放炉前继续沿用[自动复核](../devlogs/2026-W50.md#first-return-pace)。保留现有生产速度，[美术小样](../design/formal-art-proof-plan-v1.md)沿用 Gate 1 范围。

## 边界与验证

- `game/` 运行时禁止 import `client/` 或 `legacy/`；旧代码只通过提取加测试进入。
- `client/` 在 Step 2 通过前不移动；旧 schema 只作测试夹具。
- [启动 Godot](../process/agent-collaboration.md#godot-启动授权)（含 headless）、安装依赖、打包、推送和发布仍须另行授权。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 和 `git diff --check`。正式工程分层见[运行时架构图](../architecture/formal-game-runtime-v1.md#runtime)，模型、场景、窗口及跨进程回归入口见 [Game Probes](../../game/tests/README.md)。`check-client` 只覆盖旧 Demo。
- 旧 Demo 的玩家体验证据见 [W48 周志](../devlogs/2026-W48.md)，正式项目的第一份玩家证据见 [W50 周志](../devlogs/2026-W50.md#formal-first-play)。

## 回查

- 旧 Demo 的 D1 / D2 隔离入口与证据见 [W48 周志](../devlogs/2026-W48.md) 与[归档快照](../archive/planning-demo-v1/daily-start-2026-11-28.md)。
