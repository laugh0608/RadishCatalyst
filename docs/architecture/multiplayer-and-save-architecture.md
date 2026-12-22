---
maintenance: living
---

# RadishCatalyst / 异星催化 联机模式与存档架构前置设计

更新时间：2026-12-12

现行 `game/` 为单机灰盒，见[正式存档与读回校验](formal-game-runtime-v1.md#save-contract)和[首程供给](../../game/scripts/save/README.md#首程供给)。联机部分保留为长期设计。

## 旧 Demo 存档与联机前置设计

- [Integrated Demo Save V1](../archive/pre-formal/architecture/factory-integrated-demo-save-v1.md)：基础整合 schema 9 的核心、研究、固定燃烧与严格恢复合同，附 D1 / D2 隔离身份索引。

- [Factory World State And Save V1](../archive/pre-formal/architecture/factory-world-state-and-save-v1.md)：旧三维工厂入口、权威状态与独立 schema 1；保留旧二维世界，当前未实现多人。
- [E1 内容存档合同](../archive/pre-formal/features/factory-production-expansion-e1.md#内容存档与守恒合同)：已实现独立 schema 6、制造账、逐物料守恒及主副产出活批校验；默认基础与旧 V5 保持，不做跨身份升级。

- [联机模型](multiplayer-model.md)：最终联机方向、形态分层、核心玩法边界和房间模型。
- [存档归属模型](save-ownership-model.md)：世界、角色、基地、队伍和版本兼容的存档归属。
- [同步与服务边界](network-sync-and-service-boundaries.md)：同步方式、P2P 边界、协作人数、权限和云存档建议。
- [演进路线与避坑](multiplayer-roadmap-and-pitfalls.md)：长期架构演进、当前必须避免的问题和执行建议。
