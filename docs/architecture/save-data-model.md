---
maintenance: living
---

# Save Data Model

更新时间：2026-12-12

正式 `game/` 使用 [factory_formal schema v1](formal-game-runtime-v1.md#save-contract)。[起步供给标识](../../game/scripts/save/README.md#首程供给)决定可恢复的规则和布局。旧 Demo 的 schema 1 与它不互读。

## 旧 Demo 存档与前置设计

- [Integrated Demo Save V1](../archive/pre-formal/architecture/factory-integrated-demo-save-v1.md)：基础整合 schema 9 的核心、研究、固定燃烧与严格恢复合同，附 D1 / D2 隔离身份索引。

- [Factory World State And Save V1](../archive/pre-formal/architecture/factory-world-state-and-save-v1.md)：旧三维工厂入口、权威状态与独立 schema 1，以及各后续身份的路由；保留旧二维世界，当前未实现多人。
- [Factory Energy Save V8](../archive/pre-formal/architecture/factory-energy-save-v8.md)：旧 Demo 中 E2 的待机能量账、严格恢复与 E1 / V7 显式复制；旧 [V7](../archive/pre-formal/architecture/factory-energy-save-v7.md) 原规则继续。

- [Slice Runtime Systems](../archive/pre-formal/architecture/slice-runtime-systems.md)：保留的二维像素切片的多世界目录、schema 10、建筑 / 反应器 / 外勤 / 装备状态、派生拓扑和 schema 2–9 迁移边界。
- [原则与分层](save-model-principles.md)：存档原则、分层、静态配置关系和稳定 ID 规则。
- [世界存档结构](world-save-structure.md)：世界档案、区域、地图对象、敌人、建筑和任务状态建议。
- [角色档案与文件](character-save-and-files.md)：角色档案、命令关系和文件格式建议。
- [实现与迁移](../archive/pre-formal/architecture/save-implementation-and-migration.md)：旧原型实现、迁移校验、最小集合和阶段结论。
