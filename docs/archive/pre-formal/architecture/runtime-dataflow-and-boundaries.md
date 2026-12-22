---
maintenance: frozen
---

# Runtime Systems Overview - 数据流与硬边界

> [历史归档](README.md) · 仅供回查。当时的排期、验收与授权不沿用。现行范围见[当前计划](../../../planning/current.md)。

返回：[Runtime Systems Overview](../../../architecture/runtime-systems-overview.md)

> 本文仅记录冻结的旧 `GameRoot + VerticalSliceMap` 纵切。“当前”均指该原型。旧二维 `Boot → SliceWorld` 与 schema 10 见[二维切片](slice-runtime-systems.md)。正式 `game/` 的同名世界场景、生产模型与存档见[正式运行时](../../../architecture/formal-game-runtime-v1.md#runtime)。

## 关键数据流

### 启动流

```text
Boot / 场景进入
-> GameRoot._ready()
-> DataRegistry 已注入
-> 创建默认 WorldState / CharacterState
-> 创建系统与 presenters
-> VerticalSliceMap.setup()
-> 绑定输入和信号
-> 首次刷新 HUD
```

### 每帧流

```text
GameRoot._process()
-> ProcessingSystem.advance_processing()
-> QuestRuntime.reconcile_active_objectives()
-> VerticalSliceMap.refresh_enemy_spawns()
-> VerticalSliceMap.update_current_interactable()
-> VerticalSliceMap.update_region_presence()
-> 角色位置回写 CharacterState
-> 相机同步
-> prompt / HUD 刷新
```

### 交互流

```text
玩家输入
-> VerticalSliceMap 找到当前交互对象
-> GatherSystem / ProcessingSystem / BuildSystem 执行
-> WorldState / CharacterState 变化
-> QuestRuntime 根据事件推进任务
-> 场景身份 / 路线支撑 / 现场玩法 / 资源链 formatter 生成读法
-> HUD feedback / log / prompt 更新
```

### 战斗流

```text
玩家攻击
-> VerticalSliceMap 选最近敌人
-> 敌人掉血
-> EnemyCounterattackRuntime 读取战术扫描、整备台响应、工具校准、补给和污染压力
-> 敌人掉落进背包
-> QuestRuntime 推进 defeat_enemy 目标
-> 生命或防护归零则触发撤离
```

### 工具动作与整备状态流

```text
出发整备台上线 / 基础多用工具装备
-> CharacterKitRuntime 开放 C 战术扫描
-> 敌人或污染采集点写入 tactical_scan_marked
-> 下一次反击或采集消费标记并写回 consumed 状态

出发整备台交互
-> FieldOutfittingRuntime 写入模块校准、核心归档维护、后勤维护、防护响应或工具打击校准
-> DepartureReadinessFormatter / InteractionPromptFormatter 读出状态
-> EnemyCounterattackRuntime / GatherSystem 在下一次外勤中消费或读取收益
```

### 存档流

```text
保存请求
-> SaveService 组装 save_data
-> SaveContentValidator 先校验当前运行态
-> 轮转备份
-> 写主档

读取请求
-> 主档
-> 备份 1/2/3
-> 旧原型迁移
-> WorldState.from_dict() / CharacterState.from_dict()
-> VerticalSliceMap.apply_runtime_state()
```

## 当前明确的硬边界

### 1. 第一切片仍是固定原型地图

表现为：

- 场景实例是固定节点
- 区域划分按坐标阈值
- 存档来源按白名单

这对当前阶段是合理的，但新增内容时不能假设系统已经完全数据驱动。

### 2. 特殊门禁逻辑仍是专门分支

例如：

- 遗迹入口
- 外圈雾幕
- 深段门禁
- 深段锁扣

这些对象虽然在 `map_objects.json` 里有定义，但真实行为还在 `VerticalSliceMap` 的专门函数里。

### 3. 任务相关“舒适性引导”仍含少量任务 ID 硬编码

例如：

- `ProcessingSystem.get_recommended_recipe_id()`
- `ProcessingRecipeHintFormatter.get_completion_next_step()`（`ProcessingSystem._get_completion_next_step()` 仍是兼容入口）
- `QuestRuntime.reconcile_active_objectives()`

这部分不是纯坏事，因为当前阶段重点就是尽快做可玩的闭环；但它们应被明确识别，而不是误以为已经完全通用。

### 4. 出发整备台状态是当前角色成长的主要载体

模块校准、核心归档维护、后勤维护、防护响应、工具打击校准和战术扫描标记都写在既有世界对象、敌人或地图对象状态里。它们不是完整装备栏、长期技能树或独立 loadout；新增同类能力时必须先判断是否仍属于整备台状态，还是需要新的角色状态结构。

### 5. 存档严格依赖固定实例来源

新增固定地图内容后，如果不改：

- `PROTOTYPE_MAP_OBJECT_SOURCES`
- `PROTOTYPE_ENEMY_SOURCES`
- `PROTOTYPE_BASE_STRUCTURE_SOURCES`

很容易出现“能玩，能保存，但读不回来”的问题。

### 6. 读法接线必须随功能一起落地

功能 / 过渡区的场景身份、路线支撑、现场玩法和资源链状态已经由独立 formatter 接入 HUD、地图、对象提示、设备面板和交互结果。新增同类内容时，不能只加静态对象或任务进度；必须同步考虑：

- 对象状态是否写入 `WorldState.map_objects` 或对应运行时状态。
- HUD / 地图 / 对象提示是否能从真实状态读出当前阶段。
- 保存读取契约和专项检查是否覆盖新增状态。

## 当前对扩内容最重要的结论

如果要继续扩第一切片或首小时内容，最关键的不是再加一层抽象，而是守住这条路径：

```text
静态数据
-> 场景实例
-> 运行时规则
-> 任务推进
-> 存档校验
-> HUD / 地图 / 对象 / 设备读法
```

六层里任何一层没跟上，都会在原型阶段很快暴露成断链。

## 相关文档

- [Godot Project Structure](../../../architecture/godot-project-structure.md)
- [Static Data Schema](../../../architecture/static-data-schema.md)
- [Save Data Model](../../../architecture/save-data-model.md)
- [Client Data Dictionary](../reference/client-data-dictionary.md)
- [Content Authoring Guide](../reference/content-authoring-guide.md)
