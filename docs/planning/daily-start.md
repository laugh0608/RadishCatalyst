---
maintenance: living
---

# Daily Start

更新时间：2026-12-23

## 启动读取

先核对分支、暂存与工作区，遵循 [AGENTS.md](../../AGENTS.md)。依次查看[当前计划](current.md#next-actions)、本次专题和[最新周志](../devlogs/README.md)。需要定位上层目标时再读[产品路线图](roadmap.md)和[能力地图](../features/capability-map.md)。

<a id="next-day-tasks"></a>

## 当前交接

[第三批 B 真人交接](../devlogs/2026-W52.md#core-handoff-manual)已实收 2 份载体。玩家主动继续扩建，副本主档序号 5、备份 4 均已并网。取板前存读仅有[自动证据](../devlogs/2026-W52.md#core-handoff)。[第三批 C 自动复核](../devlogs/2026-W52.md#core-expansion)已验证分批取退投、放炉前与并网后跨进程继续，B 真人档独立副本也能续产。默认新游戏保持 v5。

下一步把[分批拖放和真实切回](../features/factory-first-journey-guidance-v1.md#inventory-transfer)并入整段候选试玩，避免重复跑线。若只核对面板，另获授权后把 [C 自动样本](../../game/tests/README.md#core-expansion)的 `handoff` 序号 2（取板前）或 `split` 序号 3（已投 1、背包 1）复制到全新 `core-review` 批次。B 真人原档已并网，不能用来复现这两处。入口选择与阶段退出另评。[图上定位](../architecture/architecture-map.html#built-expansion) · [当前顺位](current.md#next-actions) · [退出矩阵](current.md#第一里程碑)

<a id="review-copy"></a>

## 保留的试玩档

- [已用批次、序号和保留状态](../devlogs/2026-W52.md#review-worlds)只用于定位。新档体验使用全新空批次。局部复核另建独立副本，只复制目标世界、主备档和摘要，核对哈希及[供给标识](../../game/scripts/save/README.md#首程供给)。原档只读。
- 普通 [review](../../game/tests/README.md#隔离试玩) 与单核心 [core-review](../../game/tests/README.md#core-start) 分开。按[首玩计时](../../game/tests/README.md#如何读首玩计时)分别记录前台和模型时间。按授权终点停止，关窗后不自动重开。

## 边界与验证

- [正式工程](../../game/README.md)与[旧 Demo](../../legacy/README.md)分开。工程迁移见[三步计划](formal-project-reset-v1.md#三步迁移)。`check-client` 仅覆盖旧线，静态复查按[贡献指南](../../CONTRIBUTING.md#本地验证)显式禁用 Godot。
- [启动 Godot](../process/agent-collaboration.md#godot-启动授权)含导入、headless 和脚本间接启动，均须当次明确授权。按[探针与隔离试玩](../../game/tests/README.md)选择对应入口。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 与 `git diff --check`，核对[自动检查边界](../STANDARDS.md#automation)与[派生视图](../STANDARDS.md#derived-views)。

## 回查

[首程分段验证](../devlogs/2026-W50.md#daily-review-1212) · [12 月 16–17 日回顾](../devlogs/2026-W51.md#daily-review-1217) · [旧 Demo 记录](../devlogs/2026-W48.md) · [旧交接快照](../archive/planning-demo-v1/daily-start-2026-11-28.md)
