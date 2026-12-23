---
maintenance: living
status: partial
statusNote: M1 灰盒首程进行中。默认单核心新档已真人并网并保存，阶段退出待评审。
---

# Current Plan

更新时间：2026-12-23

## 当前阶段

**产品 M1 · 极简核心与灰盒首程，工程 Step 2 · 内核吸收。** `game/` 是唯一正式产品线。本页维护当前顺位、边界与退出矩阵。[产品路线图](roadmap.md#m1)说明目标，[工程重置](formal-project-reset-v1.md#三步迁移)说明迁移，[六大能力](../features/capability-map.md)分配专题职责。

## 当前顺位

默认「新游戏」从[单核心 v6](../features/factory-first-journey-core-start-v1.md#batches)的空背包开始。修复核心、随身装配采集器、配电并启矿，再铺矿带、安装主炉、选择回程和安装组装机。确认送出载体后，同一世界接入 [v5 第 2 步](../features/factory-first-journey-guidance-v1.md#玩家路径和完成依据)，分批备料、装配发电、选址扩建、交板并网。之后可选研究催化剂和制成解壳剂开路。「继续」按原档恢复，保留早期供给与预置 v5。v5、v6 均为[供给标识](../../game/scripts/save/README.md#首程供给)，正式存档格式仍为 `factory_formal` schema v1。

<a id="progress"></a>

### 阶段进度图

历史试玩与当前候选分别记录。虚线表示可选玩法或兼容回归。

```mermaid
flowchart TB
    Current["M1 · 工程 Step 2"] --> Prior["12 月 16 日 v2 起步<br/>真人交板并网"]
    Prior -.->|选择领板| Chemistry["v3 样本工艺"]
    Chemistry -.->|选择改装| Passage["v4 外矿道<br/>已取回报"]
    Current -.-> Legacy["原整合档与首程 v1–v5<br/>按原供给继续"]
    Current --> Core["单核心 v6<br/>首批修复并保存"]
    Core --> Mine["第二批已收口<br/>真人首矿并保存"]
    Mine --> Line["第三批 A · 自产板回库<br/>真人装机、收板并保存"]
    Line --> Handoff["第三批 B · 同世界交接<br/>真人实收两份，取板前未保存"]
    Handoff --> Build["第三批 C · 扩建与并网<br/>真人一次取投，自动分批与跨进程继续"]
    Build --> Full["隔离 v6 整段新档<br/>真人并网，反馈装配折返"]
    Full --> Portable["随身装配<br/>自动步行与宽窄窗口通过"]
    Portable --> Choice["默认新游戏 v6<br/>同世界交接到 v5"]
    Legacy -.-> Choice
    Choice --> Candidate["默认 v6 · 真人并网保存<br/>确认装配折返已解决"]
    Candidate --> Review["M1 与 Step 2 退出评审"]
    Review -->|通过并确认迁移| Archive["Step 3 旧线归档"]
```

[架构与进度图](../architecture/architecture-map.html#step2) · [正式运行时](../architecture/formal-game-runtime-v1.md#runtime) · [真人交接与并网](../devlogs/2026-W52.md#core-handoff-manual) · [分批与跨进程继续](../devlogs/2026-W52.md#core-expansion) · [切换前整段](../devlogs/2026-W52.md#core-full-manual) · [默认新档真人试玩](../devlogs/2026-W52-verification.md#default-opening-manual)

<a id="next-actions"></a>

### 接下来的事项

**[默认新档已真人并网并保存](../devlogs/2026-W52-verification.md#default-opening-manual)。** `46074767` 从空背包走到并网，玩家确认随身装配解决折返，等板是主动选择。下一步按[评审清单](milestone-review-checklist.md)核对 M1 与 Step 2，逐项区分同一候选的自动回归、真人体验和仍缺的证据。重点评估 10–15 分钟目标，不延长生产等待。局部疑点用副本短测。

1. **[第三批 A · 自产板回库](../features/factory-first-journey-core-start-v1.md#batch-3a)已按约定终点验收。** [自动验证与窗口复核](../devlogs/2026-W52.md#core-line-a)覆盖两种备炉顺序、15 种回程和五处跨进程存读。[真人新档](../devlogs/2026-W52.md#core-line-manual)出矿后折返备炉，组装机就位、核心实收后按 F5 保存。玩家确认折返、分流预留、回程选路和实收反馈都清楚。原档只读，未重开。
2. **[第三批 B · 首次送载体](../features/factory-first-journey-core-start-v1.md#batch-3b)已真人交接。** [A 的独立副本](../devlogs/2026-W52.md#core-handoff-manual)切到 v5，实收 2 份载体。玩家确认去向、实收和取板时机清楚，主动继续扩建。取板前保存与继续仅有[自动证据](../devlogs/2026-W52.md#core-handoff)。补该位置的真人档须从 A 序号 2 另建副本。
3. **[第三批 C](../features/factory-first-journey-core-start-v1.md#batch-3c)已自动复核分批与继续。** 真人已一次取投 4 块并走到并网。[五个独立进程](../devlogs/2026-W52.md#core-expansion)验证取退投、补料、放炉前恢复和并网后双线续产，另用 B 真人档副本对照。整段新档分两次取板，一次投齐。若需补[真人拖放与失焦](../features/factory-first-journey-guidance-v1.md#inventory-transfer)，经授权用取板前样本副本短测。

### 美术与内容

方向 A「精密工程套件」和核心 L1 已确认。L2-b 及精炼炉 L1 为候选。共享图集跨设备复用仍有错位，资产未进正式路径。灰盒先处理端口、朝向与建造反馈。试玩后再决定贴图方案及采集器、工程师小样的顺序。小样继续按 [Gate 1](../design/formal-art-proof-plan-v1.md#排期与授权点)评审，见 [W49](../devlogs/2026-W49.md)。世界观与正式任务内容尚未定稿。

## 第一里程碑

**进行中。** 以同一默认候选从干净启动、新档、采集加工、发电扩建到保存后继续为准。下表区分退出依据与分支复核，执行方式见[评审清单](milestone-review-checklist.md)和[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)。

| 项目 | 已有证据 | 评审时还要确认 |
| --- | --- | --- |
| 工程独立与资产边界 | [W51 静态复核](../devlogs/2026-W51.md#full-review)，正式工程与旧线分开 | 候选独立启动，运行时不导入旧工程，旧 Demo 可回查。原型占位不计正式美术验收 |
| 内核对照 | [主炉和两处晶矿](../devlogs/2026-W50.md#daily-review-1212)共享规则已有对照 | 核对候选变更影响，物料守恒、物流吞吐、电力账和各自存读一致。首程独有行为单独验 |
| 独立 UI、目标与存档 | [正式运行时与事实](../architecture/formal-game-runtime-v1.md#facts)、[v5 面板](../devlogs/2026-W51.md#inventory-manual)有分项证据 | 正式 Boot 下独立建档、按真实生产派生目标，能清楚完成取退、投料、扩建和交付 |
| 主线保存与继续 | 放炉前有[自动复核](../devlogs/2026-W50.md#放炉前自动复核与产量对照)，并网后有[早期人工继续](../devlogs/2026-W50.md#并网后人工继续)，v5 有[备料恢复](../devlogs/2026-W51.md#inventory-runtime)。[默认新档与预置线对照](../devlogs/2026-W52-verification.md#default-opening)已自动跨进程继续 | 按默认候选核对证据适用性，确认扩建前与完成后的库存、在途、功率、目标与后续生产 |
| 10–15 分钟首程体验 | [v2 起步的熟悉玩家](../devlogs/2026-W51.md#full-review)约 2 分 50 秒并网。[随身装配前](../devlogs/2026-W52.md#core-full-manual)前台 202.766 秒。[默认 v6](../devlogs/2026-W52-verification.md#default-opening-manual)前台 205.600 秒并网，模拟 222.45 秒 | 实测低于目标，需分开评估主动等待、施工决策与熟悉度。熟悉玩家用时不代替新玩家证据，盲测须先解冻 |
| v6 专项与入口选择 | 第一批[真人保存](../devlogs/2026-W51.md#core-repair-manual)与[自动续档](../devlogs/2026-W51.md#core-repair)，第二批[真人出矿并保存](../devlogs/2026-W52.md#core-ore-manual)与[自动续档](../devlogs/2026-W52.md#core-first-ore)，第三批 A [真人回板并保存](../devlogs/2026-W52.md#core-line-manual)与[自动存读](../devlogs/2026-W52.md#core-line-a)，B [自动交接与恢复](../devlogs/2026-W52.md#core-handoff)和[真人交接至并网](../devlogs/2026-W52.md#core-handoff-manual)，C [自动分批与恢复](../devlogs/2026-W52.md#core-expansion)，[随身装配自动验证](../devlogs/2026-W52.md#portable-assembly) | 按[入口评审](../devlogs/2026-W52-verification.md#default-opening-review)采用 v6。随身装配已真人走通，取板前保存仅有自动证据。退板、分次投料与拖动中切回仍缺真人记录。按风险决定是否局部补测 |

**默认入口选择和阶段退出分别记录。** 主线以第二炉落地、北仓收过板且已并网为完成事实。可选工艺和外矿道另记，不能补足主线时长。评审通过前保留 `client/` 原位。

## 本阶段边界

- 在 macOS 开发复核。Windows 为首发目标，导出与原生验收留至发布准备，Linux 范围届时评估。
- `game/` 运行时禁止 import `client/` 或 `legacy/`。旧二维、ARPG 战斗与任务、旧 codec 和旧资源不进入正式项目。旧 schema 只作测试夹具，旧 3D 原型只作占位。
- 不开展 D1 / D2、多人、完整科技树或正式美术量产。[历史 E 阶段](../archive/planning-demo-v1/current-plan-2026-11-28.md)不作为当前排期。
- 陌生玩家盲测与试玩分发仍冻结。正式试玩与自动探针各用独立批次。[启动 Godot](../process/agent-collaboration.md#godot-启动授权)、安装依赖、打包、推送和发布须另行授权。

## 入口

[每日接手](daily-start.md) · [正式工程](../../game/README.md) · [正式美术](../design/formal-art-bible-v1.md) · [旧工程边界](../../legacy/README.md) · [历史专题](../archive/pre-formal/README.md) · [文档门禁](../STANDARDS.md#automation)
