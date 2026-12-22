---
maintenance: frozen
---

# Static Data Schema - 物品与配方

返回：[Static Data Schema](static-data-schema.md)

> 本页保留旧 `client/` 原型及候选字段。正式产线的配方、功率、端口和装配成本查[工厂规则](../../game/data/factory/expansion_rules.gd)，适用范围见[正式数据入口](static-data-schema.md#正式工程的数据来源)。

## 物品数据

用于固体资源、材料、部件、任务物品和制造产物。

建议字段：

```text
id
display_name_key
description_key
category
tags
stack_size
mass
rarity
source_refs
used_by_refs
public_level
```

旧原型的物品设想：

- 晶体矿物。
- 基础零件。
- 污染沉积物。
- 异常样本。
- 基础过滤模块材料。
- 地基材料。

规则：

- 物品定义不保存数量。
- 数量只存在于库存和存档中。
- 来源和用途可以先作为引用列表，后续由工具自动反查。

## 流体数据

用于污染液、溶剂、燃料、冷却剂和反应介质。

建议字段：

```text
id
display_name_key
description_key
category
tags
storage_unit
default_color
hazard_type
public_level
```

可选扩展：

- 温度范围。
- 压力范围。
- 腐蚀性。
- 毒性。
- 稳定性。
- 挥发性。

旧方案最初考虑只使用数量和污染属性，但字段设计应允许后续扩展。

## 配方数据

配方是连接基地与外勤的核心。

建议字段：

```text
id
display_name_key
description_key
category
required_building_id
inputs
outputs
byproducts
duration
energy_cost
pollution_delta
unlock_conditions
public_level
```

`inputs`、`outputs`、`byproducts` 应引用物品或流体 ID。

旧任务表的 `unlock_conditions` 用于说明配方由哪些任务解锁，并必须与任务定义中的 `unlock_effects` 保持一致；`scripts/check-client-data.ps1` 会校验这种对应关系，避免配方显示条件、任务奖励和运行时解锁来源分叉。

旧原型的候选配方：

- 晶体矿物加工。
- 污染沉积物处理。
- 基础过滤模块制造。
- 抗性药剂或净化剂制造。
- 基础地板 / 地基制造。

规则：

- 配方不要写死在设备脚本中。
- 设备只声明可执行哪些配方类型或配方 ID。
- 任务解锁只改变配方是否可用，不改变配方定义本身。
