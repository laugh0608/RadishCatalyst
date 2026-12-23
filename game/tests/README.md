# Game Probes

正式项目使用 Godot 4.7。包括 headless 在内，启动前须取得本次明确授权，见 [Godot 启动授权](../../docs/process/agent-collaboration.md#godot-启动授权)。以下命令从仓库根目录运行。自动存读探针使用忽略提交的 `tools/runtime-intake/check-runs/formal-first-run/` 独立批次。[人工试玩](#隔离试玩)另用 `review-worlds/`，两工程内核对照另用 `formal-catalyst-parity/`。保留证据，退出时不递归清理。需要同时检查退出码、断言摘要、`SCRIPT ERROR` 和 `ERROR:`。

首次检出或更新物品图标后，先在授权范围内运行 `godot --headless --path game --import`，确保 SVG 已导入。

## 内核与首程

```bash
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path game --script res://tests/kernel_probe.gd
"$GODOT" --headless --path game --script res://tests/save_probe.gd
"$GODOT" --headless --path game --script res://tests/slice_setup_probe.gd
"$GODOT" --headless --path game --script res://tests/first_run_probe.gd
"$GODOT" --headless --max-fps 60 --path game --script res://tests/first_return_probe.gd
"$GODOT" --headless --max-fps 60 --path game --script res://tests/first_catalyst_probe.gd
"$GODOT" --headless --max-fps 60 --path game --script res://tests/first_passage_probe.gd
"$GODOT" --headless --path game --script res://tests/slice_scene_probe.gd
```

- `kernel_probe` 复核基础产线、物料守恒与旧 V1 / V9 codec 夹具。`legacy_save/` 只用于测试。
- `save_probe` 复核正式 schema v1、首帧与续跑、摘要与主档同时损坏时的备份发现、同秒和同时间排序、摘要身份错配。故障注入仅针对新建测试档。
- `slice_setup_probe` 复核默认新档的停机核心与空背包，另验 v5 预置生产、守恒和读回后 30 秒的状态一致性。
- `first_run_probe` 复核真实耗材、供电、非法放置、单侧接带、断电、并网、燃料耗尽、异常存档及各中间状态的往返。另逐格反转 v5 固定矿带，核对拒读。电芯耗尽先应急并网时，仍须北仓实收才算完成。
- `first_return_probe` 让未接通的主炉先生产 108 秒。从有货排队的同一状态分别铺设 15 条可选路线，验证扣料与流向、三种接收端口、存读继续、错误方向、带尾缺失、重复确认、非法施工和旧供给。
- `first_catalyst_probe` 从真实首程生产准备北仓两块板，验证旧供给、领空续档、唯一取样、背包付款、两处晶矿六种布局、分段施工、断电暂停与恢复、错误档、在途与入仓。显式推进模拟时间，断电只注入到测试模型。
- `first_passage_probe` 检查改装前后供给、两矿八个制剂机位、整批领料、分次取料与续批、停电、四份开路、单次采集、三份入包、在制与待取存读以及异常档。
- `slice_scene_probe` 先在空批次建 v5 预置档，再从正式 Boot 点「继续」进入世界，检查接带预览中保存并继续、选错出料口、三档缩放、取消、接通、放炉前继续和并网后继续。对照组装机远近标记、北线炉预览、空口、仅接进料、两端接通和重进后的标识。人物定点和模型快进仅作定向检查。

<a id="core-start"></a>

## 单核心开局、首矿、自产板回库与交接

[第一批维修](../../docs/features/factory-first-journey-core-start-v1.md#repair)、[第二批首矿](../../docs/features/factory-first-journey-core-start-v1.md#first-ore)和[第三批 A](../../docs/features/factory-first-journey-core-start-v1.md#batch-3a)的场景探针只替换存档目录，点击正式 Boot 的「新游戏」进入默认 v6。[第三批 B](../../docs/features/factory-first-journey-core-start-v1.md#batch-3b)在同一世界确认西口送出后接到 v5。下方旧版背包、遮挡与三进程回归均从 v5 预置档「继续」。

```bash
core_batch="ore_$(date +%Y%m%d_%H%M%S)"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_start_probe.gd -- write "$core_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_start_probe.gd -- read "$core_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_start_scene_probe.gd
```

- 模型探针在 `core_start/<批次>/` 分别保存采过一处、已合成、已修复、已装配未放、落位未启和出口已有矿六个世界。首次 `read` 从序号 1 继续并保存为序号 2。重复读会拒绝，复跑请另建批次。核对历史自动样本只用原始序号 1 的副本。断电、停机、错位及故障注入限测试模型。若已有第一批探针写出的独立三档批次，可将 `read` 改为 `read_repair`，只读旧档，在内存中验证继续装配与往返。
- 场景探针在 `core_start_scene/<随机批次>/` 定点并模拟键鼠，复核维修拖放、已有密封件的装配、取消与失焦、配电、人物挡位、朝向、启动、出口和 F5 继续。无窗口时另在 `core_start_walk/<随机批次>/` 从空背包模拟按键步行，先取树脂后取残片，只做一个密封件，修复保存再继续。补做密封件、装配、接电并步行至西北铁矿，安装、启动、看到实矿后保存。步行路线不改坐标、不快进。
- 自动截图须另获本轮窗口授权。运行 `"$GODOT" --windowed --max-fps 60 --path game --script res://tests/core_start_scene_probe.gd`，同一窗口依次运行宽窄两档，每档新建独立批次，16 张原图存入各自的 `shots/`。失焦或关窗即停。[修复窗口记录](../../docs/devlogs/2026-W51.md#core-repair)和[首矿窗口记录](../../docs/devlogs/2026-W52.md#core-ore-window)与真人体验分列。

### 自产板回库自动验证

```bash
line_batch="line_$(date +%Y%m%d_%H%M%S)"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_line_probe.gd -- write "$line_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_line_probe.gd -- read "$line_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_line_scene_probe.gd
```

- [模型探针](core_line_probe.gd)在 `core_line/<批次>/` 保存积矿、主炉在制、首板在途、已收板未装组装机、送载体前、主炉待放和组装机待放七个世界。跨进程续跑，另查断电恢复、15 种回程、重复施工、带向、实收和伪造存档。损坏注入限内存副本。旧五档的独立副本用 `read_legacy` 代替 `read`，只在内存补装并继续。
- [Boot 探针](core_line_scene_probe.gd)在 `core_line_scene/<随机批次>/` 分别验证分流处随身装配主炉和核心旁提前备炉。用定点、合成键鼠和模拟快进检查缺料、取消、重复确认、挡位、失焦、选路、F5 与继续。板材来自实际生产。
- 无窗口另在 `core_start_walk/<随机批次>/` 接续从出生点模拟步行的路线，不改坐标、不快进。分流处合成到装配的移动时间须为零。保存待放主炉，继续后步行安装，再取沿途原料。分别在确认装配组装机前后保存并重进，检查扣料、构件、面板收起和干线提示。
- 获窗口授权后可改用 `"$GODOT" --windowed --max-fps 60 --path game --script res://tests/core_line_scene_probe.gd`。同一窗口先跑 1920 × 1080，再跑 1100 × 720，每档独立批次，分别有 16 和 15 张原图放在各自的 `shots/`。宽屏多一张随身装配采集器。此前路线见[第三批 A](../../docs/devlogs/2026-W52.md#core-line-a)。

<a id="core-handoff"></a>

### 首次送载体与同世界交接自动验证

```bash
handoff_batch="handoff_$(date +%Y%m%d_%H%M%S)"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_handoff_probe.gd -- write "$handoff_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_handoff_probe.gd -- read "$handoff_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/default_opening_probe.gd -- "$handoff_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/core_handoff_scene_probe.gd
```

- [模型探针](core_handoff_probe.gd)只在新的 `core_handoff/<批次>/` 写样本。覆盖 15 条回程、交接前拒绝、逐字段比对和重复确认。读进程独立核对首板在途、入库、载体已上带、未保存退出、临时写入失败、主档无效、主档反向带、主备均无效八种结果。故障只注入本批测试档，读进程不改盘。
- [默认入口探针](default_opening_probe.gd)复制同批 `ready` 到全新的 `default_opening/<批次>/`。在已有 v5 的目录点「新游戏」，先后使 v6 和 v5 成为最近存档。主备都损坏时留在菜单，另一世界保持原样。独立副本另查 v5 主档损坏、v6 备份警告、再存、重新确认与两份载体实收。
- [Boot 探针](core_handoff_scene_probe.gd)从默认「新游戏」复用 A 的定点施工、合成键鼠和模拟快进。在核心打开、取消、F5 存 v6，分别用 Enter 和鼠标启动。核对原世界、人物、生产设施和普通背包，等载体实收，查看仓库后收起，F5 存 v5 并继续。停在未取板。无窗口另查失效确认仍保留原面板和原因。
- 获本轮窗口授权后执行 `"$GODOT" --windowed --max-fps 60 --path game --script res://tests/core_handoff_scene_probe.gd`。同一窗口依次跑 1920 × 1080 和 1100 × 720，分别在首板入库后和仍在途时确认。分别保存 18 和 17 张原图到 `core_handoff_scene/<随机批次>/shots/`。宽屏随身装配采集器和主炉，窄屏随身装配组装机。见[随身装配复核](../../docs/devlogs/2026-W52-verification.md#portable-samples)与[原交接记录](../../docs/devlogs/2026-W52.md#core-handoff)。

### 单核心真人试玩

获本轮真人试玩授权后使用全新标识符。以下命令只记录阶段，不注入操作。

```bash
core_batch="manual_$(date +%Y%m%d_%H%M%S)"
"$GODOT" --path game --script res://tests/slice_window_probe.gd -- core-review "$core_batch"
```

确认菜单为「单核心开局 · 自建产线」。`core-review` 只区分试玩目录。存档位于 `tools/runtime-intake/review-worlds/formal-first-run-core-<批次>/`。按授权终点保存关窗，退出后不重开。复核继续时保留原档，使用获准的独立副本。

整段复核可只用一次新游戏，观察随身装配、施工、备料和并网，按约定终点保存。以下是分段复核的独立停点。

- 第三批 A 从空背包开始，观察备炉选择、分流和北线预留、回程选路与实际入库能否看懂。仓库已收自产板、组装机就位且尚未送载体时按 F5 保存。
- 第三批 B 观察玩家能否判断载体从哪里送到哪里，取消后是否明白如何继续，以及开启西口、组装机实收、手动取板三者的区别。组装机实收 2 份载体且任务进入第 2 步后按 F5 保存，**停在取板前**。真人反馈和存档事实分别记录。
- 第三批 C 若只核对拖放和真实切回，可从[默认新档自动路线](#core-expansion)取 `core_handoff_scene/<scene_id>/` 序号 4（未取板）或 `default_expansion/<scene_id>/split/` 序号 5（部分投料）。另有五进程对照的 `core_expansion/<批次>/handoff/` 和 `split/`，序号分别为 2、3。获授权后仅复制目标世界的主档、备份和摘要到独立试玩批次，核对哈希，点「继续」。注明自动样本起点，单列人工操作。

<a id="inventory"></a>

## 设备面板与背包

```bash
inventory_batch="transfer_$(date +%Y%m%d_%H%M%S)"
"$GODOT" --headless --path game --script res://tests/first_inventory_probe.gd -- write "$inventory_batch"
"$GODOT" --headless --path game --script res://tests/first_inventory_probe.gd -- read "$inventory_batch"
"$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_inventory_probe.gd
```

- 写入使用全新标识符。读回使用同一批次的 `inventory/<批次>/`。部分领取、投 1 块后退回余量、首批在制、首包在途各保存一个独立世界。第二个进程逐档检查剩余需求、补料、两包回库、装配和守恒。另查 v2 原操作、非法数量、容量、超领与旁路拒绝。
- 场景探针在 `inventory_scene/<随机批次>/` 创建预置 v5 后点「继续」，用定点、快进和合成键鼠检查 I、F、Tab、仓库双向拖放、拖板入组装机、按量确认、失焦保留面板和选量、库存变化、F5 存读、自动回库和端口位置。生产推进要跨过模拟刻度。无窗口时另查缺载体和出口阻塞的提示，断开测试组装机电源再恢复，核对批次和进度。
- 窗口验证另需明确授权，命令为 `"$GODOT" --windowed --resolution 1440x810 --max-fps 60 --path game --script res://tests/slice_inventory_probe.gd`。自动设置 1920 × 1080、1100 × 720 两档窗口，保留原比例，截图为视口内容。PNG 位于本批次 `shots/`，覆盖菜单、取板、拖放、查包、整批和少量投板、补领与加工。合成失焦后，确认面板未关闭、原选择和数量保留、松手不扣板。实际窗口失焦会终止自动截图，切换应用的真实体验需另行手测。对照[首次实测](../../docs/devlogs/2026-W51.md#inventory-runtime)与[拖放修正后复测](../../docs/devlogs/2026-W51.md#inventory-manual)，与真人试玩分列。

<a id="core-expansion"></a>

## 第三批 C · 分批投板和扩建前后继续

**默认开局整条路线。** 先运行上方无窗口 [Boot 交接探针](#core-handoff)，从输出中取 `prepared=false` 对应的 `core_handoff_scene/` 下 24 位目录名作为 `scene_id`。用同一世界的序号 4 主档继续。前段用定点与快进，后段自然生产并跨进程读档，整条路线不用于评价游玩时长。

```bash
for mode in split prepare build continue; do
  "$GODOT" --headless --max-fps 60 --path game --script res://tests/core_expansion_scene_probe.gd -- "$mode" "$scene_id" default || break
done
```

各进程只写 `default_expansion/<目录名>/<步骤>/` 下的独立副本。先等核心收齐 4 块板，再走下方同一组取退投、放炉和并网操作。拖动中、放炉前、并网自动保存和按钮保存依次为序号 5、6、7、8。最后一次继续检查双线增收、主档不变。重跑从新的 Boot 交接批次开始。

**交接前 v6 样本的五进程对照。**

在仓库根目录按[启动与隔离规则](../../docs/process/agent-collaboration.md#godot-启动授权)执行。下列命令使用同一个全新批次名，每次启动各为一个进程。任一步失败就停止，保留本批日志和目录。

```bash
batch="expansion_$(date +%Y%m%d_%H%M%S)"
logs="$PWD/tools/runtime-intake/check-runs/formal-first-run/$batch"
(
  set -e
  mkdir -p "${logs%/*}"
  mkdir "$logs"
  for mode in write read handoff split prepare build continue; do
    probe=core_expansion_scene_probe
    case "$mode" in
      write|read) probe=core_handoff_probe ;;
    esac
    "$GODOT" --headless --max-fps 60 --path game --log-file "$logs/$mode.log" \
      --script "res://tests/$probe.gd" -- "$mode" "$batch" > "$logs/$mode.out" 2>&1
    grep 'assertions, 0 failures' "$logs/$mode.out"
    if grep -E 'SCRIPT ERROR|ERROR:|WARNING:' "$logs/$mode.out" "$logs/$mode.log"; then exit 1; fi
  done
)
```

- 起点是[交接探针](#core-handoff)预制的 `core_handoff/<批次>/unsaved/`，磁盘上为尚未开西口的 v6。随后[场景探针](core_expansion_scene_probe.gd)每次只复制上一份已核对的主档、摘要和现有备份到 `core_expansion/<批次>/<步骤>/`，拒绝覆盖。Boot 点击继续，在首个生产刻度前核对世界、序号、哈希、完整生产状态和人物。用合成键鼠、步行与自然生产时钟，不注入物料。
- `handoff` 实收两份载体保存至序号 2。`split` 取 3 退 1 投 1，拖动下一块时保存至 3。`prepare` 继续投 1，补领并投入 2，等两包实收入库，再装炉、发电，放炉预览中保存至 4。`build` 取消预览后重新放炉、接带、交板并网，自动保存至 5，再点保存至 6。`continue` 确认双线增收且主档不变。停在北仓收板，不领研究板。
- 对照须单独授权。将 B 真人并网档序号 5 的三文件物理复制到新 `core_expansion/<对照批次>/control/<世界标识>/`，前后比对三份 SHA-256。只向上述无窗口场景探针传入 `-- control "$control_batch" "$world_id" "$main_sha256"`，不传真人目录。仅观察已并网的默认北炉续产。
- 获窗口授权后沿用上面的 `batch` 和 `logs`，执行 `"$GODOT" --windowed --max-fps 60 --path game --log-file "$logs/window.log" --script res://tests/core_expansion_scene_probe.gd -- window "$batch" > "$logs/window.out" 2>&1`。复测另取日志名。从 `handoff` 另复制到 `core_expansion_window/<随机批次>/`。先以 1920 × 1080 取退投，再以 1100 × 720 补料和扩建。原图在 `shots/`。等待首次前台，真实失焦即停。单窗口内重进只查画面与输入，模拟失焦不涵盖真人切回。详见[验证记录](../../docs/devlogs/2026-W52.md#core-expansion)。

## 三个进程的自然时钟回归

```bash
batch="journey_$(date +%Y%m%d_%H%M%S)"
for mode in prepare build continue; do
  "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_journey_probe.gd -- "$mode" "$batch" || break
done
```

每轮使用新批次名，限合法标识符。三个独立进程使用同一隔离目录 `natural/<batch>/`。首进程创建预置 v5 后点「继续」，送出载体，启矿后走到带尾，用键盘选第一入口和第 4 行拐点，按 F、Enter、Esc 分别完成核心取板与组装机投料，发电后保存。按自然时钟模拟按键移动，不设坐标、不注入产物或推进时间。无窗口模式不验证原生焦点、渲染或人工体验。

三个进程每次点击「继续」时，在世界首次推进前比对主档哈希、序号、完整生产状态和角色位置，检查预览和完成面板未恢复。第二个进程先取消再重新选址，分别核对炉和两侧传送带的扣料，等北仓收板后并网保存。第三个进程要看到核心和北仓都增加库存，完成面板没有重弹，序号不变。日志包含阶段、墙钟、模型时间、供电、存档序号和仓储数量。复核结果见 [W50 周志](../../docs/devlogs/2026-W50.md#first-return-pace)。

## 可选样本工艺

先完成上面的三进程自然路线，保留同一个 `batch`。以下两种复核都复制主档、备份和元数据并核对哈希，源批次保持原样。

```bash
for mine in north south; do
  "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_catalyst_probe.gd -- "$mine" "$batch" || break
  for mode in sample line receive; do
    "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_catalyst_journey_probe.gd -- "$mode" "$mine" "$batch" || break 2
  done
done
```

- 定向检查使用 `catalyst/<随机批次>/`，包括合成键鼠、指定站位和显式推进。检查领板确认、F 查看、领取前后保存、失焦取消、站位冲突、三档缩放选址、鼠标确认与催化剂在途、入仓后继续。西南线另取板材经过仓后的同一刻，在三档缩放下检查两个带格的带面与货物视线。
- 自然路线按顺序使用 `catalyst-natural/<矿点>/<batch>/`，每个起点批次的每处矿点只运行一轮。三个新进程复用正式 Boot 合成点击与移动，不改坐标、时钟或库存。分别保存取样后、出货未到仓、入仓后进度。重进时核对首帧生产状态，实际收货后再观察两批，原主炉和北仓均须继续收板。
- 取得本批窗口复核授权后运行 `"$GODOT" --windowed --resolution 1440x900 --max-fps 60 --path game --script res://tests/slice_catalyst_probe.gd -- south "$batch"`，可选 `north`。等普通窗口首次进入前台，失焦停止。原图位于 `assets/art-intake/<日期>-catalyst-preview/<批次>/`。须实际审阅，以上检查均不代表真人体验。

## 制剂与外矿道

沿用上面已完成 `receive` 的 `batch`，另取新批次名。两种检查都从投产的主档复制整套存档并比对哈希。

```bash
trip="passage_$(date +%Y%m%d_%H%M%S)"
for mine in north south; do
  "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_passage_probe.gd -- "$mine" "$batch" || break
  for mode in refit open return continue; do
    "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_passage_journey_probe.gd -- "$mode" "$mine" "$batch" "$trip" || break 2
  done
done
```

- 定向检查写入 `passage/<随机批次>/`，使用合成键鼠、定点移动和显式模拟。核对改装确认、取消、三档缩放选址、原料与待取成品、通路外观、往返指路和续档。无窗口模式另验失焦通知、额外保存点和右键取消。
- 自然路线写入 `passage-natural/<矿点>/<trip>/`。四次独立 Boot 依次从投产档、试制中、矿口东侧携带富晶、回报已取开始。按自然时钟行走、等料、生产，用 F5 保存。逐次比对首帧和磁盘状态，末次还要看到原线再到两批、背包保持三份。
- 取得本批窗口复核授权后运行 `"$GODOT" --windowed --resolution 1440x900 --max-fps 60 --path game --script res://tests/slice_passage_probe.gd -- south "$batch"`，矿点也可用 `north`。普通窗口首次获得焦点后才点击，失焦中断。原图位于 `assets/art-intake/<日期>-passage-preview/<批次>/`，人工审阅与真人操作分列。

## 两处晶矿的内核对照

先按[运行验证指南](../../docs/reference/godot-runtime-verification-guide.md)准备两个项目。依次执行，第二次使用同一批次。每次重跑都换新批次名，限合法标识符。

```bash
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
batch="parity_$(date +%Y%m%d_%H%M%S)"
probe="$PWD/tools/check-formal-catalyst-parity.gd"
"$GODOT" --headless --max-fps 60 --path client --script "$probe" -- client "$batch" &&
  "$GODOT" --headless --max-fps 60 --path game --script "$probe" -- game "$batch"
```

- 两个进程各用本项目的 `IntegratedModel`。先让铁矿线生产 100 模拟秒，定点取样，用核心自产的两块板研究。西南、西北各建一条代表线，单独推进 120 秒。正式首程的北仓领板与背包扣款另由 `first_catalyst_probe` 检查。
- 每个项目各跑两遍，第一遍连续运行，第二遍在首批加工、首件在途和首次入仓时，依次用本项目的 codec 在内存中往返 JSON 并替换模型。建线时、每秒、三个存读时点和每次收货时比对物料、设备与带格、批次和电力。每步核对实际供电量与统计增量，每条线应收 11 份催化剂，核心剩 18 块板。
- `tools/runtime-intake/check-runs/formal-catalyst-parity/<batch>/` 只存观测值。先比较各自的连续与读档结果，再逐字节比较 `client.jsonl` 与 `game.jsonl`。第二个进程应输出 `Catalyst parity OK`。发生差异时按矿点和建线后的步数定位。两个项目不交换存档，磁盘续档及真人体验见[复核记录](../../docs/devlogs/2026-W50.md#catalyst-first-play)。

## 窗口截图

```bash
"$GODOT" --path game --script res://tests/slice_window_probe.gd
```

窗口复用预置 v5「继续」的定向流程，输出至 `assets/art-intake/<日期>-first-run-preview/<批次>/`。检查按钮和 HUD、带尾积货、拐点选区、进料与出料口、三档缩放、设备遮挡、无效和有效选址、投产、并网和完成后继续的原图。人工首玩独立记录。结果见 [W50 周志](../../docs/devlogs/2026-W50.md#first-return)。

### 核心北侧入料带遮挡

```bash
"$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_sightlines_probe.gd
"$GODOT" --max-fps 60 --path game --script res://tests/slice_sightlines_probe.gd
```

从正式 Boot 继续隔离的预置 v5 档，定点检查空载、角色全遮、半遮、走出、按住 Alt、松开和失焦。核对[组装机与设备出入口](../../docs/devlogs/2026-W51.md#port-review)时，从机前 `(-15.8, 26.6)` 和交板处 `(-14, 23)` 检查机后五格横带、组装机四个口和核心西侧两个接通口。

核心送出载体后，检查机后在途货物。启矿后用键盘选择北侧第三个进料口和第 1 行拐点。显式推进至第四块板，核对末格板材、端口反馈、交付和近身取板。再交板、检查构件包回程与最终入库。每种货物分别在同一模型时刻切换 16 / 21 / 28 格。无窗口检查状态和视线。窗口另查普通窗口及 960 × 540 下的货物像素，并用关闭人物轮廓的同站位画面对照[遮挡像素](../../docs/devlogs/2026-W50.md#solid-sightlines)。截图在 `assets/art-intake/<日期>-sightlines-preview/<批次>/`。失焦的前台采样无效。

## 隔离试玩

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game --script res://tests/slice_window_probe.gd -- review
```

`review` 与 [core-review](#单核心真人试玩) 的「新游戏」均创建默认 v6，「继续」按存档供给恢复。两种入口均由玩家手动选择「新游戏」或「继续」。此模式不注入输入、不快进、不自动退出。默认目录为 `tools/runtime-intake/review-worlds/formal-first-run/`。可用 `-- review <batch_identifier>` 指定同级独立目录 `formal-first-run-<batch_identifier>/`，批次名须为合法标识符。同一轮新建后继续用同一批次。复核保留的人工档时，另取批次，只复制一个目标世界的主档、备份（如有）和摘要，核对哈希后从副本继续。

要验证扩建前继续，请在启动北线发电机、出现选址目标时按 F5，看到新存档序号再退出。若功能键由系统接管，可尝试 Fn + F5。重复同一命令，点「继续」，再选址、接带、并网并保存。完成后再重进，观察北仓是否继续收板、是否还要求重复操作。

### 如何读首玩计时

隔离试玩和自然路线共用 [slice_review_clock.gd](slice_review_clock.gd)。仅旧整合供给 `factory_integrated_starter_v1` 跳过计时。首程 v1–v6 均计时，包括预置 v5。单核心交接时计时不中断。用 `manual` 和 `synthetic` 区分人工试玩与无窗口模拟。每次启动使用独立日志。计时器只打印阶段与状态，不记录按键或鼠标轨迹，不写入存档。

- **单核心 v6** 记录 `stage`、已采点数 `sites`、累计合成数 `crafted`、维修状态 `repaired`、可用电力 `kw`、面板状态 `inventory_open` 和存档序号 `sequence`。`ONLINE` 表示已修好且可合成或装配。另记装配 `assembled`、配电 `grid`、预览 `preview`、落位 `installed` 与出口实矿 `ore`。以 `FIRST_ORE` 和 `ore > 0` 确认首矿，保存另查序号变化和主档。日志无法区分拖入、点按钮或按键安装。
- **第三批 A** 另查累计产矿 `mined`、装配 `furnace_frame` / `press_frame`、分流 `fork`、主炉 `primary`、组装机 `press` 和回程接通 `returned`。`refined` 只表示主炉完工，`received` 才是核心实收。`ready` 与 `LINE_READY` 要求已收板且交接设施齐备。另核对 F5 后的序号和主档。
- **第三批 B** 对照 `supply_id`、西口 `feed_open` 和核心 `carrier_stock`。交接后另看 `carrier_transit`、组装机 `carrier_input`、`bag_plates` 和 `fed`。确认、实收、保存是三个事件，最终以主档和序号为准。
- **扩建 v1–v5** 另记建造预览、库存、供电、完成面板与后续阶段。`bag_plates`、`fed` 分别表示随身板材数和已投进组装机的板数。下文中物流、加工和可选玩法的分项仅适用于扩建路径。
- `elapsed_ms` 是本进程内进入世界后的累计墙钟毫秒数。人工窗口失焦时停止计时，回到前台重新采样，世界仍照常生产。用 `model_s` 看模拟时间，跨进程按同一世界的存档序号核对进度。
- `totals_ms` 各项互斥。有实际位移计入 `walk`。只有 `RETURN` 阶段的静止时间计入 `routing`，包含观察或读提示的时间。v6 在首矿、分流施工、安装主炉和铺干线时的静止计入 `other`。接好后在取板阶段静止且核心实存不足剩余需求时，按核心交互范围分为 `plates_near_core` 和 `plates_elsewhere`。静止等构件包、北仓首板分别计入 `packs`、`shipment`。完成面板关闭、靠近北仓且不足两板时的静止时间计入 `north_pickup`。接通化工线出料带至首份入仓前的静止时间计入 `catalyst_shipment`。制剂阶段在仓旁静止等料计入 `passage_materials`，处于 `WORK` 时静止计入 `passage_work`，其余静止时间计入 `other`。
- 用首次进入 `DONE` 的时间计算到并网交付的耗时。可选工艺进度单列在 `chemistry`，`RUNNING` 表示催化剂曾真实入仓。`catalyst` 是原线累计交付数，领料后与专仓实存分开核对。`passage` 单列改装至取回报阶段，`doses`、`rich_crystal` 和 `bag_catalyst` 为随身量。用 `passage = COMPLETE` 与 `bag_catalyst = 3` 确认回报到账，`COLLECT` 仍是待取。静止可能在读说明、观察或尝试操作，是否迷路、空等或理解并网以玩家反馈为准。窗口中断或读回早期存档时保留分段，不能将重跑或后台时间直接相加算作一次首玩。
