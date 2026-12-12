# RadishCatalyst Formal Project

这是正式项目的 Godot 4.7 工程，唯一产品线。旧 Demo 在仓库根 `client/`，仅作对照；内核提取通过后移入 `legacy/`。

## 运行

```bash
godot --path game
```

启动 Godot 前按项目约定告知萝卜SAMA。

## 结构

- `scenes/boot/`：正式 Boot。
- `scenes/world/`：灰盒首程世界。
- `scripts/core/`：正式运行时内核（13 个文件，从旧 Demo 收窄）。
- `scripts/save/`：正式 schema v1 与原子存档事务。
- `scripts/world/`：灰盒产线、相机、交互与 5 步任务。
- `scripts/view/`、`scripts/ui/`：后续正式视图与 UI（占位）。
- `data/`：物品、配方、建筑、研究、任务数据。
- `assets/`：正式美术资产；旧 3D 原型只作占位。
- `tests/`：内核 / 存档 / 灰盒探针；`legacy_save/` 为旧 codec 测试夹具。

## 规则

- 运行时禁止 import `client/` 或 `legacy/`。
- 内核从 `client/scripts/factory` 提取，带测试；不复制旧 UI、场景或旧存档 codec。
- 新美术、新任务、新 UI、新内容从这里开始。
- 第一里程碑：极简核心 + 10–15 分钟垂直切片，见 [Formal Project Reset V1](../docs/planning/formal-project-reset-v1.md)。

## 当前状态

Step 2 灰盒首程已可玩：Boot 新游戏 / 继续，预置铁矿线，C2 跟随，中文 HUD，5 步任务与 F5 保存。headless setup 7/0、scene 14/0、kernel 20/0、save 18/0；窗口截图在忽略目录 `assets/art-intake/2026-12-02-graybox/`。美术方向 A「精密工程套件」已确认，Blender 5.2.5 → GLB → Godot 4.7 探针通过；核心 L1 已由萝卜SAMA确认（19,116 三角形、5 材质、16 口、开口铲斗式端口托盘 + 三角挡板 + 底面 V 方向楔、无横向条、底边贴地、MSAA 4x），作为 A 精细档基线；核心 L2 程序化材质首版与 L2-b 共享 trim / decal 候选已完成（L2-b：2K 共享 atlas、2 材质、24 个贴花面、C2 21 / 16 / 近景 Godot 证据，未定稿），并已由萝卜SAMA保留。精炼炉 L1 候选与共享 L2-b atlas 跨设备复用测试已完成（7,948 三角、2.671 × 3.0 × 2.77、西 2 进 / 东 2 出、共享 atlas 2 材质；Godot 节点、材质与 C2 21 / 16 / 10 + 同族比例证据），未定稿；材质族成立，但核心专属烘焙的磨损 / 板缝 / AO 在新 UV 上错位，L2 定稿需决定设备无关 trim 或逐设备再烘焙。资产未进正式路径。下一步按[当前顺位](../docs/planning/current.md#当前顺位)验证灰盒扩建与续档。证据见 [W49 周志](../docs/devlogs/2026-W49.md)。
