---
maintenance: living
---

# Runtime Systems Overview

更新时间：2026-12-12

正式 `game/` 的 [Boot、模型与存档数据流](formal-game-runtime-v1.md#runtime)和[目标派生依据](formal-game-runtime-v1.md#facts)独立于旧 Demo。

## 旧 Demo 运行时对照

- [Factory World State And Save V1](../archive/pre-formal/architecture/factory-world-state-and-save-v1.md)：旧三维工厂入口、权威状态与独立 schema 1；保留旧二维世界，当前未实现多人。
- [Factory Energy Save V8](../archive/pre-formal/architecture/factory-energy-save-v8.md)：新版待机能量账、有限余能与统计校验、保留原 E1 / V7 的显式复制；旧规则见 [V7](../archive/pre-formal/architecture/factory-energy-save-v7.md)，内容范围见 [E2](../archive/pre-formal/features/factory-production-expansion-e2.md)。

- [Slice Runtime Systems](../archive/pre-formal/architecture/slice-runtime-systems.md)：保留的 `Boot → SliceWorld` 的建筑、供电、物流、外勤战斗、派生旅程引导、时间推进和切片存档边界。
- [冻结旧纵切运行时总览](../archive/pre-formal/architecture/runtime-systems-summary.md)：`GameRoot + VerticalSliceMap` 系统组成、职责和直接真相源。
- [冻结旧纵切数据流与硬边界](../archive/pre-formal/architecture/runtime-dataflow-and-boundaries.md)：旧纵切关键数据流、硬边界和扩内容结论。
