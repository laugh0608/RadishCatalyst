# Godot Runtime Verification Guide (For AI Agents)

更新时间：2026-12-17

## 用途与定位

本文沉淀"命令行启动 Godot → 自动跑真实场景 → 断言 + 截图复核"的通用方法，供任何执行会话 / AI Agent 做运行时验证使用。方法在 2026-07 切片各专题（存档闭环、建造放置、视角修正换装）中反复实证。

**硬约束入口**：`AGENTS.md` 与 `CLAUDE.md` 已将本指南列为玩家可见功能的强制验证流程；默认 `check-client` 或纯 headless 断言不能替代正式入口、有窗口输入链、自动截图与截图实际审阅。

- 定位：玩家可见目标以**实机截图与运行时路径复核为主证据**，`check-client` 静态检查只覆盖旧 `client/`；本方法就是产出主证据的机械化手段。
- 启动前按 [Godot 启动授权](../process/agent-collaboration.md#godot-启动授权)核对本次明确授权，包括 headless 和工程导入。
- 平台：macOS 下 Godot 可执行文件为 `/Applications/Godot.app/Contents/MacOS/Godot`；以下记为 `$GODOT`。

## 正式工程 `game/`

- [Game Probes](../../game/tests/README.md) 提供正式 Boot 的模型、场景、跨进程与普通窗口复核入口。自动首程存档使用 `tools/runtime-intake/check-runs/formal-first-run/` 下的独立批次。先读退出码、断言和引擎错误，再审阅原图。
- [设备面板](../../game/tests/README.md#inventory)和[单核心开局](../../game/tests/README.md#core-start)的窗口原图分别在自动目录的 `inventory_scene/<批次>/shots/`、`core_start_scene/<批次>/shots/`。扩建、视线、化工与外矿道的窗口探针仍输出到 `assets/art-intake/`。
- [隔离试玩](../../game/tests/README.md#隔离试玩)在 Boot 入树前设置 `save_root`，手动批次位于 `tools/runtime-intake/review-worlds/`。普通入口用 `review`，单核心入口用 `core-review <批次>`，两种入口均不注入操作。复核旧进度时在独立批次只放一个世界，复制主档、备份和摘要并核对哈希。直接启动 `godot --path game` 使用正式 `user://saves`，不用于隔离试玩。
- [计时](../../game/tests/README.md#如何读首玩计时)在失焦时暂停前台采样，世界仍可生产。按[焦点约定](#焦点与用户桌面)操作，合成输入与真人体验分开记录。下文涉及 `client/`、旧菜单和旧存档服务的示例仅用于旧 Demo。

## 旧 Demo 定向检查

V8 待机耗电与焦点反馈使用 `sh tools/check-factory-energy-feedback.sh` / `.ps1`；完整模式见 [Tools](../../tools/README.md#正式工厂定向检查)。批次根为 `tools/runtime-intake/check-runs/factory-energy-and-focus-feedback-v1/`，旧 E2 父批次仅通过显式 `--legacy-source` 另建隔离副本再复制至 V8，不改原档。状态、自然 Boot、窗口及原生操作证据分列于 [W44](../devlogs/2026-W44.md)。

E1 的定向入口是 `sh tools/check-factory-expansion.sh <mode> <新 batch> [父 batch]`，模式和前置见 [Tools](../../tools/README.md#正式工厂定向检查)。`state / process-read` 为模型显式步，`menu / background-*` 为无窗口正式 Boot，`review / feedback-window` 渲染窗口原图；`feedback` 为同一亲测整改路径的无窗口预检。检查双根位于 `tools/runtime-intake/check-runs/factory-production-expansion-e1/<batch>/`，恢复从成功父批次哈希复制并核对父目录不变；亲测另用 `tools/runtime-intake/review-worlds/factory-production-expansion-e1/`。E1 不迁移 V5，不将自然路线时长当玩家首程时长；窗口和失败记录见 [W43](../devlogs/2026-W43.md)。

基础整合 schema 9 使用 C 与联合首程入口，D1 / D2 分别使用 `check-factory-frontier.sh` 与 `check-factory-grid-controls.sh`。定向模式、亲测批次和新建选项见 [Tools](../../tools/README.md#正式工厂定向检查)。窗口报告须区分合成输入点击和显式模型命令备料，实际玩家亲测与目标平台另记。见 [W45](../devlogs/2026-W45.md)。

## 焦点与用户桌面

- 有窗口验证不得循环调用 `grab_focus()`、强制置顶或在失焦后自动切回。萝卜SAMA切换窗口时停止采样或中断检查，不能抢占桌面来凑前台时长。
- 按 2026-10-08 确认，旧 Demo 三维工厂失焦后继续生产与保存，只取消未完成输入。前台功能驱动仍可停止输入并等待手动切回，但世界会自然推进；其操作超时按驱动活动区间计算，不将后台生产误记为前台测试时长。设备功能默认优先选显式 `background-write` / `background-read` 无窗口入口，不等待原生焦点或注入 focused=true；其他检查的模式与局限以脚本为准。
- 连续前台性能采样仍在失焦时中断，不将功能路径允许后台运行或等待解释为性能采样允许拼接。
- 用户关闭测试窗口后不自动重开；需要连续前台占用的长测，应在用户方便的时段另行安排。中断结果保持未完成，不能把后台时间或短测拼成连续前台通过。

无窗口功能模式只证明真实主循环、权威状态、合成输入路由和独立存读，不渲染截图。结果必须记录 `execution_mode`、实际计时和 `skipped_screenshots`；原生焦点、窗口系统和性能另验。不要简单把 `--headless` 加到依赖 `frame_post_draw` / 原生焦点的旧脚本上，也不把省略截图记为截图通过。新设备入口复用同一 Boot 与输入助手，只在无窗口下跳过绘制等待、截图和原生焦点门禁，固定 60 FPS 限制测试空转占用，不加速模拟。

macOS 的 `open -g` 与运行时 `Window.unfocusable` 组合尚不能作为本项目可靠的不抢焦点渲染入口：10 月 8 日短探针仍记录 98 个有焦点帧，已退出并保留失败。不能仅凭启动参数宣称背景运行成功；要核对实际窗口焦点与画面，未经验证不反复启动此路线。截图复核可保留为单独短时任务，批次事实见 W41。

## 核心机制

Godot 4 的 `--script` 参数接受一个 `extends SceneTree` 的 GDScript，**它会替代工程主循环**：

```bash
repo_root="$PWD"
"$GODOT" --path "$repo_root/client" \
  --script "$repo_root/tools/runtime-intake/YYYY-MM-DD-topic/my-check.gd" \
  --no-header
```

- `--path client` 加载完整工程上下文：全局类（`class_name`）、输入映射、工程设置全部可用，脚本里可直接 `preload("res://scenes/boot/Boot.tscn")`。
- 脚本自己决定做什么、何时 `quit(exit_code)`；exit code 即检查结果（0 过 / 1 挂）。
- 有窗口运行可渲染可截图；加 `--headless` 则无渲染（快，适合纯逻辑断言，**不能截图**）。

## 标准流程

1. **先导入**（新增素材 / 场景 / 脚本后必做，否则资源缺失）：
   `"$GODOT" --headless --path client --import --quit --no-header`
2. **纯逻辑断言**用 `--headless` 跑（快）；**需要截图**的用有窗口跑。
3. 将输出写入日志，核对退出码并定位真实错误；仅排除已确认的 macOS `ret != noErr` 噪声：
   `rg '^(SCRIPT ERROR|ERROR:)' log | rg -v 'Condition "ret != noErr"'`
4. 一次性检查脚本放仓库内忽略提交的 `tools/runtime-intake/YYYY-MM-DD-<topic>/`；形成稳定通用回归价值后，再迁入正式 `scripts/` 或客户端检查入口。
5. 自动检查、临时验证和人工复测存档一律放在仓库内忽略提交的 `tools/runtime-intake/`，不得写入 `/tmp`、系统临时目录或工作区外：自动运行使用 `check-runs/<topic>/`，稳定人工档使用 `review-worlds/current/` 或 `review-worlds/<topic>/`，专题正式入口也可继续使用同批次 `save-root/`。开跑前可清理自己的隔离目录，但通过后不得删除最终主档 / 备份档；纯破坏性 / 迁移失败测试使用独立子目录并可清理，任何测试都不得覆盖正式 `game/` 的 `user://saves/<world_id>/` 或旧 Demo 的 `user://saves/slice/`、`user://saves/factory/`。
6. 截图落到 git 忽略的 `assets/art-intake/<日期>-<主题>-preview/`，供人工 / 视觉复核，结论记入当周周志。多图可以用 `./scripts/create-screenshot-contact-sheet.sh <output.png> <inputs...>` 生成带编号联系表辅助导航，但视觉结论必须按任务风险审阅足够的原生尺寸截图；联系表不能替代文字、材质、构图和整体观感判断。

## 脚本骨架模板

```gdscript
extends SceneTree

const BootScene := preload("res://scenes/boot/Boot.tscn")
const BATCH_DIR := "tools/runtime-intake/YYYY-MM-DD-topic"
const SHOT_DIR := "/绝对路径/assets/art-intake/YYYY-MM-DD-topic-preview"

var failures: Array[String] = []

func _init() -> void:
	# 构造期不做事，等树就绪后再执行
	call_deferred("_execute")

func _execute() -> void:
	await _run()
	if failures.is_empty():
		print("My checks passed.")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, context: String) -> void:
	if not condition:
		failures.append(context)

func _run() -> void:
	# 1. 清基线（如删存档文件，保证从新档开始）
	# 2. 走真实入口链路，不直接实例化内部场景：
	var boot := BootScene.instantiate()
	var repo_root := ProjectSettings.globalize_path("res://").path_join(
		".."
	).simplify_path()
	boot.slice_save_catalog = SliceSaveCatalog.new(
		repo_root.path_join(BATCH_DIR).path_join("save-root")
	)
	root.add_child(boot)
	await process_frame
	var menu := boot.startup_menu as StartupMenu
	menu.new_game_button.pressed.emit()
	await process_frame
	menu.world_name_input.text = "专项复核世界"
	menu.create_world_button.pressed.emit()
	await process_frame
	# 3. 拿到世界引用后逐项断言……
	# 4. 验证通过后保留最终隔离存档，供萝卜SAMA直接载入复核

func _screenshot(file_name: String) -> void:
	await process_frame
	await process_frame  # 等两帧确保画面已渲染
	var image := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	image.save_png(SHOT_DIR.path_join(file_name))
```

## 常用手法

- **真实入口链路**：从 `Boot` 实例化，先注入独立 `SliceSaveCatalog` 根，再用“新游戏 → 输入名称 → 创建并进入”或“载入存档 → 选择世界 → 载入”按钮信号进入游戏；只按 `new_game_button` 现在仅打开世界列表，不会直接实例化世界。不要绕过入口直接搭内部场景（那验证不了 wiring）。
- **输入模拟**：`Input.action_press("move_up")` → 若干 `await physics_frame` → `Input.action_release(...)`，走真实物理与动画路径。**用完必须 release**，Input 状态跨段残留。
- **传送 + 真实交互结合**：跨图赶路可以直接设 `player.position`（省时），但被验证的机制本身（交互、碰撞、放置）必须走真实路径。
- **位置里程碑而非定帧计时**：断言"走到某处"用位置条件 + 帧数上限兜底；固定帧数在高刷新率下失真（W29 经验）。
- **模型时间与运行时钟分别验证**：显式传入时间可以定向验证配方、守恒与状态推进，但不能证明实际主循环没有丢失活动时间。持续验证需同时记录单调墙钟、暂停 / 失焦时段、模型已推进时间与待处理余量；不得用加速模型检查替代真实持续生产。
- **存档闭环**：同脚本内 `boot.free()` → 再实例化新 `Boot` 走"载入存档"，可验证读档还原；要更严格的进程隔离就分两次 godot 调用（存档进程 + 读档进程），断言中间落盘 JSON。
- **人工复核存档**：自动链可以在启动时删除自己上一次的隔离目录，结束时必须停在最有复核价值的通过状态并保留存档。若一个包需要人工检查多个互斥状态，为每个状态使用独立隔离目录；报告目录、载入后预期状态和是否保留备份档。
- **截图时机**：状态就位后 `await process_frame` 两次再抓 `root.get_texture().get_image()`；相机跟随玩家时把玩家挪到构图点即可控制取景。
- **窗口分辨率**：`--resolution WxH` 控制窗口；注意 Retina 下帧缓冲是物理像素（截图尺寸 ≠ 逻辑窗口尺寸），验证拉伸/填充行为时按物理像素取样四角与中心颜色。

## 踩过的坑（案例索引见 W29 周志）

1. **帧时序**：父节点 `_physics_process` 先于子节点跑——世界根用玩家"上一帧"位置算目标格，断言前多 `await physics_frame` 一两帧。
2. **自占几何**：放置类校验会被玩家自己的碰撞盒挡住——测试里让角色走过头就会"自己挡自己"，这是规则正确而非缺陷；断言前算清脚部盒与目标区域的间隙。
3. **物理查询上下文**：`direct_space_state.intersect_shape` 在 `_physics_process` 上下文调用安全；别在树外或构造期调。
4. **`--headless` 无渲染**：截不了图；只在纯逻辑断言时用它提速。
5. **测试脚本类型转换**：`Array[Vector2i]` 等 typed array 的比较/转换在脚本里容易 parse error，逐元素断言更稳。
6. **噪声过滤**：当前 macOS `Condition "ret != noErr"` 已确认是系统证书查询噪声；不要据此忽略所有证书相关错误。其余 `SCRIPT ERROR` / `ERROR:` 与检查失败均须核对。
7. **信号驱动的按钮**：`button.pressed.emit()` 可以验证信号后的业务连接，但不覆盖鼠标命中、遮挡、焦点和禁用状态；与真实输入及用户亲测分别记录。

## 断言与产物规范

- 失败收集进数组、最后统一 `push_error` 并 `quit(1)`；调用侧同时核对退出码与 `SCRIPT ERROR` / `ERROR:` 日志，因为脚本解析失败可能返回 0。只精确排除已确认的平台噪声，不忽略真实错误。
- 每包验证的断言数、截图文件名、结论写入当周周志；截图目录不入库（`art-intake` 已忽略），复核图（放大对比等）用完即删。
- 自动化产生多张截图时保留原图；联系表用于快速定位，最终判断按风险直接检查必要原图，不设置单会话图片张数上限。
- 调用侧按场景设置超时；普通窗口检查保持短时，真实生产 / 长测明确时长、进度和取消路径。长测不能因用户失焦而自动抢回窗口，不能将超时或中断写成通过。

<a id="正式三维工厂验证路由"></a>

## 旧 Demo 三维工厂验证路由

工厂已接入同一 Boot，旧示例的 `SliceSaveCatalog` 注入不足以隔离全部存档；还须在加入场景树前设置 `boot.factory_save_root`。基础工厂使用 `factory-foundation-v1` 的 `check-runs/` / `review-worlds/`，操作与截图规则见[首包专题](../features/factory-foundation-and-persistence-v1.md)；勘探工厂的电力与发现检查分别归入 `factory-power-v1` / `factory-discovery-v1`，同样隔离两个根，具体批次与原图见 W39 周志。

临时前台诊断若需要“点击开始”准备页，复用 `client/scripts/checks/factory_diagnostic_gate.gd`，不要复制窗口初始化代码：

```gdscript
var gate := preload("res://scripts/checks/factory_diagnostic_gate.gd")
if not await gate.wait_for_start(self, "异星催化 · 诊断准备", "本次负载、时长与取消条件"):
	quit(1)
	return
await super._run() # 仅在派生诊断脚本中进入原检查流程。
```

准备页保持最大化，不同时写入小窗口尺寸；仅在准备页使用自适应铺满，结束时恢复原内容比例与关闭策略。显示按钮前检查原生窗口、实际渲染图像和控件布局已同步，并跨渲染帧确认尺寸稳定；尺寸同步上限 5 秒，按钮开放后等待点击上限 180 秒，均为失败上限而非固定显示延时。关闭、超时或 headless 调用返回 false，调用方必须终止诊断；共用准备页不自动进入正式 Boot。`ViewportTexture.get_size()` 带有拉伸变换，不能替代 `get_image().get_size()` 的实际像素证据。准备页验证不算正式 Boot、工厂画面或性能验收；正式检查仍按原有路径与预算执行。

- `tools/check-factory-foundation.sh` 的 `state` / `clock` / `view-state` / `interruption` / `process` / `legacy` / `scale` / `scale-process` / `scale-merge` 为无窗口检查；`boot` / `operation-write` / `operation-read` / `performance` / `sustained` 会开窗口。`clock` 使用隔离 Boot 与真实停顿，焦点和弹窗按钮信号注入单列；`interruption` 检查准备 / 采样中断，不算性能通过。各模式单独运行，Godot 可由既有 `GODOT_EXE` 指定，不自动安装。
- `performance` / `sustained` 依赖 `scale` 生成的满载快照；后者另外用正式命令生成空物料工程线再真实生产。负载供给必须明确标记，不能进入普通新世界选项。
- 完整与中断采样均保留帧记录、逐帧模拟耗时、模拟步、保存耗时及采样分辨率；中断原因单列 `focus_lost` / `window_closed` / `focus_unavailable`。旧批次缺失的字段不能据新格式补猜；中断记录不计作完整性能通过。
- 正式检查中的逐帧模拟耗时只围绕 `model.advance`，不代表整帧 CPU 或 GPU。额外视口 CPU / GPU 与节点处理计时来自单列的一次性诊断；GPU 全零读数记为不可用，分位数不能直接相加或相减来推算未测开销。临时同步开 / 关对照须保留设置、恢复过程和中断边界，不改写正式验收结果。
- `--gpu-profile` 与 `viewport_set_measure_render_time` 是不同层级的诊断开销：分项采样须与关闭分项的同状态段对照，预算结论回到无额外 GPU 时间戳的正式帧采样。GPU / CPU 原始时间戳单位应结合当前引擎实现和实际读数核对，不能凭接口名称猜单位；本机 Godot GPU 原始值按纳秒、CPU 按微秒处理。本次固定构建的 [Metal 时间戳实现](https://github.com/godotengine/godot/blob/5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88/drivers/metal/rendering_device_driver_metal.cpp) 清零查询结果，与本机内置接口不可用现象一致；不代表 Metal 本身无法测量。使用 Instruments 的原生 GPU 轨迹与该接口分开记录，并单列采样干扰时段。
- Instruments `Metal System Trace` 即使附加单个 PID，也可能含共享 GPU / 显示事件；分析先按目标 PID 筛选，再对并行通道与层级重叠区间求并集，不能简单累加。记录轨迹自身起止时间并对应生产段，区分采集与后续整理开销；drawable 等待可与 GPU 执行重叠，不能用分位数相减解释等待原因。
- 呈现回调抵达时间、drawable 的实际呈现时间和命令完成时间分别记录；先核对时钟基准，再关联对象。Surface ID、Drawable ID、队列 ID 或合成 seed 不因数值重合就视为同一身份；无标识等待事件不能据时间先后证明回收因果。已验证方法及反例见 [Metal 呈现诊断记录](factory-metal-presentation-review-20260912.md)。
- 隔离诊断构建按源码 / 补丁清单、revision 和二进制 SHA-256 关联样本；相同版本字符串不能证明二进制相同。分析器须显式覆盖该版新增事件，旧事件检查通过不代表新分段已验证。成对区间与 fence / command 生命周期先校验再计时，指针复用不跨生命周期关联；信号编码请求不等于 GPU 完成，延迟回调不强归相邻绘制帧，嵌套跨度不重复累加。
- 第二版固定源码的捕获在删除 RenderingServer 后、删除 DisplayServer / RenderingDevice 前 flush；捕获末尾仍存活的 fence 单列为未观察到析构，不据此伪造 free 或宣称完整释放验证通过。捕获内销毁后继续使用、未销毁就复用地址仍失败。drawable 数值编号 0 不能单独判定空获取，应同时核对该版记录的 texture 与实际调用语义。
- `check-client` 默认只做静态检查；Shell / PowerShell 的 Godot 路径已纳入工厂 `state` / `save` / `clock` / `view_state` / `power` / `discovery` / `statistics`，不因此覆盖全部跨进程、规模、原生窗口或持续性能模式。具体执行范围以脚本与当批日志为准。
- 操作存读使用同一唯一 batch 的两个独立进程；同一进程销毁再建 Boot 只作为较窄的恢复证据。旧世界入口 / schema 回归继续独立执行。
- 2026-09-09 已补单调时钟、准备 / 采样中断和规模定向证据；窗口计时、原生保存返回 / 重进及后台长测已有通过记录，前台性能仍待诊断与完整重跑。时钟一致性按同一已处理帧边界比较墙钟与“推进 + 余量变化”；原始帧、模拟步和保存记录分别保留，注入故障 / 保存与正常自动保存须区分。批次事实见 [W37 周志](../devlogs/2026-W37.md)。

- 2026-09-12 系统关闭保存与独立 Boot 重进已补 17 / 15 项证据。内置 Metal GPU 时间接口仍不可用，但已取得有效原生 Metal 轨迹并完成时钟 / 对象与源码审计；60 FPS 对照未改善，原配置短测仍超预算。准备页修正、生产视图回归与原图已分别验证；9 月 13 日原诊断方案获授权，源码和 SCons 已落盘；预检缺少的三项依赖已补充授权并隔离安装，两版隔离构建及第一版多批次对照已完成，CPU 获取 / 编码 / 提交顺序已验证，但基线波动仍未收口。9 月 25 日第二版离线分析与首轮窗口配对已完成，本次快绘制样本未复现历史持续慢帧，标记开销与性能根因仍待确认；详见 W37 / [W39 周志](../devlogs/2026-W39.md)和呈现诊断记录。

- 2026-09-25 接续：正式版本原配置短测通过，四档长测首档 `focus_lost` 后停止，完成档位为 0；完整 Shell Godot 套件首次沙箱执行遇到 FreeType 字体错误，入口正确失败，经授权在主机按同一隔离流程重跑 74 个入口（含导入）全部通过。保留两次日志，不新增字体错误忽略项，也不把主机无窗口通过当成四档长测或 Windows 验收；证据见 [W39 周志](../devlogs/2026-W39.md)。

- 2026-09-25 后续：收到明确开始通知后，正式版本四档各 450 秒前台长测完成，29 项检查通过、无失焦，60 次采样内自动保存成功；批次 `performance-1790317200-22165` 的四张阶段起始原图已审阅。此独立完整批次关闭本机持续性能缺口，不拼接前次中断，也不替代窗口故障反馈、Windows 或用户亲测；明细仍见 W39 周志。

- 同日 `menu-review-20260925-a` 已补备份 / 坏档 / 未来版本、独立持锁进程阻断与显式恢复、旧二维载入界面：55 项通过、11 张原图已审阅，合成输入与原生 / 用户亲测分列。独立亲测入口及路径见[首包亲测交付](../features/factory-foundation-and-persistence-v1.md#用户亲测交付)，本机证据齐备不替代体验确认或 Windows 验收。

- D2-A / D2-B 已增加 `tools/check-factory-power.sh` 和 `tools/check-factory-discovery.sh`，模式、固定夹具目录和跨进程顺序见 [Tools](../../tools/README.md#正式工厂定向检查)。发现窗口使用加速生产的分段夹具与合成输入，不能拼成自然玩家全路径；完整统计页、自然发现循环和窗口尺寸全覆盖仍属 D3。上述 74 入口全套与四档长测发生于 D1–D2 代码变更前，适用于当时的基础工厂，不代表最新 schema 2 全量或性能通过。

## 统计性能准备与对照

统计性能的 V5 准备与恢复入口见 [Tools](../../tools/README.md#正式工厂定向检查)和 [D4 方案](../planning/factory-d3-exit-and-d4-validation.md)。`prepare-v5` 从成功 C 完成态的只读副本开始，以真实碰撞行走和近身空载配置开放 G4，再显式推进 600 秒填满历史；`verify-v5` 在正式 Boot 三份独立双根中冻结首帧、比较全快照，按相同 900 步比对终点。它们是准备 / 状态证据，不是自然玩家路径或性能验收。

工程规模使用独立的 `tools/check-factory-engineering.sh` / `.ps1`，模式与参数见 Tools，边界见 [工程合同](../architecture/factory-engineering-scale-v1.md)。批次根为 `tools/runtime-intake/check-runs/factory-engineering-scale-v1/<new-batch>/`，窗口原图在 `assets/art-intake/<date>-factory-engineering-preview/<batch>/`。全部子检查消费成功父批次的哈希副本，核对完整父目录未变；运行代码指纹与状态兼容指纹分开记录，后者严格核对正式 factory / data / boot 脚本及固定布局，增加独立读检查不会使旧世界被改写。旧负载批次缺少产物完成时哈希时，只允许明确标记消费时补采，不能伪称原批次已记录。`prepare` 的全局放置、碰撞行走与显式模型时间属于工程准备；`short-window` 才使用真实前台时钟，手动开始、四档各 12 秒且失焦停止，不替代 S1 四档各 450 秒。`sustained` 是 S1 原四档入口，仍须取得本批授权并手动开始；`workload-check` / `sustained-preflight` / `sustained-interrupt` 分别核对计数、真实自动保存与中断，不作前台成绩。`workload.json` 保留逐设备事件所在步区间、保守最大无事件间隔、每秒加工状态及带 / 附件占用；`result.json` 逐档列自动保存与设备计数。原始样本的 `sampling_context.start_usec` 与自动保存 `at_usec` 可对齐保存慢帧；不删尖峰。

`interrupt-v5` 注入失焦 / 关闭信号，验证采样中断与后续阶段终止，不声明原生切窗覆盖。`window-v5` 才承担三段各 45 秒的前台对照，准备页须手动开始、失焦即停止；保存尖峰计入帧统计，并检查样本内自动保存和两类产品实际入仓。父批次 / 准备产物 / 代码哈希一致才可派生，每次新 batch；不复用消耗后的恢复目录。启动前核对本批授权，不自动重开。PowerShell 入口已补齐但尚未实跑，不能以本机 Shell 通过代签平台验收。

## 分流 / 汇合定向入口

A 专题使用 `sh tools/check-factory-routing.sh`，模式及参数见 [Tools](../../tools/README.md#正式工厂定向检查)。`state/process-read/menu` 检查状态、文件与菜单；`background-write/background-read` 经正式 Boot 从当前新勘探普通零库存世界自然建线（A 原证据为 V4，B 后新建为 V5），真实主循环与合成控件输入，不注入生产时间或物料，无截图。`review` 从成功 write 的哈希核对副本启动短窗口，补最小面板、模型、旋转预览及自然行走证据；不能用状态断言代替原图。

批次根为 `tools/runtime-intake/check-runs/factory-conveyor-routing-v1/`，原图根为 `assets/art-intake/2026-10-08-factory-conveyor-routing-preview/`；亲测根另用 `tools/runtime-intake/review-worlds/factory-conveyor-routing-v1/`。旧 schema 2 / 3 可以原规则继续，升级为独立显式操作。恢复会继续生产并保存，只消费一次；需重试时保留失败报告，用可追溯、哈希一致的未消费起点建立新批。

10 月 12 日增加 `background-preview/preview <新 batch>`：从正式 Boot 新建普通世界（当时为 schema 4，B 后新建为 V5），通过精确坐标 / 放置按钮信号构建相邻拓扑，合成鼠标、R / Esc 验证诊断与弯道拖铺取消。暂停下检查几何与布局，无生产 / 行走 / F / Tab 通过声明；结果单列实际输入范围。窗口原图在 `assets/art-intake/2026-10-12-factory-routing-connections-preview/`。只读前后快照固定同一 sequence 比较，自动保存实际发布序号另外记录，不能把文件序号推进误判为预览修改世界。

## 准入口定向入口

B 使用 `sh tools/check-factory-admission.sh`，模式及参数见 [Tools](../../tools/README.md#正式工厂定向检查)。`state/process-read/menu` 验证 V5 权威配额、坏档 / 原档保护及 4→5 菜单；`background-write/background-read` 由正式 Boot 普通零库存世界自然筛料、拾样 / 试制、定量 4 件。第三件送出 / 第四件半程且停止接收时保存，独立 read 只再送一件，再启用不重置，显式重置后续产。合成输入、精确放置 / 下拉候选与真实主循环计时分列，不注入物料 / 解锁 / 人物位置或加速。

`review` 从哈希核对的未消费起点副本启动短窗口：暂停恢复、F / Tab、普通 / 最小面板、模型与 R 预览原图；不声明执行自然生产或配置提交。结果的 input 按模式填写，不能沿用完整驱动能力表冒充执行证据。运行根 `tools/runtime-intake/check-runs/factory-item-admission-v1/`，原图 `assets/art-intake/2026-10-12-factory-item-admission-preview/`，用户副本另放 `tools/runtime-intake/review-worlds/factory-item-admission-v1/`。新建默认 V5，旧 2 / 3 / 4 原规则继续与各级升级分别选择；已消费 read 保留，不重复作为原 write 检查点。亲测入口及待验范围见[准入口专题](../features/factory-item-admission-v1.md#playtest)。

## 两原料组合定向入口

C 使用 `sh tools/check-factory-combination.sh`；完整模式 / 参数见 [Tools](../../tools/README.md#正式工厂定向检查)。`geometry` 为构造几何；`state/process-read` 为声明来源的严格快照与显式固定步重放。`background-write` 才承担普通空世界的自然 C0–C3，`background-read` 和 `background-complete-read` 分别承担两次独立 Boot 继续；不以状态夹具补签自然路径。检查只读跟踪连续固定步上的富集 batch、制剂整批投入及 G4 放行，采样跨步时清除未完成来源链，不从稀疏库存统计猜测来源。

每个模式都使用新 batch。恢复 / 故障 / review 指定成功父批次，由 runner 复制输入并记录 SHA-256；禁止覆盖、消费原父档或以失败父结果继续验收，子结束后复核父目录未变。运行根为 `tools/runtime-intake/check-runs/factory-conveyor-combination-v1/`，原图为 `assets/art-intake/2026-10-17-factory-conveyor-combination-preview/`，亲测另用同专题 `review-worlds/`。`review` 先证明暂停下镜头 / 面板只读，再在独立子档中用真实回收、返料和短时自然推进演示末件堵塞 / 修复 / 8/8；该短段不是重新完成全程。Godot 日志使用绝对仓库路径，退出码、脚本断言与日志错误共同决定通过；不忽略字体或脚本错误。


## E2 能源定向入口

`tools/check-factory-energy.sh` / `.ps1` 复用带全目录哈希核对的 runner，独立批次根为 `tools/runtime-intake/check-runs/factory-production-expansion-e2/`。固定步与自然时钟模式、父批次要求见 [Tools](../../tools/README.md#正式工厂定向检查)。无窗口自然链从普通零材料 E2 经第二炉、P 备建、C 冷启动，再独立恢复扩为 D；开关对照各消费同一个成功 D 父档的副本，不能拿两个不同起点比较产出。状态检查中的人物定位、固定步及孤立边界夹具不计为 Boot 行走或自然生产。

有窗口原图使用 `assets/art-intake/2026-10-23-factory-energy-e2-preview/<batch>/`。启动前核对本批授权；用户关闭则终止，不自动重开。E1 显式复制检查包含完整旧字段、原档字节与来源哈希，不能只验证菜单中出现第二条记录。Windows 暂缓仍单列。
