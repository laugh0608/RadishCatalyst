# Daily Start

更新时间：2026-12-12

## 启动读取

先检查 `dev` 工作区并遵循 `AGENTS.md`，再读 [Current Plan](current.md)、[Formal Project Reset V1](formal-project-reset-v1.md)、[Game README](../../game/README.md) 和 [Legacy README](../../legacy/README.md)。旧 Demo 细节只在回查时展开 [W48 周志](../devlogs/2026-W48.md) 与[归档的 Demo 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)。

## 当前交接

先读[当前顺位](current.md#当前顺位)、[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)和 [W50 周志](../devlogs/2026-W50.md#first-outer-passage)。正式 `game/` 已接通送载体、启矿、主炉回程选路、板材装配、北线发电、玩家建炉、接带和并网。接带档并网后可自愿研究催化剂，投产后可另行改装制剂机并开通外矿道。旧预置档和原扩建档保留布局。

## Step 2 顺序

1. 工程骨架、内核提取、正式 schema v1 和早期灰盒记录见 [W49 周志](../devlogs/2026-W49.md)。旧 codec 只作测试夹具。
2. [主动扩建与双续档](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)已取得定向、窗口和按自然时钟行走的合成输入证据。旧 Demo 与正式项目已对照 180 秒主炉单线和[两处晶矿的共同生产规则](../../game/tests/README.md#两处晶矿的内核对照)。
3. [接带版人工试玩](../devlogs/2026-W50.md#first-return-pace)已完成选路、扩建、并网、停机和并网后继续。放炉前继续按萝卜SAMA要求只做自动复核。试玩到并网约 4 分 5 秒，反馈无明显卡点。
4. [可选样本工艺](../features/factory-first-journey-guidance-v1.md#并网后的可选样本工艺)已取得[西南线人工反馈](../devlogs/2026-W50.md#catalyst-first-play)。从继续到首份入仓约 74 秒，流程顺畅，能看出入仓。西北线有自动证据，尚未确认玩家对两矿取舍的理解。保留[独立试玩批次](../../game/tests/README.md#隔离试玩) `pace_1212c_1805` 序号 4 和 `catalyst_1212_seq4` 序号 5。后者已开启新供给，旧程序无法读取。后续复核另取副本。
5. [外矿道与富晶回报](../features/factory-first-journey-guidance-v1.md#用催化剂打通外矿道)已通过[两矿自动复核](../devlogs/2026-W50.md#first-outer-passage)。保留未改装副本 `passage_1212_seq5`。下一步在萝卜SAMA方便时复核改装、选址、补料、穿越矿口和领取回报。保留现有节奏，整段新档 10–15 分钟体验仍待验证。
6. [美术小样](../design/formal-art-proof-plan-v1.md)沿用 Gate 1 要求。灰盒继续优先处理影响操作与辨识的问题。

## 边界与验证

- `game/` 运行时禁止 import `client/` 或 `legacy/`；旧代码只通过提取加测试进入。
- `client/` 在 Step 2 通过前不移动；旧 schema 只作测试夹具。
- 启动 Godot、安装依赖、打包、推送和发布仍须另行授权。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 和 `git diff --check`；Step 2 起增加 `game/` 的静态与 headless 检查。
- `game/` 的模型、场景、窗口及三进程探针见 [Game Probes](../../game/tests/README.md)，启动 Godot 前先告知。新批次使用仓库内隔离存档。
- 旧 Demo 的玩家体验证据见 [W48 周志](../devlogs/2026-W48.md)，正式项目的第一份玩家证据见 [W50 周志](../devlogs/2026-W50.md#formal-first-play)。

## 回查

- [归档的 Daily Start 2026-11-28](../archive/planning-demo-v1/daily-start-2026-11-28.md)
- 旧 Demo 的 D1 / D2 隔离入口与证据见 [W48 周志](../devlogs/2026-W48.md) 与归档快照。
