---
maintenance: frozen
---

# Static Data Schema - 任务与本地化

返回：[Static Data Schema](static-data-schema.md)

> 以下任务图约束和本地化建议适用于旧 `client/` 纵切。正式 `game/` 首程从[生产事实](formal-game-runtime-v1.md#facts)派生目标，任务表、旧完成标记与旧校验脚本均不参与正式世界恢复。

## 任务数据

任务数据需要支持主线、支线和教程目标。

建议字段：

```text
id
display_name_key
description_key
quest_type
stage
objectives
prerequisites
rewards
unlock_effects
next_quest_ids
public_level
```

线性任务推进使用 `next_quest_ids`。`unlock_effects` 用于区域、配方、切片标记或非线性任务解锁；同一个任务不应同时写入 `next_quest_ids` 和 `unlock_effects`，避免任务激活来源出现双口径。`scripts/check-client-data.ps1` 会拦截这种重复声明。

当任务目标直接引用 `region.*` 时，对应区域的 `quest_refs` 必须包含该任务；当任务目标通过场景中的采集点、加工设备、建造点、敌人或检查点落在某个区域时，该区域的 `quest_refs` 也必须包含该任务，避免任务目标、区域数据和 HUD / 地图提示出现分叉。

旧纵切主线任务图必须满足：

- 只有一个无前置的主线入口。
- `next_quest_ids` 与后续任务 `prerequisites` 双向对齐。
- 后续主线任务的 `stage` 必须递增。
- 所有主线任务都能从入口沿 `next_quest_ids` 到达。
- 主线任务图不得成环。
- 终点主线任务必须唯一解锁 `slice_01_complete`。

任务目标来源也纳入静态检查：

- `gather_item` 目标必须能从地图对象掉落 / 采样、敌人掉落、配方产物 / 副产或任务奖励中获得。
- `craft_item` 目标必须来自配方产物或副产。
- `defeat_enemy` 目标必须有敌人定义，并在旧任务 schema 中具备可生成来源。

这些检查只覆盖旧任务 schema 明确表达的来源关系，不推断复杂解锁时序；后续若引入正式关卡编辑器、动态刷怪表或掉落表，再扩展对应数据约束。

早期候选目标类型：

- 前往地点。
- 采集资源。
- 采样对象。
- 击败敌人。
- 建造或启用设备。
- 制造物品。
- 使用物品。
- 解锁区域。
- 返回基地。

任务进度属于存档，任务定义属于静态数据。

## 本地化数据

所有玩家可见文本都应使用本地化键。

示例：

```text
item.crystal_ore.name
item.crystal_ore.desc
quest.restore_outpost.name
quest.restore_outpost.desc
ui.error.need_foundation
```

原则：

- 静态数据引用文本键。
- 中文文本放在本地化文件。
- UI 不直接硬编码正式文案。

<a id="首版最小数据集"></a>

## 旧切片数量估算

早期曾按物品、敌人、区域、污染、天气和任务数量估算工作量。正式项目按[当前里程碑](../planning/current.md#第一里程碑)复核具体玩家路径、状态变化与保存继续，不沿用旧清单的最低数量。

## 与存档模型的关系

旧方案中的静态数据与[存档模型](save-data-model.md)的关系如下。

- 存档引用静态定义 ID。
- 存档保存实例 ID、数量、位置、状态和进度。
- 静态数据不保存玩家进度。
- 静态数据可以被 Wiki 和官方工具读取。
- 修改静态 ID 时必须提供迁移或别名。

<a id="当前阶段结论"></a>

## 复用边界

可保留 ID 稳定、定义与实例分离、公开数据可复用等原则。新增正式内容时从[正式工程的数据来源](static-data-schema.md#正式工程的数据来源)选择对应模型和验证入口。
