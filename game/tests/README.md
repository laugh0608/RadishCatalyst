# Game Probes

正式项目使用 Godot 4.7。启动前按项目约定先告知。以下命令从仓库根目录运行。所有写档探针使用忽略提交的 `tools/runtime-intake/check-runs/formal-first-run/` 下的独立批次，保留证据，不在退出时递归清理。需要同时检查退出码、断言摘要、`SCRIPT ERROR` 和 `ERROR:`。

## 内核与首程

```bash
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path game --script res://tests/kernel_probe.gd
"$GODOT" --headless --path game --script res://tests/save_probe.gd
"$GODOT" --headless --path game --script res://tests/slice_setup_probe.gd
"$GODOT" --headless --path game --script res://tests/first_run_probe.gd
"$GODOT" --headless --path game --script res://tests/slice_scene_probe.gd
```

- `kernel_probe` 复核基础产线、物料守恒与旧 V1 / V9 codec 夹具。`legacy_save/` 只用于测试。
- `save_probe` 复核正式 schema v1、首帧与续跑、备份回退。损坏主档的故障注入仅针对新建测试档。
- `slice_setup_probe` 复核新档预置生产、守恒和读回后 30 秒的状态一致性。
- `first_run_probe` 复核真实耗材、供电、非法放置、单侧接带、断电、并网、燃料耗尽、异常存档及各中间状态的往返。
- `slice_scene_probe` 经 Boot 按钮、合成键盘和鼠标进入世界，验证放置取消、装配、交付及两次继续。人物定点和模型快进仅作定向检查。

## 三个进程的自然时钟回归

```bash
batch="journey_$(date +%Y%m%d_%H%M%S)"
for mode in prepare build continue; do
  "$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_journey_probe.gd -- "$mode" "$batch" || break
done
```

每轮使用新批次名，限合法标识符。三个独立进程使用同一隔离目录 `natural/<batch>/`。依次从正式 Boot 新建、发电后保存，继续后建炉、接带、并网、保存，再继续复核位置、任务、库存与后续到货。按自然时钟模拟按键移动，不设坐标、不注入产物或推进时间。输出里标记阶段、墙钟、模型时间、供电、存档序号和仓储数量。无窗口模式不验证原生焦点、渲染或人工体验。

## 窗口截图

```bash
"$GODOT" --path game --script res://tests/slice_window_probe.gd
```

窗口复用场景探针的定向流程，输出至 `assets/art-intake/<日期>-first-run-preview/<批次>/`。检查按钮和 HUD、设备遮挡、无效和有效选址、进出端方向、投产、并网和完成后继续的原图。人工首玩独立记录。首轮结果见 [W50 周志](../../docs/devlogs/2026-W50.md)。

### 核心北侧入料带遮挡

```bash
"$GODOT" --headless --max-fps 60 --path game --script res://tests/slice_sightlines_probe.gd
"$GODOT" --max-fps 60 --path game --script res://tests/slice_sightlines_probe.gd
```

从正式 Boot 新建隔离档，启动采集后定点、显式推进到第四块板进入末格。核对铺带范围、相机遮挡、物料交付和近身取板。无窗口只检查状态。窗口另在同一模拟时刻切换核心的不透明对照材质和正式灰盒材质，核对 16 / 21 / 28 格、人物、屋顶、移远、入仓和小窗口的画面及像素。截图在 `assets/art-intake/<日期>-sightlines-preview/<批次>/`。前台失焦的采样无效，不能当作人工试玩。结果见[消隐样板记录](../../docs/devlogs/2026-W50.md#graybox-sightlines)。

## 隔离试玩

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game --script res://tests/slice_window_probe.gd -- review
```

打开相同的 Boot 菜单，手动选择「新游戏」或「继续」。此模式不注入输入、不快进、不自动退出。固定存档位于 `tools/runtime-intake/review-worlds/formal-first-run/`，独立于正式存档和自动检查。发电后放置前按 F5，确认提示后退出，重复同一命令继续。完成后再重进，观察北仓是否继续收板、是否还要求重复操作。

### 如何读首玩计时

隔离试玩和三进程自然路线共用 `slice_review_clock.gd`。仅在新供给的世界中向标准输出打印 `review` 事件。按 `manual` 和 `synthetic` 区分人工入口与合成路线。按需将日志保存在各自的隔离目录，每次启动使用独立文件。记录阶段、建造预览、库存、供电、存档序号和完成面板，不采集按键或鼠标轨迹，不写入游戏存档。

- `elapsed_ms` 是本进程内进入世界后的累计墙钟毫秒数。人工窗口失焦时停止计时，回到前台重新采样，世界仍照常生产。用 `model_s` 看模拟时间，跨进程按同一世界的存档序号核对进度。
- `totals_ms` 各项互斥。有实际位移计入 `walk`。静止且板材未齐时按核心交互范围分为 `plates_near_core` 和 `plates_elsewhere`，静止等构件包、北仓首板分别计入 `packs`、`shipment`，其余静止时间计入 `other`。
- 用首次进入 `DONE` 的时间计算到达终点的耗时，后续观察单列。静止可能在读说明、观察或尝试操作，是否迷路、空等或理解并网以玩家反馈为准。窗口中断或读回早期存档时保留分段，不能将重跑或后台时间直接相加算作一次首玩。
