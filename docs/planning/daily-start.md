---
maintenance: living
---

# Daily Start

更新时间：2026-12-23

## 启动读取

先核对分支、暂存与工作区，遵循 [AGENTS.md](../../AGENTS.md)。依次查看[当前计划](current.md#next-actions)、本次专题和[最新周志](../devlogs/README.md)。需要定位上层目标时再读[产品路线图](roadmap.md)和[能力地图](../features/capability-map.md)。

<a id="next-day-tasks"></a>

## 当前交接

[单核心整段真人试玩](../devlogs/2026-W52.md#core-full-manual)已在 `f1ae9a84` 从新档走到并网。前台 202.766 秒，按键分两次取板后一次投齐，切回顺手。主档序号 4 已进入 v3，首批催化剂在制。备份序号 3 保留 v5 并网结果。

`00e01372` 记录了这次试玩与装配折返反馈。随后[起步设备随身装配](../features/factory-first-journey-core-start-v1.md#portable-review)已通过自动步行、宽窄窗口与续档验证。下一步评审默认入口，决定前保持 v5。若只需验证提示和操作手感，经授权从[分流处样本](../devlogs/2026-W52-verification.md#portable-samples)另建副本，原地装配并到机位安装主炉即可。

复用[第三批 C 的分批取退投与跨进程验证](../devlogs/2026-W52.md#core-expansion)。若需补测真人退板、分次投料或拖动中切回，另获授权后从 `handoff` 序号 2 或 `split` 序号 3 建独立副本，避免重跑全线。入口选择与阶段退出另评。[图上定位](../architecture/architecture-map.html#opening) · [当前顺位](current.md#next-actions) · [退出矩阵](current.md#第一里程碑)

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
