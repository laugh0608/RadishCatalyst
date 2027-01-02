---
maintenance: living
---

# 正式项目首程运行时与存档

更新时间：2027-01-02

项目全貌见[项目架构与进度图](architecture-map.html)。本文说明 [`game/`](../../game/README.md) 的灰盒首程。玩家操作与验收见[首程专题](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)，当前进度见[阶段进度图](../planning/current.md#progress)。旧 Demo 的整合 schema 9、工厂 schema 1 和二维切片各自独立。

<a id="runtime"></a>

## 运行时架构图

同一世界只有一份生效模型。交接时先在内存中构造候选，通过整线校验后再替换。实线表示创建、读写或提交操作，虚线表示从模型读取状态。「新游戏」从单核心 v6 开始。「继续」按存档中的 `supply_id` 恢复，跳过布局初始化。

```mermaid
flowchart TB
    Boot["Boot · 菜单"] -->|新游戏| Setup["WorldSetup"]
    Boot -->|建档或继续| Store["Store · 世界身份与存读"]
    Store -->|发布主档或读取同世界主备| Disk["世界目录 · 主档、备份与摘要"]
    Store -->|快照与解码| Codec["FormalCodec"]
    Setup -->|单核心 v6| Core["CoreStartModel"]
    Codec -->|读回首程 v1–v5| Line["FirstRun"]
    Codec -->|单核心 v6| Core
    Codec -->|原预置线| Legacy["IntegratedModel"]
    Line --> Model["世界模型 · 20 Hz"]
    Core --> Model
    Legacy --> Model
    Boot -->|传入模型与 Store| World["FactoryWorld"]
    World -->|F5 或扩建完成| Store
    World -->|推进与近身交互| Model
    World -->|按供给选择| Panel["背包与设备面板"]
    Panel -->|v5 取板、退板、投料| Model
    Panel -->|v6 合成、维修与装配| Model
    Panel -->|v6 确认首次送载体| World
    World -->|请求同世界交接| Handoff["Store.prepare_handoff · 不写盘"]
    Handoff -->|FormalCodec.prepare_handoff| Candidate["校验 v6 → 构造 v5 并开西口"]
    Candidate -->|整线校验通过| Line
    Model -.-> View["灰盒场景与物流"]
    Model -.-> Goals["旅程目标与 HUD"]
```

- [Boot](../../game/scripts/boot/boot.gd) 调用 [WorldSetup](../../game/scripts/world/world_setup.gd) 新建只有停机核心的世界，建档成功后进入场景。「继续」按[世界列表](../../game/scripts/save/README.md#formal-save-v1)的 `saved_at` 字符串倒序选首项，字符串相同按 `world_id` 升序。主档或同世界备份完整解码成功后走 `_start_world()`。所选世界主备均失败时留在菜单并显示原因，不自动改读另一个世界。
- [FactoryWorld](../../game/scripts/world/factory_world.gd) 在场景入树前接收模型和 Store。每帧向 `advance()` 传入至多 0.1 秒，[模型](../../game/scripts/core/model.gd)累积余量，每 0.05 秒推进一步。完成面板、背包、设备面板和施工预览期间生产继续。
- v5 [设备交互](../../game/scripts/world/factory_inventory.gd)在取板、携带、加工三个阶段从旅程读取近身候选，[面板布局](../../game/scripts/world/factory_inventory_view.gd)显示同一模型中的物品。面板打开时屏蔽移动和施工。背包可独立查看。鼠标出窗或失焦只取消拖放，保留面板、当前设备与选量。核心取退与组装机投板统一调用 `move_plates()`，在修改双方库存前复核供给、设备、距离、方向、数量、余量及容量。
- [FirstRun](../../game/scripts/core/first_run_model.gd) 继承 [IntegratedModel](../../game/scripts/core/integrated_model.gd)，复用[工厂规则](../../game/data/factory/)、供电、加工、物流与物料账。起步物资单列在 `starting_items`，不计作采集。化工与外矿道规则操作同一个模型，制剂机沿用反应器的批次与耗电。
- [CoreStartModel](../../game/scripts/core/core_start_model.gd) 继承 FirstRun，按[起步规则](../../game/data/factory/core_start_rules.gd)结算一次性采集、合成和维修。[开局旅程](../../game/scripts/world/core_start_journey.gd)按缺料定位，已采点不再显示。[随身合成与核心面板](../../game/scripts/world/core_start_inventory.gd)复用选量和拖放。维修位接收密封件，同步结算封存库存、研究和电网容量。修复后按 I 再按 Tab 打开[随身装配](../features/factory-first-journey-core-start-v1.md#portable-review)，保留背包的 `device_id = 0`，不会把镜头移向核心。近身按 F 仍进核心页。两个入口共用 `next_frame()` 和 `assemble_frame()`，每次只确认当前一台。
- v6 的装配只生成待放构件。[现场施工预览](../../game/scripts/world/core_start_placement.gd)按站位和进度开放。在核心旁按 B 预览配电，在西北矿床旁按 B 预览采集器。模型按 [FirstRun 的固定点位](../../game/scripts/core/first_run_model.gd)检查六个节点后整组安装，沿用自动电网。西北矿床的放置另行检查距离、矿种、占地、朝向、东侧出口和电力连接。扣除一台构件后机器保持停机，近身按 F 启动。
- 出矿后，[单核心模型](../../game/scripts/core/core_start_model.gd)按实际设备与构件生成施工段。确认矿带时整组安装分流器、北线预留带、北仓与停机发电机。主炉落位后可随身装配组装机。干线铺好后，回程选路和组装机安装顺序可互换。
- 在核心仓库确认[首次送载体](../features/factory-first-journey-core-start-v1.md#batch-3b)时，`Store.prepare_handoff()` 请求编解码器构造独立候选。校验通过后 `FactoryWorld._handoff()` 收起旧面板，取消旧预览，替换模型并调用 `_bind_production()` 重新绑定旅程、施工、背包与设备显示。玩家、镜头、世界实例、Store 和本次统计采样保留。失败则在原页显示原因。此操作不写盘，不轮换备份。
- [保存入口](../../game/scripts/world/factory_world.gd)通过 Boot 传入的 Store 写当前模型。v5 扩建进入 `DONE` 时触发保存，v6 从修复到自产板回库都由玩家按 F5 保存。两条路径都能在面板打开时保存已结算的状态。
- [施工预览](../../game/scripts/world/factory_placement.gd)与[回程选路](../../game/scripts/world/factory_return_preview.gd)检查位置、方向与费用。确认时模型复核条件，成功才扣料。常态设备保持实心，[人物受遮轮廓](../../game/assets/shaders/graybox_sightlines.gdshader)只作用于角色。Alt / ⌥ 或预览期间临时[显示物流与淡化遮挡](../../game/scripts/world/factory_sightlines.gd)。失焦仍清除施工预览和临时物流查看状态。

### 灰盒场景与模型路径

[灰盒视图](../../game/scripts/world/factory_graybox.gd)在布局重建时读取[物流规则](../../game/scripts/core/logistics.gd)的 `ports`、`input_connection` 和 `output_connection`，生成端口方向与连接标识。标识随当前布局恢复，不单独存档。货物位置和核心北侧实际收板反馈按帧更新。

v6 的[开局旅程](../../game/scripts/world/core_start_journey.gd)按未采点位实例化[残骸](../../game/scenes/world/Salvage.tscn)和[树脂](../../game/scenes/world/Resin.tscn)。采集直接改变背包和已采列表，不生成工业采矿量。核心灯色、HUD 和[电网](../../game/scripts/core/power_grid.gd)都依据同一维修状态更新。

灰盒视图直接实例化[制剂机](../../game/scenes/world/SolventReactor.tscn)和[外矿道](../../game/scenes/world/OuterPassage.tscn)。矿道随地形保留，按开路和采集事实更新。制剂机随设备布局重建，批次仍由模型持有。它通过手动投取与玩家交互，不展示反应器的自动端口。

[整合](../../game/data/factory/integrated_rules.gd)、[电网控制](../../game/data/factory/grid_controls_rules.gd)、[储能](../../game/data/factory/grid_storage_rules.gd)和[定时调度](../../game/data/factory/timed_dispatch_rules.gd)规则各保留一个旧 GLB 路径常量。`game/` 没有这些文件，当前视图也未引用这些常量。正式模型接入时按[美术小样计划](../design/formal-art-proof-plan-v1.md#基地屏)核对实际资源路径和端口视线。

<a id="facts"></a>

## 从生产事实恢复进度

[单核心引导](../../game/scripts/world/core_start_journey.gd)按采集、维修和施工进度派生目标。确认首次送载体后接入[扩建引导](../../game/scripts/world/factory_journey.gd)第 2 步备料。预置 v5 档仍按原顺序先送载体再启矿。[化工引导](../../game/scripts/world/catalyst_journey.gd)和[外矿道引导](../../game/scripts/world/passage_journey.gd)沿用主线的完成状态。读档不重放命令，场景也不保存独立的任务游标。

| 界面状态 | 可复核的依据 | 容易误判的情况 |
| --- | --- | --- |
| 单核心开局 `GATHER`、`CRAFT`、`REPAIR` | 未修复时先看背包有没有密封件，再看材料能否合成，否则指向缺料点 | 允许先采后看故障。背包里有可安装的成品且还能合成时优先提示维修 |
| [核心修复](../features/factory-first-journey-core-start-v1.md#repair) | 核心实体已修复，基础容量由 0 恢复到 360 kW | 恢复供电后仍未送载体，不能用 `started()` 指示修复 |
| [采集器装配与落位](../features/factory-first-journey-core-start-v1.md#first-ore) | 待放置看专用构件增量，配电看实际节点，安装看西北矿床的实体 | 预留的两台通用额度不能直接施工，已落位仍需启动 |
| 首矿 | 读取采集器出口缓冲的 `iron_ore` 实存 | 手采残片、确认启动、等待时间都不能代替出矿。未接带时积料不代表断电。接带后用累计产矿量保持施工进度 |
| 自产板回库 | 主炉完工、带上在途、核心实收分别计算。`LINE_READY` 要求已接回程、已装组装机且核心有 `metal_plate` | 查库存和 F5 不触发交接，确认前不能取板 |
| 首次送载体 | 回程与组装机就位，起步账结清。在核心确认后打开西口，按冷却和传送刻度送出 2 份载体 | 可在 `WAIT_PLATE` 或 `LINE_READY` 交接。进入 v5 `PLATES` 后按实收量提示等待或取板，不重复启矿 |
| 主炉回程接通 | 从带格与朝向还原入口和拐点 | 带尾积货仍未送到核心，领板要看核心实存 |
| [分批备料](../features/factory-first-journey-guidance-v1.md#inventory-transfer) | 随身有板可投，尚缺板可补，4 块全投后等待回库 | 两个构件包实际入库才可装配，出口和在途不重复计数 |
| 扩建首程 `DONE` | 第二炉已落地、北仓收过板且电网已接通 | 电芯耗尽可提前并网，仍须交板。[收过板](../../game/scripts/core/first_run_model.gd)由北仓有板或已验证的领板后供给判定，领空后仍保留完成 |
| [催化剂投产](../../game/scripts/core/first_catalyst_line.gd) `RUNNING` | 产线接通且 `delivered > 0`，至少一份实物抵达专仓 | 首批制成或在途还不算入仓。领空专仓后仍已投产 |
| [外矿道回报](../../game/scripts/core/first_passage.gd) `COMPLETE` | 外矿道已开，已取一次富晶，富晶配方完成一批且制剂机输出已取空，背包收到 3 份 | 走到矿点、加工结束或成品待取均未完成。回报不增加专仓累计交付 |

<a id="save-contract"></a>

## 正式存档边界

[FormalCodec](../../game/scripts/save/formal_codec.gd) 校验 `world_kind = factory_formal`、`save_schema_version = 1`、世界 ID、规则、地图和供给。供给后缀标识玩法和恢复规则，编号大小不表示进度。完整标识和读档约束见[供给表](../../game/scripts/save/README.md#首程供给)。

| 入口或操作 | 恢复模型与供给变化 |
| --- | --- |
| 原预置线、已接好回程的首程 v1 | 原预置线恢复为 `IntegratedModel`，扩建首程 v1 恢复为 `FirstRun`。各自保留原布局 |
| 预置或交接后的 v5、旧接带档 v2 | 均使用 `FirstRun`。v5 按量取退投板，v2 整领整投。v5 读档与交接均[逐格校验固定矿路](../../game/scripts/save/README.md#首程供给)，包括北线预留段。主线完成、北仓实存至少两块板且背包为空，近身[成功领板](../../game/scripts/core/first_catalyst_line.gd)才切到 v3 |
| v3 化工线投产后 | [确认核心改装](../../game/scripts/core/first_passage.gd)才切到 v4。供给切换在下次保存成功后写盘 |
| 默认新游戏 v6 | 起步记录只保存已采点和合成总数。沿用背包、构件、实体、电力和产量字段，按[机架与材料守恒](../features/factory-first-journey-core-start-v1.md#materials)核对装配、配电、落位和出矿状态。[建线与回库](../../game/scripts/save/core_line_state.gd)校验分段施工、入口、批次与库存。回库后仍为 v6 |
| [同世界交接](../features/factory-first-journey-core-start-v1.md#save) | 先解码并校验 v6 快照，再去掉已结清的起步记录与维修标志，以原设备和库存构造 v5 候选。开启西口后通过 v5 整线校验才切换。固定矿路含分流器和北线预留段，另核对送载体与回包的连接带。序号到下次保存成功才递增，主档与备份可分别为 v5 和 v6 |
| [M2-A 持续经营交接](../features/factory-m2-operations-loop-v1.md#save) | 已完成 M1 主线的世界（v5 / v3 / v4）在基地核心确认后，经 `Store.prepare_ops_handoff()` 构造 `OperationsModel`（`factory_m2_ops_v1`）内存候选并保留会话统计窗口。解除首程拓扑硬锁，保留自动电网、物料守恒与电芯余时校验；不自动写盘，F5 发布新主档后原 M1 主档留作备份 |

1. 保存角色、实体与带上货物、库存、在制批次、研究、发现、供电、计数和时钟余量。解码按 `statistics_ticks` 还原时间，重建索引和自动电网，再检查人物位置。扩建档还须通过 `check_restored_line()` 与物料守恒检查。
2. 新建时写首档。扩建完成面板的保存按钮和 F5 可再次保存。继续时若已经完成，不因加载重弹面板或自动加序号。可选操作后的进度要另行保存。
3. [Store](../../game/scripts/save/store.gd) 在 `<save_root>/<world_id>/` 写临时档，核对哈希、读回解码、备份旧主档，再更名发布并更新摘要。默认根为 `user://saves`。主档不可读时尝试备份，显示实际恢复序号。恢复后首次成功保存保留可读备份，主档和备份都无效则返回失败。

## 对照与隔离

- 正式运行时不加载 `client/`、`legacy/` 或旧 codec。[旧存档夹具](../../game/tests/legacy_save/README.md)仅供测试。[两处晶矿对照](../../game/tests/README.md#两处晶矿的内核对照)由两工程各自运行和存读，只比较观测值，不互读世界档。
- [正式 Boot 探针与隔离试玩](../../game/tests/README.md)在加入场景树前替换 `save_root`，沿用正式新游戏逻辑。预置 v5 回归通过独立测试档点「继续」进入。试玩计时只在测试侧记录。前台用时、模拟时间和自动输入路线分别解释。
