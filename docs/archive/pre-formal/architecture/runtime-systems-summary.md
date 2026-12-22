---
maintenance: frozen
---

# Runtime Systems Overview - 运行时系统总览

> [历史归档](README.md) · 仅供回查。当时的排期、验收与授权不沿用。现行范围见[当前计划](../../../planning/current.md)。

返回：[Runtime Systems Overview](../../../architecture/runtime-systems-overview.md)

> 本文仅记录冻结的旧 `GameRoot + VerticalSliceMap` 纵切。“当前”均指该原型。旧二维 `Boot → SliceWorld` 与 schema 10 见[二维切片](slice-runtime-systems.md)。正式 `game/` 的同名世界场景、生产模型与存档见[正式运行时](../../../architecture/formal-game-runtime-v1.md#runtime)。

## 目的

这份文档说明冻结旧纵切运行时的实际系统分工、主数据流和几个关键硬边界。

它回答的是：

- 游戏启动后由谁组装系统。
- 世界状态、角色状态、任务状态和静态数据分别由谁持有。
- 交互、战斗、加工、建造、任务推进和存档是怎么串起来的。
- 哪些部分已经相对清晰，哪些部分仍是为了原型推进保留的硬编码。

它不是最终架构承诺；它描述的是 **仓库中冻结保留、仍受回归保护的旧纵切结构**。

## 直接真相源

本文主要对应这些文件：

- `client/scripts/game/game_root.gd`
- `client/scripts/core/data_registry.gd`
- `client/scripts/state/*.gd`
- `client/scripts/map/vertical_slice_map.gd`
- `client/scripts/systems/*.gd`
- `client/scripts/quests/*.gd`
- `client/scripts/ui/*.gd`
- `client/scripts/save/*.gd`

## 当前系统总览

### 1. 组装入口：`GameRoot`

`GameRoot` 是当前运行时的主编排器。

它在 `_ready()` 中完成：

- 创建默认 `WorldState` 和 `CharacterState`
- 初始化 `SaveService`
- 创建 `ProcessingSystem`、`BuildSystem`、`QuestRuntime`
- 创建交互提示和 HUD presenter
- 配置 `VerticalSliceMap`
- 绑定玩家输入、HUD 按钮、区域变化和交互信号

它在 `_process()` 中持续做：

- 推进设备加工进度
- 补做任务恢复 / 对账
- 刷新敌人阶段生成
- 刷新交互上下文
- 同步角色位置、相机和 HUD

当前判断：

- `GameRoot` 已不再承担所有业务细节。
- 但它仍然是运行时“总调度台”，很多流程还是通过它串接多个子系统。

### 2. 静态数据层：`DataRegistry`

`DataRegistry` 负责装载：

- `client/data/*.json`
- `client/data/localization/zh_cn.json`

当前职责：

- 读取并缓存所有表
- 建立 `definitions_by_id`
- 提供 `get_definition()`、`get_table()`、`get_text()`

它不负责：

- 跨表复杂约束
- 解锁逻辑
- 存档兼容

这些工作现在分别落在检查脚本、任务系统和存档校验器里。

### 3. 运行时状态层：`WorldState` / `CharacterState` / `InventoryState` / `QuestState`

#### `WorldState`

持有世界级运行态：

- 当前区域
- 已解锁区域
- 当前天气
- 区域污染值
- 地图对象状态
- 敌人状态
- 基地结构状态
- `QuestState`

#### `CharacterState`

持有角色级运行态：

- 生命 / 防护
- 当前区域
- 位置
- 装备
- 快捷栏
- 背包库存

#### `InventoryState`

持有：

- `items`
- `fluids`
- `capacity_slots`

#### `QuestState`

持有：

- `active_quest_ids`
- `completed_quest_ids`
- `objective_progress`
- `unlocked_effects`

当前边界是清楚的：

- 静态定义不进这些状态对象。
- 状态对象主要是可保存数据容器，不直接驱动 UI。

### 4. 场景与世界表示层：`VerticalSliceMap`

`VerticalSliceMap` 是当前第一切片地图运行时的主要表现载体。

它负责：

- 管理玩家、交互物、敌人实例
- 查找最近可交互对象和最近攻击目标
- 固定坐标阈值下的区域切换
- 区域挡门和回退
- 特殊 inspect 对象逻辑
- 敌人阶段生成开关
- 加载 / 应用运行时对象状态
- 把交互对象完成态刷新委托给 `InteractableVisualRefresher`

当前重要事实：

- 区域划分是坐标阈值硬编码，不是完全数据驱动。
- 多个关键门禁逻辑直接写在 `VerticalSliceMap.try_interact()` 和 `_inspect_*()` 分支里。
- 第一切片实例 ID 约定也由这里的节点命名方式间接决定。
- 已采集、已部署、已稳定和已校准对象的视觉刷新不再继续堆在地图主脚本里，后续新增完成态应优先扩展刷新器或数据约定。

### 5. 玩法规则层：`GatherSystem` / `ProcessingSystem` / `BuildSystem`

#### `GatherSystem`

负责：

- 采集
- 采样
- 清理地块
- 调用加工和建造子系统
- 工具能力校验
- 污染压力扣防护
- 少量任务阶段交互门槛

#### `ProcessingSystem`

负责：

- 配方可用性判定
- 原料消耗
- 启动加工
- 推进加工进度
- 产物 / 副产发放
- 当前任务推荐配方
- 加工完成后的下一步提示

#### `BuildSystem`

负责：

- 建造成本校验
- 当前原型的建造前置校验
- 标记建造点完成
- 生成基地结构运行态

#### `FieldOutfittingRuntime` / `CharacterKitRuntime`

`FieldOutfittingRuntime` 负责出发整备台相关状态判断和倍率口径，包括基础过滤模块装配、模块校准、核心归档维护、后勤维护、防护响应和工具打击校准。它只判断和写入整备台 / 装备相关状态，不直接刷新 HUD。

`CharacterKitRuntime` 负责当前角色工具动作 `C 战术扫描`：检查基础多用工具和出发整备台前置，标记敌人或污染采集点，提供下一次反击 / 采集承压倍率和反馈文案。

`EnemyCounterattackRuntime` 和 `GatherSystem` 负责消费这些状态：敌人反击会读取战术扫描、防护响应、工具打击校准、过滤模块维护、抗污染药剂和核心稳压缓冲包；污染采集会读取战术扫描和过滤模块维护。

当前边界：

- 三个系统已经比早期原型清楚。
- 但仍有部分内容推进相关的硬编码，例如特定任务阶段配方推荐、污染过滤器前置条件等。

### 6. 任务推进层：`QuestRuntime` 与规则对象

当前任务系统拆成了：

- `QuestEventRules`
- `QuestProgressRules`
- `QuestCompletionRules`
- `QuestCompletionApplier`
- `QuestRuntime`

分工：

- `QuestEventRules`：把交互、区域进入、击败敌人等事件映射为目标更新。
- `QuestProgressRules`：写入或累加目标进度。
- `QuestCompletionRules`：判断目标是否满足、任务是否完成。
- `QuestCompletionApplier`：把完成结果真正应用到世界和角色状态。
- `QuestRuntime`：总入口，串起上述几层，并处理少量旧进度恢复。

当前任务推进不是写在 HUD 里，也不是写在某个单个交互脚本里，这一点已经比较稳。

### 7. UI 层：`PrototypeHud` + presenters

当前 HUD 结构是：

- `PrototypeHud`：控件引用、面板显隐、Label 赋值、计时
- `HudDebugPanelPresenter`
- `HudDevicePanelPresenter`
- `HudFeedbackPresenter`
- `HudHintPresenter`
- `HudLogPresenter`
- `HudMapPresenter`
- `HudStatusPresenter`
- `InteractionPromptFormatter`

当前意义：

- 文本拼装和展示规则已经从 HUD 主脚本里拆出不少。
- 通用交互提示、设备加工提示和建造 / 清障阻塞提示由 `InteractionPromptFormatter` 统一组织；建造状态里的下一步建议来自 `BuildSystem`，加工缺料的下一步建议来自 `ProcessingSystem` 状态。
- 出发整备、工业主干、核心场景、Demo 主线完成、非核心场景身份、功能 / 过渡路线、资源链状态和功能场景玩法读法分别由窄职责 formatter 组织；HUD presenter 只消费这些结果。
- 当前新增的 `FunctionalTransitionRouteSupportFormatter`、`NonCoreSceneIdentityFormatter`、`DemoResourceChainStateFormatter` 和 `FunctionalSceneGameplayFormatter` 分别覆盖路线职责、场景身份、资源链位置和现场对象阶段，后续同类读法应继续优先拆成 formatter，而不是回到 HUD 主脚本堆文本。
- 污染过滤器完成抗污染药剂后的读法应由 `ProcessingSystem`、`InteractionPromptFormatter` 和 `HudStatusPresenter` 保持一致：处理药剂、带药剂回污染边界、清理受扰敌人 / 门前压力点。
- 交互反馈读法已有独立检查脚本覆盖，后续补 UI 文案时应优先扩检查脚本，不把断言继续堆回超长垂直切片主检查。
- 但还没有进入完整 UI 框架或更通用的视图模型体系。

### 8. 存档层：`SaveService` + `SaveContentValidator`

#### `SaveService`

负责：

- 槽位路径
- 主档读写
- 最近 3 份备份轮转
- 默认槽位与旧原型路径兼容迁移
- 槽位摘要

#### `SaveContentValidator`

负责：

- 世界块 / 角色块内容一致性
- 运行时实例来源白名单
- 区域 / 配方 / 任务链来源合法性
- 建筑运行时状态合法性
- 任务目标进度和已完成任务一致性

当前存档系统不是“尽量读就算了”，而是明显偏严格校验。`demo_save_state_contract_check.gd` 已把 Demo 主路径的世界、角色、库存、建筑、任务、区域、敌人、整备状态和资源链状态纳入保存读取契约复验。

这保证了原型闭环不会靠坏档继续积累，但也意味着新增固定内容时必须同步更新来源表。
