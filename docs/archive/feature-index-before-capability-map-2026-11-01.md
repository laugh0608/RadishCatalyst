# 能力地图整理前的功能索引快照

2026-11-01 按规划结构整理保留。下文是原入口中的日期化状态和历史导航，不作为当前方向、任务顺位或新的授权；现行入口见[能力专题地图](../features/README.md)。旧二维像素路线、旧 Demo 和对应“当前 / 最新”均按原批次理解，不能覆盖现行 Godot 3D 方向。

---

# Feature Development Docs

更新时间：2026-11-01

## 用途

本目录存放玩家功能目标文档。阶段入口定主线，具体范围、路径和验收放在这里。

当开发同时影响玩法、场景、HUD、任务、存档、运行时状态或自动检查时，先建或更新专题。

## 使用规则

- `docs/planning/current.md` 只保留当前阶段、当前活跃专题、阶段边界和退出条件。
- `docs/planning/daily-start.md` 只保留日常推进入口和读取顺序。
- `docs/devlogs/` 只记录已经发生的推进、决策、验证和风险，不作为具体功能范围的真相源。
- 专题文档必须说明玩家价值、范围、不做项、路径、状态 / 存档 / HUD / 检查和验收。
- 不为文案调整、局部修错或一次性讨论创建专题；专题应对应玩家可感知功能目标或阶段开发包。
- 活跃专题接近 220 行时，优先拆成总览与子专题，或把历史过程移入周志 / 参考 / 归档。

## 专题层级

- 阶段级专题说明能力域方向、冻结边界和跨包验收。
- 可执行细专题用于定义一个基建设备、装备 / 模块、功能玩法、场景压力或工程边界包，是每日代码开发的直接范围来源。
- 细专题应由阶段入口链接。

## 当前状态

**当前主线：[统一 Demo 与第一轮成长](pre-formal/features/factory-demo-integration-v1.md)。** 四类玩法合同仍为设计；[R1-A 镜头样板](pre-formal/features/factory-camera-and-representative-scene-v1.md)已获萝卜SAMA选择 C2 / 21 格 / 跟随，后续按此审阅新核心与材质。原 E1 / E2 / V8 保留旧规则与待验，顺位见 [Current Plan](../planning/current.md)。

[E1 合同](pre-formal/features/factory-production-expansion-e1.md)与[布局比较](pre-formal/reference/factory-production-expansion-e1-layout.md)已实现并通过定向验证，待试玩。

[分流 / 汇合](pre-formal/features/factory-conveyor-routing-v1.md)与[准入口](pre-formal/features/factory-item-admission-v1.md)已实现；[C 组合](pre-formal/features/factory-conveyor-combination-v1.md)已完成精确布局、自然两次开路 / 独立恢复、六故障分支及原图工程复核；隔离亲测已接续，附件原位替换及带货距离限制整改已获用户复测无明显问题反馈；其余 D4 体验范围仍保留。见 [W42](../devlogs/2026-W42.md)。

[设备交互](pre-formal/features/factory-device-interaction-v1.md)已实现主动拾样、角色近身 F / Tab、物品格与模型预览；工程证据见专题及 [W41](../devlogs/2026-W41.md)，体验反馈待验。

[低投入交互样板](pre-formal/features/factory-refinement-demo-v1.md)的圆润机械 / 化工方向已初步认可。[范围供电与拾取](pre-formal/features/factory-range-power-and-pickup-v1.md)及[首程引导](../features/factory-first-journey-guidance-v1.md)已有工程证据；最新手动拾样以设备专题为准。附件历史顺位见[附件日程](pre-formal/planning/factory-conveyor-accessories-roadmap.md)，当前开发主线以内容扩展为准。

联合包[发现生产](pre-formal/features/factory-discovery-and-production-v1.md)、[统计](pre-formal/features/factory-production-statistics-v1.md)与[电力](pre-formal/features/factory-power-and-grid-v1.md)已完成 D3 工程退出；开发机 D4-P / S 完成，其余体验、Windows / 目标硬件及保留项继续登记，详见[D4 记录](pre-formal/planning/factory-d3-exit-and-d4-validation.md)。三专题作为新内容的基础能力接续。

[Factory Foundation And Persistence V1](pre-formal/features/factory-foundation-and-persistence-v1.md) 的 P1–P3 开发机交付已收口：四档长测与剩余界面证据齐备，萝卜SAMA亲测反馈无明显问题；Windows / 目标硬件仍待验。现行实现边界见该专题及[工厂状态与存档合同](pre-formal/architecture/factory-world-state-and-save-v1.md)。[Godot Demo](pre-formal/features/godot-first-production-line-demo-v1.md)、[Web 产线](pre-formal/features/web-first-production-line-v1.md) 和既有 [Factory Building Experience Validation V1](pre-formal/features/factory-building-experience-validation-v1.md) 保留为参照；产品方向以 [Production-Centered Direction](../product/production-centered-direction.md) 为准。

原[试玩反馈整改 V1](pre-formal/features/slice-playtest-remediation-v1.md)与 S0 暂缓，陌生玩家盲测继续冻结；既有整改成果和历史证据保留。

旧切片功能基线：[Slice First Playable Journey V1](pre-formal/features/slice-first-playable-journey-v1.md)。旧自动与人工证据继续承担对应回归，不代表当前体验验收。

最新收口子专题：[Slice Visual Hierarchy And Color Separation V1](pre-formal/features/slice-visual-hierarchy-and-color-separation-v1.md) 与 [Slice Game UI Visual Finalization V1](pre-formal/features/slice-game-ui-visual-finalization-v1.md)——世界设备、HUD、制造 / 背包、设备、核心与系统界面均已完成正式入口和人工定稿。

旧切片整改包 0—4 的状态、存读与 UI 证据见[统一状态反馈专题](pre-formal/features/slice-hud-and-device-feedback-v1.md)，保留为旧二维基线。

最新人工通过子专题：[Slice Category Inventory And Powered Storage V1](pre-formal/features/slice-category-inventory-and-powered-storage-v1.md) 与 [Slice World Device Family Integration V1](pre-formal/features/slice-world-device-family-integration-v1.md)——联合 schema 8、设备家族、实体物流、真实二值供电线和双档迁移闸门已收口；[Slice Unified Device Operation Panels V1](pre-formal/features/slice-unified-device-operation-panels-v1.md) 核心仓库包 2 的视觉与行为也已随 UI 定稿收口。

已收口专题：

- [Slice First Journey Guidance And Exploration Map V1](pre-formal/features/slice-first-journey-guidance-and-exploration-map-v1.md)——五阶段引导、混合迷雾与 schema 9（2026-08-15 收口）。
- [Slice Damaged Core Visual Family V1](pre-formal/features/slice-damaged-core-visual-family-v1.md)——V5 同族 `144×128px` 破损 / 修复双态（2026-08-15 收口）。
- [Slice Ranged Weapon And Industrial Ammunition V1](pre-formal/features/slice-ranged-weapon-and-industrial-ammunition-v1.md)——步枪 / 电池工业财产、远射、输入互斥与三格战斗 HUD（2026-08-15 收口）。
- [Slice Base First Screen Integration V1](pre-formal/features/slice-base-first-screen-integration-v1.md)——归一管线、基地首屏、玩家四方向行走（2026-07-16 收口）。
- [Slice Crystal Expedition V1](pre-formal/features/slice-crystal-expedition-v1.md)——晶体远征区、无缝大地图与相机跟随口径定档（2026-07-17 收口）。
- [Slice Minimal Core Loop V1](pre-formal/features/slice-minimal-core-loop-v1.md)——采集晶体 → 回基地 → 修复核心 + 最小 HUD（2026-07-17 收口）。
- [Slice Save Persistence V1](pre-formal/features/slice-save-persistence-v1.md)——独立切片存档服务、载入存档改指切片、自动存档与读档还原（2026-07-18 收口）。
- [Slice Harvest And Build V1](pre-formal/features/slice-harvest-and-build-v1.md)——整备台建造采集器、晶体地放置、自动产出，首条化工链第一步（2026-07-18 收口）。
- [Slice Viewpoint Correction V1](pre-formal/features/slice-viewpoint-correction-v1.md)——投影口径修订为高斜角俯视、全部世界层素材重出换装、画面填充止血、方向性 idle（2026-07-19 收口）。
- [Slice Core Functionalization V1](pre-formal/features/slice-core-functionalization-v1.md)——修复核心后启用 6 格直供电源与中央仓库，schema 3 存读兼容（2026-07-21 收口）。
- [Slice Building Placement And Power Grid V1](pre-formal/features/slice-building-placement-and-power-grid-v1.md)——六类建筑通用放置、扩展供电、schema 4、自举资源与视觉修正包 5（2026-07-25 收口）。
- [Slice Conveyor Logistics V1](pre-formal/features/slice-conveyor-logistics-v1.md)——直线、转角、端点、双 / 三路合流、公平轮询、回压与 schema 5 存读（2026-07-25 收口）。
- [Slice Reactor Automation V1](pre-formal/features/slice-reactor-automation-v1.md)——双端口反应器、催化剂货物、schema 6、自然完整产线、双状态重启与人工确认（2026-07-26 收口）。
- [Slice Recipe Processing V1](pre-formal/features/slice-recipe-processing-v1.md)——L0–L5 空间工厂自动化 arc，总体完成“冒险资源 → 电力 / 物流 / 加工 → 催化剂”（2026-07-26 收口）。
- [Slice Multi-World Save List V1](pre-formal/features/slice-multi-world-save-list-v1.md)——最多 30 个世界、三份备份、损坏隔离、可恢复回收、启动列表与游戏内保存返回（2026-07-26 收口）。
- [Slice First Field Combat And Sample Recovery V1](pre-formal/features/slice-first-field-combat-and-sample-recovery-v1.md)——首次充能、鼠标瞄准战斗、单敌人、撤离、关键样本、基地交付与 schema 7（2026-07-27 收口）。
- [Slice HUD Gameplay Shell V1](pre-formal/features/slice-hud-gameplay-shell-v1.md)——任务舷窗、三物资槽、角色 / 敌人余量条与上下文键帽（2026-07-28 收口）。
- [Slice Graphical Crafting And Inventory V1](pre-formal/features/slice-graphical-crafting-and-inventory-v1.md)——七张配方卡、九个背包格、鼠标制作 / 选中与权威阻塞反馈（2026-07-29 收口）。

背景结论（复盘与证据轮）：

- 美术介质已定为像素 + 2D 俯视网格，机械口径见 [Pixel Art And Grid Standard](../reference/pixel-art-and-grid-standard.md)；介质证据轮 S1 到 S6 全绿。
- 首个交付版结构：单基地 + 单远征区 = 同一张无缝地图上的两个区域（2026-07-16 定档），20 到 40 分钟可玩切片；章程见 [复盘文档](pre-formal/planning/project-purpose-and-solo-ai-development-review.md)。
- 当前先完成第一可玩切片全链串通；立绘对话框与角色八方向动画继续作为后续候选，不抢占全链里程碑证据。

## 历史专题

2026-04 至 2026-07 服务旧 Demo Definition V1（12 区纵切 + 写实资产路线）的约 60 个专题已整体归档至 [docs/archive/features-demo-v1/](features-demo-v1/README.md)，仅作历史证据与设计素材，不再是任何当前规范；其中系统层设计（任务链、存档、资源链、加工、HUD 状态）对应的运行时代码仍保留复用。
