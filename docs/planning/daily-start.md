---
maintenance: living
---

# Daily Start

更新时间：2026-12-23

## 启动读取

先核对分支、暂存与工作区，遵循 [AGENTS.md](../../AGENTS.md)。依次查看[当前计划](current.md#next-actions)、本次专题和[最新周志](../devlogs/README.md)。需要定位上层目标时再读[产品路线图](roadmap.md)和[能力地图](../features/capability-map.md)。

<a id="next-day-tasks"></a>

## 当前交接

[默认新档真人试玩](../devlogs/2026-W52-verification.md#default-opening-manual)已在 `46074767` 走到并网，前台 205.600 秒。玩家确认随身装配解决折返，主动等齐板材，取 1 再取 3，一次投 4。主档序号 4 与备份序号 3 均已并网，未领研究板。与[改动前试玩](../devlogs/2026-W52.md#core-full-manual)分列。

[默认开局切换与回归](../devlogs/2026-W52-verification.md#default-opening)承接 `f274de14` 的入口评审。普通「新游戏」创建单核心 v6，确认送载体后原世界接到 v5。「继续」按原供给恢复。自动验证与真人试玩仍只用隔离存档。

自动新档已走通交接、分批取退投、放炉前与并网后跨进程继续。本轮真人档未重开。下一步按[评审清单](milestone-review-checklist.md)核对 M1 与 Step 2，重点解释熟悉玩家用时与体验目标的差距。局部疑点可从[分流处](../devlogs/2026-W52-verification.md#portable-samples)或[自动路线序号 4–8 的存档](../devlogs/2026-W52-verification.md#default-opening)另建副本短测。入口选择与阶段退出分别确认。[图上定位](../architecture/architecture-map.html#opening) · [当前顺位](current.md#next-actions) · [退出矩阵](current.md#第一里程碑)

<a id="review-copy"></a>

## 保留的试玩档

- [已用批次、序号和保留状态](../devlogs/2026-W52.md#review-worlds)只用于定位。新档体验使用全新空批次。局部复核另建独立副本，只复制目标世界、主备档和摘要，核对哈希及[供给标识](../../game/scripts/save/README.md#首程供给)。原档只读。
- [review](../../game/tests/README.md#隔离试玩) 与 [core-review](../../game/tests/README.md#core-start) 仅批次目录不同，均沿用正式 Boot 的默认开局。按[首玩计时](../../game/tests/README.md#如何读首玩计时)分别记录前台和模型时间。按授权终点停止，关窗后不自动重开。

## 边界与验证

- [正式工程](../../game/README.md)与[旧 Demo](../../legacy/README.md)分开。工程迁移见[三步计划](formal-project-reset-v1.md#三步迁移)。`check-client` 仅覆盖旧线，静态复查按[贡献指南](../../CONTRIBUTING.md#本地验证)显式禁用 Godot。
- [启动 Godot](../process/agent-collaboration.md#godot-启动授权)含导入、headless 和脚本间接启动，均须当次明确授权。按[探针与隔离试玩](../../game/tests/README.md)选择对应入口。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 与 `git diff --check`，核对[自动检查边界](../STANDARDS.md#automation)与[派生视图](../STANDARDS.md#derived-views)。

## 回查

[首程分段验证](../devlogs/2026-W50.md#daily-review-1212) · [12 月 16–17 日回顾](../devlogs/2026-W51.md#daily-review-1217) · [旧 Demo 记录](../devlogs/2026-W48.md) · [旧交接快照](../archive/planning-demo-v1/daily-start-2026-11-28.md)
