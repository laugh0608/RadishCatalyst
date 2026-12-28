---
maintenance: living
---

# Daily Start

更新时间：2026-12-28

## 启动读取

先核对分支、暂存与工作区，遵循 [AGENTS.md](../../AGENTS.md)。依次查看[当前计划](current.md#next-actions)、本次专题和[最新周志](../devlogs/README.md)。需要定位上层目标时再读[产品路线图](roadmap.md)和[能力地图](../features/capability-map.md)。

<a id="next-day-tasks"></a>

## 当前交接

**M1 与 Step 2 已确认退出，Step 3 旧线归档与 `game/` 领域语义化重命名均已完成。** 萝卜SAMA接受熟悉玩家用时偏差并保留新玩家节奏待盲测解冻后复核；原 `client/` 已迁至 `legacy/client-demo/`，旧二维检查迁至 `legacy/checks-2d/`，`game/` 45 个 `slice_*` 文件已更名并通过 12 项无窗口探针回归（2,640/0），正式主静态检查为 `./scripts/check-game.sh`。

下一步：单独评审[产品 M2 生产经营闭环](roadmap.md#m2)立项，从已并网的双炉产线出发核对瓶颈识别与调整收益。

[W53 归档与重命名周志](../devlogs/2026-W53.md#game-semantic-rename) · [M1 评审记录](../devlogs/2026-W52-verification.md#m1-step2-review) · [图上定位](../architecture/architecture-map.html#archive) · [退出矩阵](current.md#第一里程碑)

<a id="review-copy"></a>

## 保留的试玩档

- [已用批次、序号和保留状态](../devlogs/2026-W52.md#review-worlds)只用于定位。新档体验使用全新空批次。局部复核另建独立副本，只复制目标世界、主备档和摘要，核对哈希及[供给标识](../../game/scripts/save/README.md#首程供给)。原档只读。
- [review](../../game/tests/README.md#隔离试玩) 与 [core-review](../../game/tests/README.md#core-start) 仅批次目录不同，均沿用正式 Boot 的默认开局。按[首玩计时](../../game/tests/README.md#如何读首玩计时)分别记录前台和模型时间。按授权终点停止，关窗后不自动重开。

## 边界与验证

- [正式工程](../../game/README.md)与[归档旧 Demo](../../legacy/README.md)分开。工程迁移见[三步计划](formal-project-reset-v1.md#三步迁移)。`check-game` 覆盖正式工程静态检查；`legacy/checks-2d/check-client.sh` 仅覆盖旧线，静态复查按[贡献指南](../../CONTRIBUTING.md#本地验证)显式禁用 Godot。
- [启动 Godot](../process/agent-collaboration.md#godot-启动授权)含导入、headless 和脚本间接启动，均须当次明确授权。按[探针与隔离试玩](../../game/tests/README.md)选择对应入口。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 与 `git diff --check`，核对[自动检查边界](../STANDARDS.md#automation)与[派生视图](../STANDARDS.md#derived-views)。

## 回查

[首程分段验证](../devlogs/2026-W50.md#daily-review-1212) · [12 月 16–17 日回顾](../devlogs/2026-W51.md#daily-review-1217) · [旧 Demo 记录](../devlogs/2026-W48.md) · [旧交接快照](../archive/planning-demo-v1/daily-start-2026-11-28.md)
