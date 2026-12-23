---
maintenance: living
---

# Static Data Schema

更新时间：2026-12-23

## 正式工程的数据来源

正式 `game/` 从 [工厂数据目录](../../game/data/factory/) 和所属[模型](../../game/scripts/core/)读取规则。新建走 [SliceSetup](../../game/scripts/world/slice_setup.gd)，继续按[存档供给](../../game/scripts/save/README.md#首程供给)恢复原规则。能在目录中找到定义不代表该功能已在当前供给开放。

| 需要核对的内容 | 直接依据 |
| --- | --- |
| 核心、端口、供给与装配 | [核心定义](../../game/data/factory/integrated_rules.gd)、[配方和构件](../../game/data/factory/expansion_rules.gd)、[研究节点](../../game/data/factory/integrated_progression.gd) |
| 首程的产线与设备 | [扩建规则](../../game/scripts/core/first_run_model.gd)与[灰盒主线](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程) |
| 单核心维修、随身装配、配电、首矿与回板 | [材料与点位](../../game/data/factory/core_start_rules.gd)、[机架与施工段](../../game/scripts/core/core_start_model.gd)、[在制与回库校验](../../game/scripts/save/core_line_state.gd)、[开局专题](../features/factory-first-journey-core-start-v1.md#batch-3a) |
| 目标、存档与恢复 | [生产事实](formal-game-runtime-v1.md#facts)、[读回契约](formal-game-runtime-v1.md#save-contract) |

每个 `seal` 需要 2 份铁质残片和 1 份树脂。维修核心、装配采集器、主炉和组装机各用一枚。随身和核心面板共用三副机架，装配进度由待放构件和已安装实体还原。

v6 在 `state.core_start` 保存已采点和合成总数，维修状态在核心实体上。[首次送载体](../../game/scripts/save/formal_codec.gd)结清起步账后，从 v5 候选中移除这两处起步记录。库存与生产批次沿用原状态。面板选择和施工预览不写入世界。调整规则时核对稳定 ID、旧供给读回和物料守恒，再按[探针说明](../../game/tests/README.md)选择验证范围。

<a id="拆分说明"></a>

## 旧数据设计的适用范围

早期 `client/data/` 表结构和检查服务旧原型。下列文档保留字段与约束的设计来由，不向正式工程引入 JSON 目录、任务表、内容数量或旧 ID 命名门槛。

## 子文档

- [基础约定](static-data-foundation.md) · 静态定义、可变状态与稳定 ID
- [物品与配方](static-data-items-and-recipes.md) · 旧物品字段及解锁规则
- [世界与实体](static-data-world-and-entities.md) · 旧场景与实体数据
- [任务与本地化](static-data-quests-and-localization.md) · 旧任务图、本地化与存档关系
