# Current Plan

更新时间：2026-12-17

## 当前阶段

**正式项目已从 Demo 层重置。** 同仓库新建 `game/` 作为唯一产品线；`client/` 降为旧 Demo 对照线，已验证的模拟内核与核心玩法吸收后归档。详细边界、三步迁移和第一里程碑见 [Formal Project Reset V1](formal-project-reset-v1.md)。

旧 Demo 的 E 整段收口记录已归档到 [Current Plan 2026-11-28](../archive/planning-demo-v1/current-plan-2026-11-28.md)，不再作为当前开发入口。

## 当前顺位

**Step 2 内核吸收与灰盒首程正在进行。** [主动扩建与并网](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)是五步主线。并网后可用北仓板材研究催化剂，投产后可再用自产催化剂开路、取富晶。两次选择都由玩家确认，主线完成状态保留。[项目架构与进度图](../architecture/architecture-map.html) · [运行时架构图](../architecture/formal-game-runtime-v1.md#runtime) · [12 月 16–17 日回顾](../devlogs/2026-W51.md#daily-review-1217)

<a id="progress"></a>

### 阶段进度图

三条路径分列各自的验证范围。虚线是玩家可选的后续玩法。v6 当前止于修复和保存，尚未接入 v5 的生产线。

```mermaid
flowchart TB
    Layout["Step 1<br/>工程结构已定"] --> Current["Step 2<br/>灰盒首程进行中"]
    Current --> Prior["12 月 16 日<br/>v2 起步"]
    Prior --> Main["接带、扩建、并网<br/>真人走通"]
    Main -.->|北仓领板| Chemistry["v3 西南线<br/>催化剂入仓"]
    Chemistry -.->|核心改装| Passage["v4 外矿道<br/>已领取富晶回报"]
    Current --> Default["默认 v5<br/>分批备料"]
    Default --> Inventory["端口、背包与投板<br/>自动回归通过"]
    Inventory --> Follow["待真人整段复核<br/>投料与北线接带"]
    Current --> Core["隔离 v6<br/>单核心开局"]
    Core --> Repair["第一批真人试玩<br/>修复供电并保存"]
    Repair --> MineFirst["下一批<br/>采集器产出首矿"]
    Main --> Review["Step 2<br/>里程碑待评审"]
    Follow --> Review
    MineFirst --> Review
    Review -->|验收后| Archive["Step 3<br/>旧线归档待启动"]
```

[主炉及两处晶矿的共同规则对照](../devlogs/2026-W50.md#daily-review-1212)已通过。放炉前继续有自动验证，并网后继续有真人记录。新面板与单核心开局各有独立的存读验证。

[12 月 16 日整段试玩](../devlogs/2026-W51.md#full-review)到并网、催化剂入仓、领取回报的累计前台时间分别约 2 分 50 秒、4 分 1 秒、5 分 52 秒。玩家此前已分段玩过，中途失焦仍有生产，领取时模型时间约 7 分 34 秒。该次分批补料发生在制剂阶段。v5 组装机分批投板和新玩家 10–15 分钟体验目标仍待整段复核。[两矿自动路线与窗口审图](../devlogs/2026-W50.md#first-outer-passage)单列。

<a id="next-actions"></a>

### 接下来的事项

1. **[单核心开局第二批](../features/factory-first-journey-core-start-v1.md#first-ore)做到采集器出口出现第一份铁矿。** 保持 v5 默认新游戏。以[已修复的 v6 状态](daily-start.md#review-copy)为起点，先接入[装配与存读](../architecture/architecture-map.html#collector)，再做配电、落位和启动。
   - 按真人试玩剩余的 4 份残片和 2 份树脂验证补做密封件，也覆盖背包已有密封件的分支。装配消耗一副采集器机架和一个密封件，成功落位才扣待放置构件。
   - 预览并确认配电，在西北矿床放置、启动。核对取消、人物挡位、重复操作和断电。分别从待放置、已放未启和已出矿三个节点继续，核对出口实物与库存。主炉、组装机和交接 v5 留在第三批。
2. **后续整段试玩复核[设备面板与背包](../features/factory-first-journey-guidance-v1.md#inventory-transfer)。** [组装机拖放与失焦修正](../devlogs/2026-W51.md#inventory-manual)后玩家反馈可继续。下次经过投料时顺带观察切换应用、分次补料、构件包回库和北线端口。
3. **继续 Step 2 评审。** 结合[新档体验与反馈](../devlogs/2026-W51.md#full-review)和[内核对照、续档证据](../devlogs/2026-W50.md#daily-review-1212)复核第一里程碑。验收前保留 `client/` 原位，归档和检查入口迁移留给 Step 3。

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

正式试玩与自动探针各自使用隔离批次，保留原存档和约定证据。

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
