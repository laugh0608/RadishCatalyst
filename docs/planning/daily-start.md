---
maintenance: living
---

# Daily Start

更新时间：2027-01-02

## 启动读取

先核对分支、暂存与工作区，遵循 [AGENTS.md](../../AGENTS.md)。依次查看[当前计划](current.md#next-actions)、本次专题和[最新周志](../devlogs/README.md)。需要定位上层目标时再读[产品路线图](roadmap.md)和[能力地图](../features/capability-map.md)。

<a id="next-day-tasks"></a>

## 当前交接

**产品 M2 已立项（2027-01-02），当前进入 [M2-A 生产经营闭环首期包](../features/factory-m2-operations-loop-v1.md#m2-a)。** M1 与 Step 2 已退出，Step 3 旧线归档与 `game/` 领域语义化重命名均已完成；离线核算已确认双炉并网后的真实矛盾（单铁矿 60/分 vs 双炉 30/分回压、北仓 200 格孤岛、固定燃烧发电机弃能与扩产跨过 360 kW 降速阈值）。

下一步：完成 M2-A（`factory_m2_ops_v1` 同世界交接、经营观测看板、自由施工与交互、无窗口探针脚本）代码与静态检查；取得当次 Godot 启动授权后执行探针回归、窗口审图与基于已并网保留档只读副本的真人经营试玩。

[W53 M2 立项周志](../devlogs/2026-W53.md#m2-kickoff) · [M2-A 合同](../features/factory-m2-operations-loop-v1.md#m2-a) · [图上定位](../architecture/architecture-map.html#industry) · [当前计划](current.md#next-actions)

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
