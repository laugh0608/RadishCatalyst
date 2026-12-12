# Game Probes

正式项目使用 Godot 4.7。启动前按项目约定先告知。以下命令从仓库根目录运行。所有写档探针使用忽略提交的 `tools/runtime-intake/check-runs/formal-first-run/` 下的独立批次，保留证据，不在退出时递归清理。需要同时检查退出码、断言摘要、`SCRIPT ERROR` 和 `ERROR:`。

## 内核与首程

```bash
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path game --script res://tests/kernel_probe.gd
"$GODOT" --headless --path game --script res://tests/save_probe.gd
"$GODOT" --headless --path game --script res://tests/slice_setup_probe.gd
"$GODOT" --headless --path game --script res://tests/first_run_probe.gd
"$GODOT" --headless --max-fps 60 --path game --script res://tests/first_return_probe.gd
"$GODOT" --headless --path game --script res://tests/slice_scene_probe.gd
```

- `kernel_probe` 复核基础产线、物料守恒与旧 V1 / V9 codec 夹具。`legacy_save/` 只用于测试。
- `save_probe` 复核正式 schema v1、首帧与续跑、备份回退。损坏主档的故障注入仅针对新建测试档。
- `slice_setup_probe` 复核新档预置生产、守恒和读回后 30 秒的状态一致性。
- `first_run_probe` 复核真实耗材、供电、非法放置、单侧接带、断电、并网、燃料耗尽、异常存档及各中间状态的往返。
- `first_return_probe` 让未接通的主炉先生产 108 秒。从有货排队的同一状态分别铺设 15 条可选路线，验证扣料与流向、三种接收端口、存读继续、错误方向、带尾缺失、重复确认、非法施工和旧供给。
- `slice_scene_probe` 经 Boot 按钮、合成键盘和鼠标进入世界，检查接带预览中保存并继续、选错出料口、三档缩放、取消、接通、放炉前继续和并网后继续。人物定点和模型快进仅作定向检查。

## 三个进程的自然时钟回归

```bash
batch="journey_$(date +%Y%m%d_%H%M%S)"
for mode in prepare build continue; do
  "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_journey_probe.gd -- "$mode" "$batch" || break
done
```

每轮使用新批次名，限合法标识符。三个独立进程使用同一隔离目录 `natural/<batch>/`。从正式 Boot 新建，启矿后走到带尾，用键盘选第一入口和第 4 行拐点，发电后保存。按自然时钟模拟按键移动，不设坐标、不注入产物或推进时间。无窗口模式不验证原生焦点、渲染或人工体验。

两次点击「继续」时，在世界首次推进前比对主档哈希、序号、完整生产状态和角色位置，检查预览和完成面板未恢复。第一次继续先取消再重新选址，分别核对炉和两侧传送带的扣料，等北仓收板后并网保存。再次继续要看到核心和北仓都增加库存，完成面板没有重弹，序号不变。日志包含阶段、墙钟、模型时间、供电、存档序号和仓储数量。复核结果见 [W50 周志](../../docs/devlogs/2026-W50.md#first-return-pace)。

## 窗口截图

```bash
"$GODOT" --path game --script res://tests/slice_window_probe.gd
```

窗口复用场景探针的定向流程，输出至 `assets/art-intake/<日期>-first-run-preview/<批次>/`。检查按钮和 HUD、带尾积货、拐点选区、进料与出料口、三档缩放、设备遮挡、无效和有效选址、投产、并网和完成后继续的原图。人工首玩独立记录。结果见 [W50 周志](../../docs/devlogs/2026-W50.md#first-return)。

### 核心北侧入料带遮挡

```bash
"$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_sightlines_probe.gd
"$GODOT" --max-fps 60 --path game --script res://tests/slice_sightlines_probe.gd
```

从正式 Boot 新建隔离档，定点检查空载、角色全遮、半遮、走出、按住 Alt、松开和失焦。启矿后用键盘选择北侧第三个进料口和第 1 行拐点。显式推进至第四块板，在相同模型时刻切换 16 / 21 / 28 格，核对末格板材、端口反馈、交付和近身取板。无窗口只检查状态和视线。窗口另用关闭人物轮廓的相同站位对照核验遮挡像素，检查普通窗口和 960 × 540 小窗口的板材。截图在 `assets/art-intake/<日期>-sightlines-preview/<批次>/`。失焦的前台采样无效，结果见[实心设备复核](../../docs/devlogs/2026-W50.md#solid-sightlines)。

## 隔离试玩

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game --script res://tests/slice_window_probe.gd -- review
```

打开相同的 Boot 菜单，手动选择「新游戏」或「继续」。此模式不注入输入、不快进、不自动退出。默认目录为 `tools/runtime-intake/review-worlds/formal-first-run/`。可用 `-- review <batch_identifier>` 指定同级独立目录 `formal-first-run-<batch_identifier>/`，批次名须为合法标识符。续档必须沿用同一批次。复核旧档时仅在新批次放一份待测世界的副本，避免「继续」读到另一个更新的世界。

要验证扩建前继续，请在启动北线发电机、出现选址目标时按 F5，看到新存档序号再退出。若功能键由系统接管，可尝试 Fn + F5。重复同一命令，点「继续」，再选址、接带、并网并保存。完成后再重进，观察北仓是否继续收板、是否还要求重复操作。

### 如何读首玩计时

隔离试玩和三进程自然路线共用 `slice_review_clock.gd`。仅在新供给的世界中向标准输出打印 `review` 事件。按 `manual` 和 `synthetic` 区分人工入口与合成路线。按需将日志保存在各自的隔离目录，每次启动使用独立文件。记录阶段、建造预览、库存、供电、存档序号和完成面板，不采集按键或鼠标轨迹，不写入游戏存档。

- `elapsed_ms` 是本进程内进入世界后的累计墙钟毫秒数。人工窗口失焦时停止计时，回到前台重新采样，世界仍照常生产。用 `model_s` 看模拟时间，跨进程按同一世界的存档序号核对进度。
- `totals_ms` 各项互斥。有实际位移计入 `walk`。启矿后到回程接通前的静止时间计入 `routing`，包含观察或读提示的时间。接好后静止且板材未齐时按核心交互范围分为 `plates_near_core` 和 `plates_elsewhere`。静止等构件包、北仓首板分别计入 `packs`、`shipment`，其余静止时间计入 `other`。
- 用首次进入 `DONE` 的时间计算到达终点的耗时，后续观察单列。静止可能在读说明、观察或尝试操作，是否迷路、空等或理解并网以玩家反馈为准。窗口中断或读回早期存档时保留分段，不能将重跑或后台时间直接相加算作一次首玩。
