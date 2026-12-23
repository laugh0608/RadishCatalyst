---
maintenance: living
---

# Daily Start

更新时间：2026-12-23

## 启动读取

先核对分支、暂存与工作区，遵循 [AGENTS.md](../../AGENTS.md)。依次查看[当前计划](current.md#next-actions)、本次专题和[最新周志](../devlogs/README.md)。需要定位上层目标时再读[产品路线图](roadmap.md)和[能力地图](../features/capability-map.md)。

<a id="next-day-tasks"></a>

## 当前交接

**优先处理[退出评审](../devlogs/2026-W52-verification.md#m1-step2-review)中的阶段决定。** `46074767` 的[默认 v6 真人验收](../devlogs/2026-W52-verification.md#default-opening-manual)已提交为 `73bc265e`。熟悉玩家独立并网保存，前台 205.600 秒，确认装配折返已解决，等板是主动选择。[自动回归](../devlogs/2026-W52-verification.md#default-opening)完成分批取退投、放炉前与并网后跨进程继续。[共享内核复验](../devlogs/2026-W52-verification.md#共享内核复验)两工程 268 点一致。

建议接受熟悉玩家用时偏差，保留新玩家 10–15 分钟体验待验。当前仍是 M1 与 Step 2，等待萝卜SAMA 确认。盲测和分发冻结，保留 `client/` 原位。若确认退出，按[接下来的事项](current.md#next-actions)先只读梳理 Step 3 归档范围、检查入口和回退办法，再单独评审 M2 的产线瓶颈与调整收益。

无需同一玩家重跑。若需查退板、分次投料或拖动中切回，另获授权后从[自动序号 4 或 5](../devlogs/2026-W52-verification.md#default-opening)建副本短测。

[两日提交回顾](../devlogs/2026-W52-verification.md#review-1223) · [图上定位](../architecture/architecture-map.html#step2) · [退出矩阵](current.md#第一里程碑)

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
