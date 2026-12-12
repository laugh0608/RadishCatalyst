# Daily Start

更新时间：2026-12-12

## 启动读取

先检查 `dev` 工作区并遵循 `AGENTS.md`，再读 [Current Plan](current.md)、[Formal Project Reset V1](formal-project-reset-v1.md)、[Game README](../../game/README.md) 和 [Legacy README](../../legacy/README.md)。旧 Demo 细节只在回查时展开 [W48 周志](../devlogs/2026-W48.md) 与[归档的 Demo 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)。

## 当前交接

先读[当前顺位](current.md#当前顺位)、[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)和 [W50 周志](../devlogs/2026-W50.md)。正式 `game/` 已接通核心送载体、启矿、板材装配、北线发电、玩家建炉、接带和并网。旧预置档保留原布局，体验扩建要从新游戏开始。

## Step 2 顺序

1. 工程骨架、内核提取、正式 schema v1 和早期灰盒记录见 [W49 周志](../devlogs/2026-W49.md)。旧 codec 只作测试夹具。
2. [主动扩建与双续档](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)已取得定向、窗口和按自然时钟行走的合成输入证据。单线对照覆盖 180 秒，中途分别通过两版存档恢复。
3. [第一次人工试玩](../devlogs/2026-W50.md#formal-first-play)已完成选址、接带、并网和停机，到并网的前台时间约 3 分 15 秒。[实心设备与遮挡复核](../devlogs/2026-W50.md#solid-sightlines)后，下一步由新档玩家选择核心北口和拐点接带。人工序号 4 仍在，但原试玩目录最近一次新建的是另一个序号 1。人工续档需在独立目录使用序号 4 副本。继续分别验证人工续档与首程节奏，暂不判定 Step 2 退出。
4. [美术小样](../design/formal-art-proof-plan-v1.md)沿用 Gate 1 要求。灰盒继续优先处理影响操作与辨识的问题。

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
