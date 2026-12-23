---
maintenance: living
---

# 六大能力与子专题地图

[产品路线图](../planning/roadmap.md)说明各阶段要验证什么，[当前计划](../planning/current.md)决定先做什么。本页维护正式 `game/` 的能力归属与依赖，表中的链接指向行为、失败恢复与验收标准。实测结果按候选查[周志](../devlogs/README.md)。

## 阶段包与归属

[灰盒首程](factory-first-journey-guidance-v1.md#正式项目灰盒首程)由**生产物流**牵头，其他五条能力协同。[单核心开局](factory-first-journey-core-start-v1.md#batches)是同一首程的开局设计。每条能力拥有自己的规则，跨能力阶段包只负责联合顺序与停止位置。

| 玩家路径 | 牵头与协同 | 联合判定 |
| --- | --- | --- |
| 默认单核心 v6 第一、二批 | 生产物流牵头，能源负责复电与配电，交互和视觉保证能操作，存档负责恢复 | [修复](factory-first-journey-core-start-v1.md#repair)与[首矿](factory-first-journey-core-start-v1.md#first-ore)各有独立复核点 |
| 第三批 A / B / C | A、C 由生产物流牵头，B 由世界与存档牵头 | [A 回板](factory-first-journey-core-start-v1.md#batch-3a)是分段复核点。首板在途时也可走 [B 送载体并交接到 v5](factory-first-journey-core-start-v1.md#batch-3b)。[C 扩建与继续](factory-first-journey-core-start-v1.md#batch-3c)按实收板材备料 |
| 扩建 v5 与预置旧档 | 生产物流牵头，能源、交互、存档、视觉协同 | [五步主线](factory-first-journey-guidance-v1.md#玩家路径和完成依据)按第二炉、交板和并网事实完成。单核心交接后进入第 2 步，预置旧档保留原进度 |
| 可选探索 | 科技成长与探索牵头，消耗与产出由生产物流结算，能源、交互、存档协同 | 领板与核心改装分两次确认，已完成的主线不回退 |

<a id="production"></a>

## 生产物流

玩家要能说明第一台设备从何而来、物料沿哪条线路到达、扩建带来了什么变化。生产模型持有材料、构件、端口、在制品与交付事实。

| 子专题与合同 | 依赖与判据 |
| --- | --- |
| [采集、随身合成与封存机架](factory-first-journey-core-start-v1.md#materials) | 交互提交已确认动作。按材料与机架守恒核对维修、装配、待放置和实体，失败不得重复扣料 |
| [矿床落位与首矿](factory-first-journey-core-start-v1.md#first-ore) | 依赖实际供电和启动，出口须有实矿。未接主炉时积料是预期 |
| [回程选路](factory-first-journey-guidance-v1.md#主动接通核心北侧收料带)与[构件包回库](factory-first-journey-guidance-v1.md#分批搬运如何继续) | 交互负责预览和取退，生产按已铺带、真实投料和库存结算。加工完成与送达分开 |
| [北线扩建](factory-first-journey-guidance-v1.md#玩家路径和完成依据) | 依赖构件、合法落位与能源。北仓收过板的事实与当前库存分开，取消或重复确认不复制设备 |

后续经营问题见 [M2](../planning/roadmap.md#m2)，关注回压、布局取舍和可观察的产能改善。

<a id="energy"></a>

## 能源

玩家要能判断设备是否有电、为什么停机、怎样恢复。能源模型负责容量、供需、电网连接、供燃与停机结果。

| 子专题与合同 | 依赖与判据 |
| --- | --- |
| [核心修复与起步电网](factory-first-journey-core-start-v1.md#repair) | 维修实际支付后恢复容量。电网和设备反馈一致，不能用送载体代替维修 |
| [配电和矿床供电](factory-first-journey-core-start-v1.md#first-ore) | 装配属于生产。配电确认、断电停产、恢复供电后的实际产出分别检查 |
| [独立发电与联络并网](factory-first-journey-guidance-v1.md#玩家路径和完成依据) | 与[燃料存读](../../game/scripts/save/README.md#首程供给)共同校验。允许先并网恢复供电，主线仍须交板 |

后续再评燃料选择、储能和调度。旧 D2 测控合同不构成正式前置。

<a id="progression"></a>

## 科技成长与探索

玩家用自产物开拓现场，把新资源带回生产。研究和探索规则决定解锁前提与回报资格，实际支出由生产账核对。

| 子专题与合同 | 依赖与判据 |
| --- | --- |
| [北仓领板与样本工艺](factory-first-journey-guidance-v1.md#并网后的可选样本工艺) | 接带档主线完成后，北仓实存至少两块板且背包为空时，可近身确认领取两块，仅限一次。核对研究付款、两处晶矿、断供恢复和催化剂实收入仓 |
| [核心改装与外矿道](factory-first-journey-guidance-v1.md#用催化剂打通外矿道) | 确认改装后，用自产催化剂制作四份解壳剂开路。区分开路、采富晶、加工待取和三份回报实收入包 |

[M3](../planning/roadmap.md#m3)再验证回报是否改变后续经营选择。一次领取不证明持续用途。

<a id="interaction"></a>

## 设备交互

玩家应能辨认操作对象、做出选择并从错误中恢复。界面读取权威状态，临时拖动和预览不入档。

| 子专题与合同 | 依赖与判据 |
| --- | --- |
| [近身采集与维修](factory-first-journey-core-start-v1.md#画面与操作)、[随身合成和装配](factory-first-journey-core-start-v1.md#portable-review) | 背包和核心共用起步机架，配电与落位须到场。核对距离、数量、缺料、取消、失焦与重复输入 |
| [设备面板与背包](factory-first-journey-guidance-v1.md#inventory-transfer) | 生产模型决定实际可取、可退和可投数量。分次投料与失焦恢复分别核对[自动输入和真人路径](../../game/tests/README.md#inventory) |
| [引导、施工与端口反馈](factory-first-journey-guidance-v1.md#full-review-followup) | 目标按[生产事实](../architecture/formal-game-runtime-v1.md#facts)派生。玩家可看懂下一步与失败原因，不按按钮次数判完成 |

[M4](../planning/roadmap.md#m4)再检验玩家能否从引导转向自主规划。

<a id="world-save"></a>

## 世界与存档

同一世界重进后，已交付的物料、在制品与可用操作必须能对上。世界身份、编解码、写盘事务和恢复由本能力负责。

| 子专题与合同 | 依赖与判据 |
| --- | --- |
| [正式 schema v1 与供给](../architecture/formal-game-runtime-v1.md#save-contract) | 以 [supply_id](../../game/scripts/save/README.md#首程供给)选择规则。校验模型事实、主备档和损坏恢复。旧 Demo 同号格式不互读 |
| [单核心开局与同世界交接](factory-first-journey-core-start-v1.md#save) | 先验证 v6 账，再验证送载体后的 v5 候选。任一步失败保持原世界和供给，禁止自动迁移旧档 |
| [跨进程继续](../planning/formal-project-reset-v1.md#首程试玩与续档) | 各自核对装配、备料、扩建前和完成后指定节点，读档不重扣、不重发、不跳步 |

联机属于[长期前置设计](../architecture/multiplayer-and-save-architecture.md)。存档演进随玩法验证，目标平台兼容在 [M6](../planning/roadmap.md#m6)集中复核。

<a id="visual-delivery"></a>

## 视觉与交付验证

玩家需要看得清且能完成操作。镜头、遮挡、视觉规范和跨能力验收由本能力组织，玩法完成条件仍由各合同定义。

| 子专题与合同 | 依赖与判据 |
| --- | --- |
| [C2 镜头和灰盒视线](factory-first-journey-guidance-v1.md#灰盒设备与物流视线) | 端口取自真实设备。分别检查角色、带尾、方向、预览与面板在宽窄窗口的遮挡 |
| [正式美术规范](../design/formal-art-bible-v1.md)与[小样计划](../design/formal-art-proof-plan-v1.md#排期与授权点) | 小样、基地与 UI、探索、两屏联评分开。灰盒和旧 R1 不代替正式资产评审 |
| [正式 Boot 与隔离试玩](../../game/tests/README.md) | 按[当次授权](../process/agent-collaboration.md#godot-启动授权)分列模型、跨进程、窗口、人工路径与目标机证据。按[当前矩阵](../planning/current.md#第一里程碑)收口 |

[M5](../planning/roadmap.md#m5)复核产品品质，[M6](../planning/roadmap.md#m6)检查目标环境与交付。

## 新子专题如何接入

先确定玩家价值、主归属、协同与非目标。合同写清输入、输出、依赖、交互反馈、正常和失败恢复路径、存档、实施停点及可验证判据。能用稳定章节说明的继续用原合同。按[规划层级](../process/agent-collaboration.md#planning-hierarchy)维护进度和证据。

[旧专题索引](README.md#legacy)保留历史 ID、工程范围与各自验证记录，历史授权不延续。
