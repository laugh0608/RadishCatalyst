---
maintenance: frozen
---

# Asset Inventory And Transition V1

盘点基线为 2026-11-01，2026-12-22 补充工程归属。

> 本文保留旧 Demo `client/` 整合前 R0 盘点及后续增量。下文“正式”“当前”指对应时点的旧工程，“共用”仅指当时的消费方。291 项统计不含正式项目 `game/`。新项目按[正式美术规范](../design/formal-art-bible-v1.md)和[小样计划](../design/formal-art-proof-plan-v1.md)独立制作与验收。

本表供追查旧资产的消费方与替换风险，制作链见[来源与导出映射](asset-source-and-export-map.md)。既有记录不授权搬迁、删除、重导出或接入资产。

## 覆盖范围与复算

基于 `2c988d44` 的仓库清单，覆盖全部已跟踪的图像、模型、字体、音频和 Godot `.tres` 资源：**291 项 / 26 资产族**，其中 `client/assets/` 256 项、`client/` 项目图标 / 音频总线 2 项、`assets/` 16 项、`tools/` 对照资源 17 项。`.import`、JSON 清单和说明文件作为配套元数据，未重复计成主资产；音频目录占位不计声音资产。

仓库根运行 `python3 tools/design/audit-asset-inventory.py`，仅使用 Python 标准库。逐文件清单为忽略目录 `tools/runtime-intake/design-references/2026-11-01-asset-inventory/inventory.csv`，完整路径 / 行号 / 哈希 / 清单与本地缓存信息为同目录 `inventory.json`。脚本和本篇可跨机器复用，本地缓存缺失不能被补成“来源完整”。

报告区分客户端字面出现、工具提及、检查提及和文档提及；动态加载记录为**资产族候选引用**。字符串出现不是实际执行证据，未找到字符串也不是可删除证明；不以工具输出替代 Godot 导入、调用路径和窗口验证。

R1-B 首次接入时，旧 Demo 新增 `client/assets/prototypes/base_core_outline/core-outline.glb`、来源清单与导入配置，当时的消费方仅 `prototypes/factory_camera/core_outline.gd`，制作入口见[来源映射](asset-source-and-export-map.md)。此后该轮廓获认可并用于旧 Demo 的 R2 基础整合，详见[R1 样板与 R2 接入](../archive/pre-formal/design/factory-representative-asset-brief-v1.md)。下表保留 R0 原始统计。

## 资产族归类

下表为处置归属，不改变物理路径。保留二维的资产不能因新 Demo 为 3D 而退役；实验 / 历史参考不成为当前画面验收锚点。

| 类别 / 资产族 | 位置 / 数量 | 引用归属与处理 |
| --- | --- | --- |
| 正式 3D 基础 | `client/assets/factory/` 根，14 GLB | `factory/view.gd` 动态加载、`device_preview.gd` 预览；继续用，精细化后按设备逐件替换 |
| 正式电力 / 路由 / 准入口 | `factory/power` 2、`routing` 2、`admission` 1 | 依世界规则加载；当前接口 / 足印仍是替换约束，不随整合自动退役旧电源 |
| 正式扩建 / 能源 | `factory/expansion` 5、`energy` 1 | E1 / E2 设备与矿源，未来核心 / 固定燃烧包按新旧规则分别接续 |
| 正式图标 | `client/assets/icons/factory_*.svg`，17 | 物品格、建造栏与准入口等；形状与物品 ID 绑定，随语义核对后复用 |
| 共用字体 | `client/assets/fonts/`，1 TTF | Theme / 工厂 HUD 等使用；OFL 与上游 revision 已记录，继续共用 |
| 共用 / 切片样式 | `client/assets/themes/`，37 `.tres` | 启动菜单仍用 `slice_ui_system_*`，其余须逐文件看引用；不能按 `slice_` 前缀整体停用 |
| 共用启动 / 工程壳 | `ui/system/` 1 PNG；`client/icon.svg` / `default_bus_layout.tres` 2 | Boot / 工程资源；启动背景有旧世界目标稿的制作依赖，更新界面时单独替换 |
| 保留二维世界 | `sprites/slice` 86 PNG、`tiles/slice` 5 PNG + 2 `.tres` | 正式 Boot 的切片新建 / 继续仍可进入；方向帧、货物和拓扑贴图有动态加载 |
| 保留二维 UI | `portraits/` 1 PNG、`icons/slice_mechanical_part.svg` 1 | 角色 / 物品 UI；不默认用于新 3D 主角或新资源 |
| 旧首屏 | `sprites/demo_first_screen/`，25（10 PNG + 15 SVG） | 旧地图脚本 / 检查引用；旧路线退役审计候选，当前保持原样 |
| 旧晶体工作面 | `sprites/demo_crystal_workface/`，4 SVG | 旧地图 / 检查仍引用；与旧首屏一起审计，当前不删除 |
| 旧呈现重建 | `sprites/demo_presentation_rebuild` 19 PNG、`tiles/demo_presentation_rebuild` 4 PNG | 旧角色 / 地图仍引用，部分角色 / 地板被视觉样板跨用；按依赖分拆判断 |
| 三组像素实验 | `sprites/visual_studies/`，6 + 8 + 12 PNG | industrial / transparent / raised 样板及 Web 对照，非正式 3D 资产；继续保留为实验依据 |
| 三维精细化实验 | `factory/refinement/`，2 GLB | `scripts/prototypes/factory_refinement/view.gd` 明确引用；不替换根目录同名正式反应器 / 配电节点 |
| 独立 Godot 产线对照 | `tools/visual-studies/topdown-3d/production/assets/`，14 GLB | 独立工程固定对照；与正式基础资产相同字节是已知复制，不合并为运行时跨目录依赖 |
| Web 样式实验 | `tools/visual-studies/web-style/assets/`，3 PNG | 本地 server / renderer 路由读取；不引入正式运行时 |
| 概念 / 历史锚点 | [已归档概念图](#历史概念图归档) 8 PNG、`assets/reference/` 根 3 PNG | 旧气质、像素与立绘参考；原 README 的“全项目像素锚点”不适用于当前 3D |
| 二维视觉目标 / 失败证据 | `assets/reference/visual-direction/`，5 PNG | 旧切片目标与防复发证据；`target-world-v01` 另为启动背景制作源，须保留关联 |

## 历史概念图归档

2026-11-26 将 8 张历史概念图移出当前源码签出。原图可从下列固定提交查看，沿用原来的视觉参考用途。

- [明亮前哨站](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-04-25-visual-direction-bright-outpost.png)
- [暗工业风](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-04-25-visual-direction-dark-industrial.png)
- [玩法 HUD](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-04-25-visual-direction-gameplay-hud.png)
- [RPG 探索](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-04-25-visual-direction-rpg-exploration.png)
- [化工基地 HUD](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-05-26-chemical-base-hud-reference.png)
- [轨道电梯生产 HUD](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-05-26-orbital-elevator-production-hud-reference.png)
- [Demo 首屏近景](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-06-25-demo-first-screen-close-reference.png)
- [Demo 首屏宽幅](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-06-25-demo-first-screen-wide-reference.png)

## 引用边界与不能误判的关系

- `project.godot → scenes/boot/Boot.tscn → scripts/boot/boot.gd` 仍包含工厂与二维切片两条正式入口。`_start_slice()` 用 `SLICE_BASE_SCENE`，因此二维资源不是仅供归档。
- 同一 Boot 脚本的 `GAME_ROOT_SCENE / _start_game()` 保留冻结旧入口，注释说明菜单已不再通往它。常量仍存在不证明菜单可达；旧首屏 / GameRoot 候选要先梳理场景、检查与对照工具再退役。
- 正式工厂 `view.gd` 以 `ASSET_ROOT`、构件数组和 world 规则拼出 GLB 路径；设备预览有独立选择分支。替换须覆盖世界与预览，不只搜 `preload()`。
- 切片 `slice_building_catalog.gd` 拼接四向资产，`slice_conveyor.gd` 拼接转弯、合流、source / sink。脚本中缺少完整文件名不代表未用；报告保留候选族与拼接代码行号。
- 视觉样板 / Web server 仍读取旧呈现的角色、地板及像素模块；Theme 还会引用其他 `.tres` 和字体，调用方须追到资源链。

## 本轮核对结果

- 11 份清单：正式 3D 7、独立 Godot 对照 1、像素实验 3。76 条产物 SHA-256 与 35 条源文件 SHA-256 全匹配；含图标与对照副本，因此条数不等于独立文件数。
- 16 组逐字节相同资源：14 组正式 / 对照 GLB、1 组立绘锚点 / 运行立绘、1 组核心 / 设备 StyleBox。副本用途不同，哈希相同不是删除授权。
- 已核对 5 项当前复制来源：立绘，以及切片采集器、储物箱、中继、修复态核心。源图当前均存在且字节匹配；其他来源状态逐项记在报告，不凭老脚本名称宣称当前可重建。
- 字体当前 SHA-256 与其 README 一致，SIL OFL 1.1 文件保留。旧生成图、概念稿的原始输入 / 导出记录完整度不同，来源缺口需逐项补证；本轮不做全项目授权 / 可分发性背书。
- 27 个客户端 GLB 的头部 / JSON 元数据可读取，均无 `images` / `textures` / `normalTexture` 条目；这说明尚没有贴图细节生产链，不能通过提高面数就声称达到参考图质感。它不等于材质不存在，也不是完整 glTF 合规或画面验证。
- 本机 `assets/art-intake/` 180 个可见批次目录，2,102 文件、1,051,269,737 字节；其中混有原图、工具、截图与验证证据，仅盘元数据和已知源输入。`assets/third-party/` 本机只有 README，不能据此推断所有资产历史上都无外部来源。

## 代表场景的选材与缺口

| 对象 | 可复用输入 | 样板前需明确 |
| --- | --- | --- |
| 新唯一核心 | 现有正式 3D GLB 中无对应核心；旧二维核心只可追溯历史 | 需要新模型设计，不能以旧像素图充当新 6×6 核心或把足印候选当定稿 |
| 反应器 / G | 根目录正式反应器、refinement 独立反应器、energy G | 指定一种用于镜头对照；实验模型不直接覆盖正式同名资源 |
| 传送带 | 根目录 7 种 `belt-*.glb` | 保留方向 / 转弯组合、接地高度、接口和货物位置的可读性 |
| 角色 | `engineer.glb` | `Body` / `Limb0..3` 是视图绑定节点；精细角色替换另审比例 / 绑定，不只看外观 |
| 地表 | `yard.glb` 与现行场景组织 | 参考图地表层次 / 光照是新增制作任务；不直接引入旧整景图或外部资产包 |

## 替换与退役计划

| 顺序 | 交付 | 可进入下一步的条件 |
| --- | --- | --- |
| R0 本轮 | 归属 / 引用 / 来源 / 导出映射与机器清单；标注旧覆盖工具、源图缺口、重复文件语义 | 文件覆盖可复算；不改变资产或运行路径；未证来源明确列出 |
| R1 镜头 / 代表场景准备 | 选择一套核心、反应器、带、角色、地表候选；先确认俯角 / 投影 / 取景和正常尺度 | 获样板实施授权后，独立隔离验证；不提前量产全套模型 |
| R2 代表资产规范 | 从 R1 冻结单位 / 原点 / 足印 / 口 / 材质 / 光照 / 细节预算与命名 | 近身、密集产线、正常 / 最小窗口和性能证据可审阅 |
| R3 随功能替换 | 新核心先制；加工设备 / G / 带 / 角色 / 地表按实际功能包逐件替换 | 新旧世界读法与接口分别验证；来源、清单、导入和截图同步；旧功能资产不被无关替换影响 |
| R4 旧路线退役 | 先列完整引用与替代 / 保留入口，再提出搬迁或删除清单 | 旧世界保留策略明确，检查 / 样板 / 制作源均已处理，取得本批独立授权后才动文件 |

R1–R4 是 R0 盘点当时的后续计划。旧首屏可成为“待退役候选”，保留二维仍属保留内容；没有任何资产被本轮标为“已可安全删除”。现有 `.import` / UID、GLB 内部节点、端口与材质子资源也需在未来替换时纳入，不能只改路径。

## 已知缺口与退出判断

1. 部分旧 PNG / 概念图没有版本库内逐文件生产清单；报告保留历史文档、工具候选或未知状态。要重新制作 / 分发时再补实际来源、变换和授权，不能拼一个猜测 lineage。
2. 七月 pack / L3 工具可能覆盖八月同名正式切片；L3-F 当前只输出忽略目录候选，不是现行采集器的发布入口。运行前必须明确目标资产与锁定源，详见来源映射。
3. 首批 14 GLB 有可追源和独立导出器，但导出器写独立样板目录；正式目录发布复制未发现单独的版本库自动入口。未来替换需补明确发布步骤，不能让正式代码读取 `tools/`。
4. 字面未命中、仅检查提及与动态候选均需人工收敛；本报告不计算完整可执行可达性，也未运行 Godot 验证。

本轮退出是盘点可复算、归属与风险可审阅、后续替换顺序明确；不要求把所有历史源缺口伪装成已解决。当时未修改资产与客户端，R1 样板范围与后续接入另有记录。
