# Daily Start

更新时间：2026-12-02

## 启动读取

先检查 `dev` 工作区并遵循 `AGENTS.md`，再读 [Current Plan](current.md)、[Formal Project Reset V1](formal-project-reset-v1.md)、[Game README](../../game/README.md) 和 [Legacy README](../../legacy/README.md)。旧 Demo 细节只在回查时展开 [W48 周志](../devlogs/2026-W48.md) 与[归档的 Demo 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)。

## 当前交接

Step 1 / 2 的工程骨架已完成：内核 13 文件、schema v1 / store、灰盒 3D 首程（Boot 新游戏 / 继续、预置铁矿线、C2 相机、中文 HUD、5 步任务、F5 保存）。headless setup 7/0、scene 14/0、kernel 20/0、save 18/0；窗口截图在 `assets/art-intake/2026-12-02-graybox/`。证据见 [W49 周志](../devlogs/2026-W49.md)。

下一步：美术方向 A「精密工程套件」已确认；Blender 5.2.5 → GLB → Godot 4.7 管线通过，核心 L1 已由萝卜SAMA确认（19,116 三角形、5 材质、16 口、开口铲斗式端口托盘 + 三角挡板 + 底面 V 方向楔、无横向条、底边贴地、MSAA 4x + FXAA），作为 A 精细档基线；核心 L2 程序化材质首版已完成（4 套 BC/N/ORM、Warning emission、Godot 绑定通过），视觉增量偏克制、未定稿。下一步 L2-b trim/decal 或正式 AI/CC0 贴图，再补精炼炉 / 采集器 / 工程师；资产未进正式路径。通过后做 L2 材质 pass 或进入精炼炉 / 采集器 / 工程师；规范见 [Formal Art Bible](../design/formal-art-bible-v1.md)，门禁见 [Formal Art Proof Plan](../design/formal-art-proof-plan-v1.md)。

## Step 2 顺序

1. 已通过：`game/tests/kernel_probe.gd` 的 base / integrated / codec headless 探针（20 项）。
2. 已收窄：运行时内核在 `game/scripts/core/`（13 个文件）；旧 codec 只留 V1 / V9 与必要 validator，作为 `tests/legacy_save/` 测试夹具。
3. 已通过：`game/tests/save_probe.gd` 的正式 schema v1 + store（18 项），覆盖创建、保存、读回、继续与备份恢复。
4. 已通过：灰盒 3D 首程（`slice_setup_probe` 7/0、`slice_scene_probe` 14/0、6 张窗口截图）。
5. 下一步：Gate 1 精细度校准（美术方向 A）、建筑 / 放置、任务内容；之后再判断 Step 3 归档 `client/`。

## 边界与验证

- `game/` 运行时禁止 import `client/` 或 `legacy/`；旧代码只通过提取加测试进入。
- `client/` 在 Step 2 通过前不移动；旧 schema 只作测试夹具。
- 启动 Godot、安装依赖、打包、推送和发布仍须另行授权。
- 文档执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 和 `git diff --check`；Step 2 起增加 `game/` 的静态与 headless 检查。
- 探针命令：`/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/kernel_probe.gd`；同目录还有 `save_probe.gd`、`slice_setup_probe.gd`、`slice_scene_probe.gd`。窗口截图用 `slice_window_probe.gd`，启动窗口前先告知。结果见 [W49 周志](../devlogs/2026-W49.md)。
- 旧 Demo 的玩家体验证据仍以 [W48 周志](../devlogs/2026-W48.md) 为准；正式项目的第一份玩家证据来自新切片试玩。

## 回查

- [归档的 Daily Start 2026-11-28](../archive/planning-demo-v1/daily-start-2026-11-28.md)
- 旧 Demo 的 D1 / D2 隔离入口与证据见 [W48 周志](../devlogs/2026-W48.md) 与归档快照。
