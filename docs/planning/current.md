---
maintenance: living
status: partial
statusNote: M1 与 Step 2 已逐项评审。默认单核心主线走通，时长短于目标，阶段退出待确认。
---

# Current Plan

更新时间：2026-12-23

## 当前阶段

**产品 M1 · 极简核心与灰盒首程，工程 Step 2 · 内核吸收。** `game/` 是唯一正式产品线。本页维护当前顺位、边界与退出矩阵。[产品路线图](roadmap.md#m1)说明目标，[工程重置](formal-project-reset-v1.md#三步迁移)说明迁移，[六大能力](../features/capability-map.md)分配专题职责。

## 当前顺位

默认「新游戏」从[单核心 v6](../features/factory-first-journey-core-start-v1.md#batches)的空背包开始。修复核心、随身装配采集器、配电并启矿，再铺矿带、安装主炉与干线。回程选路和安装组装机的顺序可互换。确认送出载体后，同一世界接入 [v5 第 2 步](../features/factory-first-journey-guidance-v1.md#玩家路径和完成依据)，分批备料、装配第二炉、启动发电机、选址扩建、交板并网。之后可选研究催化剂和制成解壳剂开路。「继续」按原档恢复，保留早期供给与预置 v5。v5、v6 均为[供给标识](../../game/scripts/save/README.md#首程供给)，正式存档格式仍为 `factory_formal` schema v1。

<a id="progress"></a>

### 阶段进度图

历史试玩与当前候选分别记录。虚线表示可选玩法、兼容回归或未获确认的后续建议。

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
    Candidate --> Review["M1 与 Step 2 已评审<br/>时长低于目标，退出待确认"]
    Review -.->|阶段退出后评审迁移范围| Archive["工程 Step 3 · 旧线归档<br/>迁移待单独确认"]
    Review -.->|阶段退出后另行立项| Management["产品 M2 · 生产经营闭环<br/>识别瓶颈并验证调整收益"]
```

[架构与进度图](../architecture/architecture-map.html#step2) · [正式运行时](../architecture/formal-game-runtime-v1.md#runtime) · [真人交接与并网](../devlogs/2026-W52.md#core-handoff-manual) · [分批与跨进程继续](../devlogs/2026-W52.md#core-expansion) · [切换前整段](../devlogs/2026-W52.md#core-full-manual) · [默认新档真人试玩](../devlogs/2026-W52-verification.md#default-opening-manual)

<a id="next-actions"></a>

### 接下来的事项

**[M1 与 Step 2 已逐项评审](../devlogs/2026-W52-verification.md#m1-step2-review)，阶段退出待萝卜SAMA 确认。** 默认 v6 保留。熟悉玩家在 `46074767` 上独立完成扩建和保存，自动流程验证了跨进程继续。本次两工程的共享规则复验一致。玩家前台 3 分 25.600 秒并网，未验证新玩家能否在 10–15 分钟内理解并完成首程。

建议按以下顺序推进。阶段退出、旧线迁移与下一里程碑立项分别确认。

1. **先确认[阶段退出](../process/development-decision-gates.md#架构级升级点)。** 建议接受熟悉玩家的用时偏差，按已验证的功能结束 M1 与 Step 2。保留新玩家节奏待盲测解冻后复核。不延长等待，不重复整段试玩。若有[取退投或失焦](../features/factory-first-journey-guidance-v1.md#inventory-transfer)疑点，另获授权后用独立副本短测。
2. **退出获确认后，先评审[工程 Step 3 旧线归档](formal-project-reset-v1.md#三步迁移)。** 只读盘点 `client/`、旧资产、检查脚本、工具输入与文档引用。列出迁移清单、回退办法和验收方式。迁移另获确认后再执行，确保旧 Demo 可回查、正式工程可独立检查。
3. **随后提请[产品 M2 生产经营闭环](roadmap.md#m2)立项。** 从已并网的双炉产线出发，观察玩家能否发现积料、缺料或供电瓶颈，选择调整布局、供给或扩建。用同一工厂调整前后的库存、吞吐、功耗和等待核对玩家预期。优先复用现有规则，先定验证方案。

### 美术与内容

方向 A「精密工程套件」和核心 L1 已确认。L2-b 及精炼炉 L1 为候选。共享图集跨设备复用仍有错位，资产未进正式路径。灰盒先处理端口、朝向与建造反馈。贴图方案及采集器、工程师小样的顺序待美术评审。小样继续按 [Gate 1](../design/formal-art-proof-plan-v1.md#排期与授权点)评审，见 [W49](../devlogs/2026-W49.md)。世界观与正式任务内容尚未定稿。

## 第一里程碑

**进行中，退出待确认。** 按[评审清单](milestone-review-checklist.md)和[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)核对同一默认候选。下表对应[评审记录](../devlogs/2026-W52-verification.md#m1-step2-review)。历史分批结果仅供追溯。

| 项目 | 本次结论与依据 | 边界与缺口 |
| --- | --- | --- |
| 工程独立与资产边界 | [正式 Boot](../../game/scripts/boot/boot.gd)独立运行。运行时引用未见旧线依赖，旧 Demo 可回查 | 当前为 macOS 灰盒。占位模型、正式美术与其他平台分别验收 |
| 内核对照 | [两矿复验](../devlogs/2026-W52-verification.md#共享内核复验)含主炉。两工程物料、物流、电力和内存存读共 268 点一致 | [W50 单独主炉对照](../devlogs/2026-W50.md#daily-review-1212)只复查留样。首程独有行为与文件存读另验 |
| 独立 UI、目标与存档 | [正式运行时](../architecture/formal-game-runtime-v1.md#facts)按生产事实更新目标。[真人](../devlogs/2026-W52-verification.md#default-opening-manual)选路、分两次取板、一次投齐、扩建交付并保存 | 退板、分次投料和拖动中模拟失焦有自动证据，真人操作待验。宽窄窗口原图止于取板前 |
| 主线保存与继续 | [默认新档自动回归](../devlogs/2026-W52-verification.md#default-opening)跨进程恢复备料与放炉前状态。并网后无重扣或重弹，核心与北仓均继续收板 | 真人世界主备均已并网，未重开。自动回归另用新档，交接前定点快进，交接后四个进程按自然时钟运行 |
| 10–15 分钟首程体验 | [熟悉玩家](../devlogs/2026-W52-verification.md#首程为什么短)前台 48.358 秒见首矿，112.569 秒首板入库，205.600 秒首次 DONE，模拟 222.45 秒 | 短于目标。已确认主动等板与装配折返解决，无法据此推断新玩家的理解和节奏 |
| v6 专项与入口选择 | 按[入口评审](../devlogs/2026-W52-verification.md#default-opening-review)默认 v6，自建后同世界接入 v5。[兼容回归](../devlogs/2026-W52-verification.md#default-opening)覆盖原供给、混合目录与损坏恢复 | 原整合档与 v1–v4 走模型和编解码，旧 v5、v6 另有副本。取板前保存与读回仅有自动证据 |

**默认入口选择和阶段退出分别记录。** 主线以第二炉落地、北仓收过板且已并网为完成事实。可选工艺和外矿道另记，不能补足主线时长。阶段退出及迁移获确认前保留 `client/` 原位。

## 本阶段边界

- 在 macOS 开发复核。Windows 为首发目标，导出与原生验收留至发布准备，Linux 范围届时评估。
- `game/` 运行时禁止 import `client/` 或 `legacy/`。旧二维、ARPG 战斗与任务、旧 codec 和旧资源不进入正式项目。旧 schema 只作测试夹具，旧 3D 原型只作占位。
- 不开展 D1 / D2、多人、完整科技树或正式美术量产。[历史 E 阶段](../archive/planning-demo-v1/current-plan-2026-11-28.md)不作为当前排期。
- 陌生玩家盲测与试玩分发仍冻结。正式试玩与自动探针各用独立批次。[启动 Godot](../process/agent-collaboration.md#godot-启动授权)、安装依赖、打包、推送和发布须另行授权。

## 入口

[每日接手](daily-start.md) · [正式工程](../../game/README.md) · [正式美术](../design/formal-art-bible-v1.md) · [旧工程边界](../../legacy/README.md) · [历史专题](../archive/pre-formal/README.md) · [文档门禁](../STANDARDS.md#automation)
