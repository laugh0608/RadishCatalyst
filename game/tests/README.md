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

## 隔离试玩

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game --script res://tests/slice_window_probe.gd -- review
```

打开相同的 Boot 菜单，手动选择「新游戏」或「继续」。此模式不注入输入、不快进、不自动退出。固定存档位于 `tools/runtime-intake/review-worlds/formal-first-run/`，独立于正式存档和自动检查。发电后放置前按 F5，确认提示后退出，重复同一命令继续。完成后再重进，观察北仓是否继续收板、是否还要求重复操作。
