# Current Plan

更新时间：2026-12-12

## 当前阶段

**正式项目已从 Demo 层重置。** 同仓库新建 `game/` 作为唯一产品线；`client/` 降为旧 Demo 对照线，已验证的模拟内核与核心玩法吸收后归档。详细边界、三步迁移和第一里程碑见 [Formal Project Reset V1](formal-project-reset-v1.md)。

旧 Demo 的 E 整段收口记录已归档到 [Current Plan 2026-11-28](../archive/planning-demo-v1/current-plan-2026-11-28.md)，不再作为当前开发入口。

## 当前顺位

1. **Step 1 结构定稿** 已完成。
2. **Step 2 内核吸收与灰盒首程** 正在进行。[主动扩建](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)沿用[低位进料台与受遮人物轮廓](../features/factory-first-journey-guidance-v1.md#灰盒设备与物流视线)。新档玩家[选择回程带走法](../features/factory-first-journey-guidance-v1.md#主动接通核心北侧收料带)，原扩建档保持已接通。[接带版人工试玩](../devlogs/2026-W50.md#first-return-pace)到并网约 4 分 5 秒，已人工复核并网后继续。放炉前继续仅有自动证据。并网后可选[样本工艺](../features/factory-first-journey-guidance-v1.md#并网后的可选样本工艺)，[独立副本试玩](../devlogs/2026-W50.md#catalyst-first-play)约 74 秒见到首份催化剂入仓。投产后可[改装制剂机、打通外矿道并带回富晶](../features/factory-first-journey-guidance-v1.md#用催化剂打通外矿道)。[两矿自动复核](../devlogs/2026-W50.md#first-outer-passage)已通过。下一步优先验证开路与返程的真人体验，保留现有生产速度，按[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)复核完整 10–15 分钟体验。
3. **Step 3 归档旧线** 等 Step 2 的内核对照、完整试玩与续档验收通过，再移动旧客户端、二维检查和资源，更新脚本与文档。

美术方向 A「精密工程套件」与核心 L1 已确认。L2-b 和精炼炉 L1 仍是候选，共享图集复用时存在磨损、板缝和环境遮蔽错位，资产未进正式路径。[W49 记录](../devlogs/2026-W49.md) · [Gate 1 范围](../design/formal-art-proof-plan-v1.md)

灰盒可用占位资源。先处理妨碍看清端口、朝向和建造反馈的问题。试玩后再决定贴图方案与采集器、工程师小样的顺序。正式资产仍须通过原美术验收。世界观和正式任务内容尚未定稿。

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
