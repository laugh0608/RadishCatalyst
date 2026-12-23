# RadishCatalyst Formal Project

这是正式项目的 Godot 4.7 工程，唯一产品线。旧 Demo 保留在 `client/` 对照。[工程 Step 2](../docs/planning/formal-project-reset-v1.md#三步迁移) 通过且确认迁移后，才在 Step 3 移入 `legacy/`。

## 运行

包括导入和 headless 在内，启动前须取得[本次明确授权](../docs/process/agent-collaboration.md#godot-启动授权)。首次检出或物品图标变动后先导入资源。已有最新缓存时可直接启动。

```bash
godot --headless --path game --import
godot --path game
```

「新游戏」默认从[单核心 v6](../docs/features/factory-first-journey-core-start-v1.md#batches)开始。玩家从空背包自建产线，首次确认送载体后，在同一世界接入 v5 分批备料。「继续」按存档中的供给恢复原进度，旧世界保留原有布局。

直接启动工程使用正式存档根 `user://saves`。开发试玩请用[隔离试玩入口](tests/README.md#隔离试玩)。`review` 和 `core-review` 分开存放各自的批次，两者的「新游戏」都沿用正式默认开局。

## 结构

[项目架构与进度图](../docs/architecture/architecture-map.html) · [运行时架构图](../docs/architecture/formal-game-runtime-v1.md#runtime) · [存档供给表](scripts/save/README.md#首程供给) · [阶段进度图](../docs/planning/current.md#progress)

- `scenes/boot/`、`scripts/boot/` 负责正式 Boot 菜单、创建与继续。
- `scenes/world/`：灰盒首程世界。
- `scripts/core/` 负责 20 Hz 模拟、首程供给、主动扩建、样本工艺与外矿道。
- `scripts/save/`：正式 schema v1 与原子存档事务。
- `scripts/world/` 负责灰盒产线、相机、视线、交互和 HUD。[SliceWorld](scripts/world/slice_world.gd) 在 v6 使用[随身装配与核心面板](scripts/world/core_start_inventory.gd)和[开局施工预览](scripts/world/core_start_placement.gd)。同世界交接后重新绑定[设备面板与背包](scripts/world/slice_inventory.gd)、扩建施工和后续引导。
- `scripts/view/`、`scripts/ui/`：后续正式视图与 UI（占位）。
- `data/factory/` 存放工厂规则、物品、配方、建筑、研究与供给数据。首程目标从生产事实派生。
- `assets/` 存放游戏资产。`assets/ui/inventory/` 存放首程物品图标，旧 3D 原型只作占位。
- `tests/`：内核 / 存档 / 灰盒探针；`legacy_save/` 为旧 codec 测试夹具。

## 规则

- 运行时禁止 import `client/` 或 `legacy/`。
- 内核从 `client/scripts/factory` 提取，带测试；不复制旧 UI、场景或旧存档 codec。
- 新美术、新任务、新 UI、新内容从这里开始。
- [产品 M1](../docs/planning/roadmap.md#m1) 以极简核心与灰盒首程为目标。主线计时与保存后继续分别按[退出矩阵](../docs/planning/current.md#第一里程碑)复核。

## 当前状态

### 默认新游戏 · 单核心 v6

WASD 移动、滚轮缩放、F 近身交互、F5 保存。先靠近残骸和树脂按 F 采集，按 I 随身合成密封件，回到停机的核心按 F 打开维修页。把密封件拖到维修位，或按 Enter 安装一个。修复后恢复 360 kW。继续只恢复已保存的操作。

[第一台采集器](../docs/features/factory-first-journey-core-start-v1.md#first-ore)需要另一枚密封件。按 I 打开合成页，缺密封件时先做 1 个。按 Tab 切到[随身装配](../docs/features/factory-first-journey-core-start-v1.md#portable-review)，按 Enter 或点击按钮装配采集器。核心旁按 F 也能装配。收起面板，在核心旁按 B 预览六个配电节点，Enter 确认整组建设。到西北铁矿旁按 B 查看覆盖范围和东侧出矿口，站在机位外再确认。Esc 取消不扣料。靠近机器按 F 启动，尚未接带时铁矿积在出口。

可以提前备好[主炉](../docs/features/factory-first-journey-core-start-v1.md#batch-3a)，也可以出矿后在分流处按 I 合成密封件，再按 Tab 就地装配。到分流处按 B，确认整组矿带与北线预留设施。到主炉机位分两次按 B，安装主炉、铺设出板干线。若缺最后一份密封件，记得采集主炉旁的残片和树脂。

- 在核心北侧带尾按 B，用鼠标选择黄色入口前的方格，也可左右选入口、上下选拐点。左键或 Enter 铺设，右键或 Esc 取消。核心只计算实际收到的金属板。
- 主炉落位后就能随身装配组装机。干线建好后，在核心西侧机位按 B 安装组装机和连接带。可以先接回程，也可以先装机。

接通回程、装好组装机后即可[送出载体](../docs/features/factory-first-journey-core-start-v1.md#batch-3b)。回核心按 F 查看去向，Esc 取消，点击「送出载体 × 2」或按 Enter 确认。西口开启后，载体逐份送往组装机，首板可继续在途。任务接到第 2 步，按 I 恢复普通背包。若要从此处继续，按 F5 保存，交接本身不会自动写盘。

### 分批备料与扩建 v5

单核心开局交接后，采集器与回程带都已就绪，可直接按实收量[备料扩建](../docs/features/factory-first-journey-core-start-v1.md#batch-3c)。旧 v5 预置档按原进度继续。若尚未启动生产，先在核心按 F 送出载体，到西北铁矿启矿，再到核心北侧带尾按 B [接通回程](../docs/features/factory-first-journey-guidance-v1.md#主动接通核心北侧收料带)。

**按 I 打开随身背包。** 接通回程后，在备料阶段靠近核心或组装机按 F 打开[设备面板](../docs/features/factory-first-journey-guidance-v1.md#inventory-transfer)。两台都够得着时可按 Tab 或点切换按钮。开面板时生产继续，Esc 收起，F5 仅保存已确认的操作。切换应用或鼠标移出窗口时，当前拖动取消，面板和已选数量保留。

- 在核心仓库和背包之间拖动金属板，松手即转移。直接拖取当前允许的最大量。也可以先点选，按左右键或加减按钮调整数量，再拖动同一格或点确认。拖动中按 Esc 可撤销这次拖动。
- 把背包里的金属板拖到组装机「待加工板」或该栏空白处，松手投料。也可选板后点击「投入组装机」。键盘可用上下键选物、左右键调量、Enter 确认。共需 4 块板，支持分次领、退、投。组装机每批消耗 2 块板和 1 份自动送入的载体。
- 两个构件包实际回库后，在核心按 F 装配第二台炉，再到北线启动发电机。

按 B 进入建造，移动鼠标或按左右键选址，左键或 Enter 确认，右键或 Esc 取消。靠近新炉按 F 依次接通进出料，北仓收到金属板后去联络点并网。若电芯提前耗尽，可先并网恢复生产。北仓收到首板且已并网才完成，完成时自动尝试保存。并网后可关闭发电机节约电芯，按 F5 将停机状态写入当前档。

接带档完成首程、北仓实存至少 2 块板且背包为空时可继续[样本工艺](../docs/features/factory-first-journey-guidance-v1.md#并网后的可选样本工艺)。在北仓按 B 查看说明，按 Enter 领 2 块板，只能领取一次。领取后保存的进度无法用旧版打开。到外矿道按 F 取样，回核心按 F 用随身板材完成研究。按 ↑ 选西北晶矿或 ↓ 选西南晶矿。靠近标记按 B 建采集器、选反应器位置。按 F 接进料，在东侧按 B 建催化剂仓，再回反应器按 F 接出料。等催化剂实际入仓后按 F5 保存。

首份催化剂入仓后可选[打通外矿道](../docs/features/factory-first-journey-guidance-v1.md#用催化剂打通外矿道)。在核心按 B 看说明，Enter 把闲置粉碎机构件改成反应器构件。确认后再保存，旧版无法读取新进度。靠近催化剂仓旁的标记按 B 为制剂机选址。到仓边按 F 领料，在青色双罐制剂机按 F 投料、取成品。用唯一样本和共 8 份催化剂制成 4 份解壳剂，到西口按 F 开路。穿过通道按 F 采一次富晶，返回制剂机加工，再按 F 将 3 份催化剂收进背包。原线继续向专仓交付。按 F5 保存，看到保存序号后再退出。

[设备端口](../docs/features/factory-first-journey-guidance-v1.md#full-review-followup)的黄色箭头朝内，表示收料。青色箭头朝外，表示出料。小箭头是空口，带双侧护边的大箭头表示已接通。制剂机手动投取。设备遮住人物时显示轮廓，按住 Alt（Mac 为 ⌥）可[查看附近物流](../docs/features/factory-first-journey-guidance-v1.md#灰盒设备与物流视线)。

12 月 2 日版预置档保留原生产线。[首次人工试玩](../docs/devlogs/2026-W50.md#formal-first-play)的扩建档仍按接通状态继续，旧接带档 v2 保留一次领齐的流程。预置档 v5 和单核心交接后的 v5 均支持分批取放。北仓领板后的 v3 与改装后的 v4 可按 I 查看背包，保留原来的近身操作。旧程序无法读取未知供给。分段复核和旧档回归见 [Game Probes](tests/README.md)。

美术方向 A「精密工程套件」已确认，Blender 5.2.5 → GLB → Godot 4.7 探针通过；核心 L1 已由萝卜SAMA确认（19,116 三角形、5 材质、16 口、开口铲斗式端口托盘 + 三角挡板 + 底面 V 方向楔、无横向条、底边贴地、MSAA 4x），作为 A 精细档基线；核心 L2 程序化材质首版与 L2-b 共享 trim / decal 候选已完成（L2-b：2K 共享 atlas、2 材质、24 个贴花面、C2 21 / 16 / 近景 Godot 证据，未定稿），并已由萝卜SAMA保留。精炼炉 L1 候选与共享 L2-b atlas 跨设备复用测试已完成（7,948 三角、2.671 × 3.0 × 2.77、西 2 进 / 东 2 出、共享 atlas 2 材质；Godot 节点、材质与 C2 21 / 16 / 10 + 同族比例证据），未定稿；材质族成立，但核心专属烘焙的磨损 / 板缝 / AO 在新 UV 上错位，L2 定稿需决定设备无关 trim 或逐设备再烘焙。资产未进正式路径。证据见 [W49 周志](../docs/devlogs/2026-W49.md)。
