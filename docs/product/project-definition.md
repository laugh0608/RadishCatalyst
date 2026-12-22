---
maintenance: living
---

# Project Definition

## 一句话定义

RadishCatalyst / 异星催化是一款以异星化工生产经营为核心的工业科幻游戏。玩家亲自探索资源、建设工厂，用自产材料和能源扩大生产与行动能力，再把新区域的样本带回基地。

## 核心体验与玩家

目标玩家喜欢亲手搭建自动化产线，愿意从现场现象推断原因。游戏应让没有专业化工或电力知识的玩家也能看懂投入、物流和产出。

- **主动建线。** 设备如何连、物料去哪、为什么停机，玩家能从现场和面板找到线索。
- **改善经营。** 面对产能瓶颈，玩家能选择调整布局、改变供给或扩建，并观察调整的结果。
- **用生产开拓。** 探索提供原料、场地和问题。工业制品解开现场限制，新发现又使下一次生产选择发生变化。

设计取舍见[生产经营方向](production-centered-direction.md)，各能力的责任与验收入口见[六大专题](../features/capability-map.md)。

## 已确认基线

| 维度 | 决定 |
| --- | --- |
| 正式工程 | [`game/`](../../game/README.md) 是唯一产品线。Godot 4.x、GDScript、20 Hz 权威模拟，视图与目标从生产事实派生 |
| 世界与存档 | 离线单机，使用[正式独立存档](../architecture/formal-game-runtime-v1.md#save-contract)。旧二维世界不导入，旧 Demo 存档仅作对照与测试夹具 |
| 画面与交互 | 桌面鼠键，C2 透视跟随，网格建造。正式设备使用导入模型和 Node3D，端口与物流可读性优先。见[视觉方向](visual-and-ui-direction.md) |
| 平台 | Windows 桌面为首发目标，macOS 为开发验证环境，分别记录证据。见[平台目标](../architecture/platform-targets.md) |

## 本阶段验证焦点

[M1 极简核心与灰盒首程](../planning/roadmap.md#m1)以 10–15 分钟为体验目标。观察玩家能否独立完成生产、加工、发电、扩建与并网，保存后还能继续。主线完成依据见[灰盒首程](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)。并网后的样本工艺和外矿道供玩家选择，另记体验。

[单核心开局](../features/factory-first-journey-core-start-v1.md)分批验证从采集、修复到自行装配设备的过程。起步供给、默认入口和里程碑验收结论以[当前计划](../planning/current.md)为准。不得合并不同起步版本的试玩用时。

## 长期边界

固液气工艺、反应条件、分离储运与环境治理可为后续经营提供选择。要先观察玩家为什么主动改善产线，以及探索收益如何改变下一步。具体里程碑见[产品路线图](../planning/roadmap.md)，后续方向需单独确认范围。

[前哨世界观](worldbuilding-premise.md)保留为候选。正式剧情与任务内容尚未定稿。战斗、完整角色成长、多人、交易和多星球均未列入 M1。[玩家知识库与官方工具](player-wiki-and-official-tools.md)沿用独立的产品边界。

[旧整合基线](../archive/pre-formal/planning/demo-consolidation-proposal.md)与[旧 Demo 合同](../archive/pre-formal/features/factory-demo-integration-v1.md)只用于回查前期设计和实测。[正式重置方案](../planning/formal-project-reset-v1.md)规定工程提取及归档顺序。
