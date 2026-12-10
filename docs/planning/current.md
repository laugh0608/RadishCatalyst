# Current Plan

更新时间：2026-12-08

## 当前阶段

**正式项目已从 Demo 层重置。** 同仓库新建 `game/` 作为唯一产品线；`client/` 降为旧 Demo 对照线，已验证的模拟内核与核心玩法吸收后归档。详细边界、三步迁移和第一里程碑见 [Formal Project Reset V1](formal-project-reset-v1.md)。

旧 Demo 的 E 整段收口记录已归档到 [Current Plan 2026-11-28](../archive/planning-demo-v1/current-plan-2026-11-28.md)，不再作为当前开发入口。

## 当前顺位

1. **Step 1 结构定稿**：重置文档、`game/README.md`、`legacy/README.md`、`game/` 空骨架。已落地。
2. **Step 2 内核吸收**：内核 13 文件、schema v1 / store、灰盒 3D 首程已通过（20 / 18 / 7 / 14 项，含窗口截图）；美术方向 A「精密工程套件」已确认，Blender 5.2.5 → GLB → Godot 4.7 管线探针通过；核心 L1 已由萝卜SAMA确认（19,116 三角形、5 材质、16 口、开口铲斗式端口托盘 + 三角挡板 + 底面 V 方向楔、无横向条、底边贴地、MSAA 4x），作为 A 精细档基线；核心 L2 程序化材质首版与 L2-b 共享 trim / decal 候选已完成（L2-b：2K 共享 atlas、2 材质、24 个贴花面、C2 21 / 16 / 近景 Godot 证据，未定稿），并已由萝卜SAMA保留。精炼炉 L1 候选与共享 atlas 跨设备复用测试已完成（7,948 三角、2.671 × 3.0 × 2.77、西 2 进 / 东 2 出、L1 5 材质 / 共享 atlas 2 材质；Godot 节点、材质与 C2 21 / 16 / 10 + 同族比例证据），未定稿。共享 atlas 的材质语言成立，但核心专属烘焙的磨损 / 板缝 / AO 在新 UV 上错位，L2 定稿需决定设备无关 trim 或逐设备再烘焙。下一步决定 L2 atlas 定稿或补采集器 / 工程师；Gate 1 仍未整门通过，资产未进正式路径。
3. **Step 3 归档旧线**：`client/`、旧 2D 检查、旧 2D 资产移入 `legacy/`；更新脚本、文档与根入口。

探针与精炼炉 L1 证据见 [W49 周志](../devlogs/2026-W49.md)。灰盒首程的工程骨架已成立；美术方向 A 已确认，精炼炉 L1 候选已出，世界观、建筑 / 放置与正式任务内容仍未定。

## 第一里程碑

极简核心 + 10–15 分钟垂直切片：干净启动 → 新档 → 采集 / 加工 / 发电 / 扩建 → 保存 / 读档。

退出条件：

1. `game/` 不 import `client/`，旧 Demo 仍可回查。
2. 内核 parity 通过：物料守恒、存读档、电力账、物流吞吐。
3. 新 UI、新任务层、新存档 schema 独立工作。
4. 切片可完整走通，保存后能继续。

## 本阶段边界

- 在本机 macOS 的 Godot 中完善内核、玩法、存读档和桌面交互。功能完善、准备正式发布并转入长期维护时，再集中做 Windows 导出与原生验收。Windows 仍是首发目标，Linux 支持范围届时按实际发行目标决定。

开发只用本机 macOS，优先完成当前可做的功能。本机不再提供 Windows / Linux UTM 虚拟机，待相应机器到位后再做原生兼容验收。特殊验证可用 Docker，移动端可复用本机已有的 Android / iOS 模拟器。每轮先检查可用空间，结束或中止后清理本轮容器、测试卷、绑定挂载目录中的测试数据，以及模拟器里的测试应用、数据和临时文件。保留共享卷、宿主原文件和已有模拟器。

- `game/` 运行时禁止 import `client/` 或 `legacy/`。
- 旧二维、ARPG 战斗 / 任务、旧 codec、旧资源不进入正式项目。
- 不做 D1 / D2、多人、完整科技树、正式美术量产；旧 3D 原型只作占位。
- `client/` 在 Step 2 通过前不移动；旧 schema 只作测试夹具。
- 启动 Godot、安装依赖、打包、推送和发布仍须另行授权。

## 入口

- [Formal Project Reset V1](formal-project-reset-v1.md)
- [Formal Art Bible V1](../design/formal-art-bible-v1.md)
- [Formal Art Proof Plan V1](../design/formal-art-proof-plan-v1.md)
- [Game README](../../game/README.md)
- [Legacy README](../../legacy/README.md)
- [Daily Start](daily-start.md)
