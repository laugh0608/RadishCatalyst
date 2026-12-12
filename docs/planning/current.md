# Current Plan

更新时间：2026-12-12

## 当前阶段

**正式项目已从 Demo 层重置。** 同仓库新建 `game/` 作为唯一产品线；`client/` 降为旧 Demo 对照线，已验证的模拟内核与核心玩法吸收后归档。详细边界、三步迁移和第一里程碑见 [Formal Project Reset V1](formal-project-reset-v1.md)。

旧 Demo 的 E 整段收口记录已归档到 [Current Plan 2026-11-28](../archive/planning-demo-v1/current-plan-2026-11-28.md)，不再作为当前开发入口。

## 当前顺位

**Step 2 内核吸收与灰盒首程正在进行。** [主动扩建与并网](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)是五步主线。并网后可用北仓板材研究催化剂，投产后可再用自产催化剂开路、取富晶。两次选择都由玩家确认，主线完成状态保留。[运行时架构图](../architecture/formal-game-runtime-v1.md#runtime) · [12 月 12 日提交回顾](../devlogs/2026-W50.md#daily-review-1212)

<a id="progress"></a>

### 阶段进度图

虚线表示玩家可选的后续玩法。图中的真人记录来自不同场次，完整首程仍待体验验收。

```mermaid
flowchart TB
    Layout["Step 1 · 工程结构已定"] --> Current["Step 2 · 内核与灰盒首程进行中"]
    Current --> Kernel["主炉与两处晶矿 · 共同规则对照通过"]
    Current --> Main["接带、扩建、并网 · 真人走通"]
    Current --> Full["新档整段 10–15 分钟 · 待真人验证"]
    Main --> Resume["续档 · 放炉前自动 / 并网后真人"]
    Main -.->|可选领板| Chemistry["催化剂入仓 · 西南线真人走通"]
    Chemistry -.->|可选改装| Passage["外矿道与富晶回报 · 两矿自动通过"]
    Kernel --> Review["Step 2 · 待复核里程碑退出条件"]
    Resume --> Review
    Full --> Review
    Review -->|验收通过后| Archive["Step 3 · 旧线归档待启动"]
```

[接带版试玩](../devlogs/2026-W50.md#first-return-pace)到并网约 4 分 5 秒，放炉前继续按约定仅作自动复核。[西南线试玩](../devlogs/2026-W50.md#catalyst-first-play)从并网档继续到首份入仓约 74 秒。[外矿道](../devlogs/2026-W50.md#first-outer-passage)已有两矿自动路线与窗口审图，尚无真人操作反馈。

<a id="next-actions"></a>

### 接下来的事项

1. **先试玩外矿道，约 2–3 分钟。** 下次方便时，从[隔离副本](daily-start.md#review-copy)点「继续」，只给游戏内提示。观察能否自行发现改装、选址、分批领料与续投，穿过矿口后能否找到富晶并认路返回。结束时请玩家说出回报去了哪里，核对背包实际收到 3 份，原线仍向专仓供货。
2. **再从全新档观察整段体验。** 按[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)记录并网、是否自愿继续、能否看懂两矿取舍、首份入仓与最终收取。分开记录行走、操作、等料与困惑处。保留当前产率，先针对实际卡点复测，不靠延长等待凑时长。
3. **复核 Step 2 退出条件。** 将整段反馈与[内核对照、续档证据](../devlogs/2026-W50.md#daily-review-1212)逐项对照第一里程碑。验收前保留 `client/` 原位，归档和检查入口迁移留给 Step 3。

### 美术与内容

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
