# Daily Start

更新时间：2026-12-17

## 启动读取

先检查 `dev` 工作区并遵循 `AGENTS.md`，再读 [Current Plan](current.md)、[Formal Project Reset V1](formal-project-reset-v1.md)、[Game README](../../game/README.md) 和 [Legacy README](../../legacy/README.md)。旧 Demo 细节只在回查时展开 [W48 周志](../devlogs/2026-W48.md) 与[归档的 Demo 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)。

<a id="next-day-tasks"></a>

## 当前交接

先看[接下来的事项](current.md#next-actions)和[阶段进度图](current.md#progress)。Step 2 继续。[新档整段试玩](../devlogs/2026-W51.md#full-review)已走到富晶回报，10–15 分钟目标尚未证实。[端口短试玩](../devlogs/2026-W51.md#ports-manual)到接通主炉回程。[设备面板与背包](../features/factory-first-journey-guidance-v1.md#inventory-transfer)已接入正式新档 v5。[组装机拖放与失焦修正](../devlogs/2026-W51.md#inventory-manual)后玩家反馈可继续。旧接带档 v2 不迁移。合成路线和内核对照见 [W50 提交回顾](../devlogs/2026-W50.md#daily-review-1212)。

[单核心开局第一批](../features/factory-first-journey-core-start-v1.md#repair)已完成[自动验证](../devlogs/2026-W51.md#core-repair)和[真人试玩](../devlogs/2026-W51.md#core-repair-manual)。下一步按[第二批范围](../features/factory-first-journey-core-start-v1.md#batches)，从核心修复后装配采集器，预览配电，在西北铁矿放置并启动，停在出口出现第一份铁矿。继续用独立 v6 档，默认新游戏仍为 v5。

<a id="review-copy"></a>

## 保留的试玩档

下表为已使用的[隔离试玩](../../game/tests/README.md#隔离试玩)批次。新档试玩另用空批次。关窗后不自动重开。

| 批次 | 存档状态 | 用途 |
| --- | --- | --- |
| `pace_1212c_1805` | 序号 4，接带并网、发电机关闭，供给 v2 | 保留人工原档 |
| `catalyst_1212_seq4` | 序号 5，西南线已投产，供给 v3 | 保留人工原档 |
| `passage_1212_seq5` | 序号 5 副本和误点「新游戏」产生的另一世界 | 保留记录，不用来继续 |
| `passage_1216_seq5` | 序号 6，外矿道已开、背包 3 份催化剂，供给 v4 | 保留人工原档，未重开读回 |
| `full_1216_01` | 新档整段，序号 4 已领回报，供给 v4，备份为并网后序号 3 | 保留人工原档，未重开读回 |
| `ports_1217_01` | 序号 1，供给 v2，仅初始状态 | 保留短试玩记录，接通回程的进度未保存 |
| `inventory_1217_01` | 序号 1，供给 v5，仅初始状态 | 保留面板试玩记录，关窗时背包中的 4 块板未保存 |

批次位于 `tools/runtime-intake/review-worlds/formal-first-run-<批次>/`。以实际存档序号和[供给标识](../../game/scripts/save/README.md#首程供给)为准。局部复核另建批次，只复制目标世界并核对哈希，原档只读。

[首玩计时](../../game/tests/README.md#如何读首玩计时)分开记录前台时间和模型时间。放炉前继续沿用[自动复核](../devlogs/2026-W50.md#first-return-pace)。保留现有生产速度，[美术小样](../design/formal-art-proof-plan-v1.md)沿用 Gate 1 范围。

## 边界与验证

- `game/` 运行时禁止 import `client/` 或 `legacy/`；旧代码只通过提取加测试进入。
- `client/` 在 Step 2 通过前不移动；旧 schema 只作测试夹具。
- [启动 Godot](../process/agent-collaboration.md#godot-启动授权)（含 headless）、安装依赖、打包、推送和发布仍须另行授权。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 和 `git diff --check`。正式工程分层见[运行时架构图](../architecture/formal-game-runtime-v1.md#runtime)，模型、场景、窗口及跨进程回归入口见 [Game Probes](../../game/tests/README.md)。`check-client` 只覆盖旧 Demo。
- 旧 Demo 的玩家体验证据见 [W48 周志](../devlogs/2026-W48.md)，正式项目的第一份玩家证据见 [W50 周志](../devlogs/2026-W50.md#formal-first-play)。

## 回查

- 旧 Demo 的 D1 / D2 隔离入口与证据见 [W48 周志](../devlogs/2026-W48.md) 与[归档快照](../archive/planning-demo-v1/daily-start-2026-11-28.md)。
