---
maintenance: living
---

# Godot Project Structure

更新时间：2026-12-12

正式工程以 [game/ 目录](../../game/README.md#结构)和[首程运行时架构图](formal-game-runtime-v1.md#runtime)为准。[迁移计划](../planning/formal-project-reset-v1.md#三步迁移)说明旧客户端与归档边界。

## 旧 Demo 工程与早期分层设计

- [Integrated Demo Save V1](../archive/pre-formal/architecture/factory-integrated-demo-save-v1.md)：基础整合 schema 9 的核心、研究、固定燃烧与严格恢复合同，附 D1 / D2 隔离身份索引。

- [Factory World State And Save V1](../archive/pre-formal/architecture/factory-world-state-and-save-v1.md)：旧三维工厂入口、权威状态、独立 schema 1 与工厂共用的文件协议；保留旧二维世界，当前未实现多人。
- [Factory Discovery Save V2](../archive/pre-formal/architecture/factory-discovery-save-v2.md)：勘探工厂独立 schema 2、电力 / 发现 / 多物料 / 统计状态，不迁移已有 schema 1 或旧二维 schema 10。
- [Factory Energy Save V8](../archive/pre-formal/architecture/factory-energy-save-v8.md)：新版待机能量账、有限余能与统计校验、保留原 E1 / V7 的显式复制；旧规则见 [V7](../archive/pre-formal/architecture/factory-energy-save-v7.md)，内容范围见 [E2](../archive/pre-formal/features/factory-production-expansion-e2.md)。

- [工程结构与分层原则](../archive/pre-formal/architecture/godot-project-structure-layout.md)：工程位置、推荐目录结构和 Godot 分层原则。
- [运行组织与边界](../archive/pre-formal/architecture/godot-project-structure-runtime.md)：场景组织、自动加载、命令流、验证入口和当前边界。
