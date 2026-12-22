---
maintenance: frozen
---

# Static Data Schema - 基础约定

返回：[Static Data Schema](static-data-schema.md)

## 文档目的

本页保留早期 `client/` 原型的数据表设计。正式项目的文件、验证和供给边界见[正式工程的数据来源](static-data-schema.md#正式工程的数据来源)。以下通用原则可继续使用，具体文件格式、前缀和字段仅作旧方案参考。

## 总原则

- 静态定义表达稳定规则。世界存档记录玩家改变的实例状态，读回时按对应版本校验。
- UI 从规则和模型读取结果，不根据显示文案反推库存、配方或任务完成。
- 定义 ID 与显示名分离，已有存档使用的 ID 保持稳定。变更前明确兼容策略。
- Wiki 与工具可复用适用版本的公开数据，内部和剧透内容另行区分。

## 数据格式建议

旧方案考察过以下可读文本格式。

可选方案：

- `JSON`：通用、容易调试，适合早期。
- `TOML` 或 `YAML`：更适合手写，但 Godot 支持需要额外处理。
- Godot `Resource`：编辑器集成更好，但与外部工具共享需要额外导出。

旧原型建议：

- 先使用 `JSON` 或 Godot 原生可稳定读写的资源格式。
- 静态数据放在统一目录中。
- 每类数据一个文件或一个目录。
- 不把开发者注释依赖为运行时字段。
- 不把中文显示名当作 ID。

早期候选目录（不表示文件均已落地）：

```text
client/
  data/
    items.json
    fluids.json
    recipes.json
    buildings.json
    equipment.json
    enemies.json
    regions.json
    map_objects.json
    pollution_types.json
    weather_types.json
    quests.json
    localization/
      zh_cn.json
```

后续如果数据量变大，可以改成每类一个目录。

## ID 命名规则

静态定义 ID 必须稳定、英文、可读、可分类。

下列前缀只用于说明旧命名方案。正式数据已有 `metal_plate`、`seal` 等 ID，不据此重命名。

```text
category.name_variant
```

示例：

- `item.crystal_ore`
- `item.basic_alloy_plate`
- `fluid.polluted_slurry`
- `recipe.basic_filter_module`
- `building.basic_reactor`
- `building.foundation_t1`
- `equipment.filter_module_t1`
- `consumable.antitoxin_vial_t1`
- `enemy.polluted_larva`
- `region.crystal_vein_field`
- `map_object.fragile_crystal_cluster`
- `pollution.yellow_residue`
- `weather.acid_mist`
- `quest.restore_outpost`

禁止：

- 使用显示名作为 ID。
- 使用中文 ID。
- 使用自增数字作为定义 ID。
- 为了文案改名而改 ID。
- 在存档发布后随意删除旧 ID。

## 通用字段

早期表结构建议字段：

```text
id
display_name_key
description_key
category
tags
icon
public_level
```

字段说明：

- `id`：稳定定义 ID。
- `display_name_key`：本地化显示名键。
- `description_key`：本地化描述键。
- `category`：主分类。
- `tags`：可搜索标签。
- `icon`：图标资源引用。
- `public_level`：公开等级，例如 `public`、`spoiler`、`internal`。

`public_level` 用于未来玩家 Wiki 和官方工具，避免提前公开主线或隐藏机制。
