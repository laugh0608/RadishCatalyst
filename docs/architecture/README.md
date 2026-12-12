# Architecture Documents

影响工程边界、数据模型、联机策略和长期演进路线的架构文档。

## 正式项目 `game/`

- [首程运行时架构图](formal-game-runtime-v1.md#runtime) · [从生产事实恢复进度](formal-game-runtime-v1.md#facts) · [正式 schema v1](formal-game-runtime-v1.md#save-contract)
- [工程结构](../../game/README.md#结构) · [供给与兼容范围](../../game/scripts/save/README.md#首程供给) · [阶段进度图](../planning/current.md#progress)

## 旧 Demo `client/` 对照

- [Factory Integrated Demo Save V1](factory-integrated-demo-save-v1.md)（基础整合 schema 9 与 D1 / D2 隔离身份索引）
- [Factory Engineering Scale V1](factory-engineering-scale-v1.md)（独立工程身份及 D4-S 开发机规模证据；目标硬件与新负载另验）
- [Factory Energy Save V8](factory-energy-save-v8.md)（新版 E2 待机能量账、旧 E1 / V7 保留源档的显式复制）
- [Factory Energy Save V7](factory-energy-save-v7.md)（E2 能源权威状态、严格守恒与保留原 E1 的显式复制）
- [Factory Admission Save V5](factory-admission-save-v5.md)（当前新勘探世界、准入配额严格状态与 4→5 独立原档升级）
- [Factory Routing Save V4](factory-routing-save-v4.md)（A 附件严格状态与 3→4 显式升级，旧 V4 原规则保持）
- [Factory Discovery Save V3](factory-discovery-save-v3.md)（范围自动电网、旧接线世界显式升级与独立原档备份）
- [Factory Discovery Save V2](factory-discovery-save-v2.md)（联合字段、严格解码与旧手动电网合同；schema 3 / 4 / 5 的共同字段基础）
- [Factory World State And Save V1](factory-world-state-and-save-v1.md)（已接入的工厂状态与独立存档合同，计时和验收缺口单列）
- [Production Client Technology Assessment V1](production-client-technology-assessment-v1.md)（路线评估依据；Godot 3D 首包基础已实现）
- [Slice Runtime Systems](slice-runtime-systems.md)

## 架构专题与长期设计

- [Runtime Systems Overview](runtime-systems-overview.md)
- [Multiplayer and Save Architecture](multiplayer-and-save-architecture.md)
- [Code Style And Language Practices](code-style-and-language-practices.md)
- [Platform And Compatibility](platform-and-compatibility.md)
- [Save Data Model](save-data-model.md)
- [Static Data Schema](static-data-schema.md)
- [Godot Project Structure](godot-project-structure.md)
