---
maintenance: living
status: open
projectLifecycle: active
---

# Current Plan

更新时间：2027-01-02

## 当前阶段

**产品 M2 已立项（2027-01-02），当前推进 [M2-A 生产经营闭环首期验证包](../features/factory-m2-operations-loop-v1.md#m2-a)。** 产品 M1、工程 Step 2 已确认退出，Step 3 旧线归档与 `game/` 语义化重命名已完成。`game/` 是唯一正式产品线，旧 Demo 与旧二维检查已迁入 `legacy/`。[产品路线图](roadmap.md#m2)说明目标，[六大能力](../features/capability-map.md)分配专题职责。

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
    Candidate --> Review["M1 与 Step 2 已确认退出<br/>接受熟悉玩家用时偏差"]
    Review --> Archive["工程 Step 3 · 旧线归档完成<br/>legacy/client-demo 与 check-game 就位"]
    Archive --> Management["产品 M2 · M2-A 生产经营闭环（进行中）<br/>显式交接 ops_v1 · 经营看板 · 自由调产线"]
```

[架构与进度图](../architecture/architecture-map.html#industry) · [正式运行时](../architecture/formal-game-runtime-v1.md#runtime) · [W53 周志](../devlogs/2026-W53.md#m2-kickoff) · [M2-A 合同](../features/factory-m2-operations-loop-v1.md#m2-a)

<a id="next-actions"></a>

### 接下来的事项

**萝卜SAMA已批准 M2 正式立项并锁定 M2-A 范围（2027-01-02）。** M1 默认单核心 v6 与 v1–v6 存档兼容保持不变。

1. **推进 [M2-A 首期验证包](../features/factory-m2-operations-loop-v1.md#m2-a) 实现与静态检查**：接入 `factory_m2_ops_v1` 同世界交接、自由铺拆/存取/烧结权限、只读经营观测看板（吞吐/阻塞/功耗弃能/会话基线对比）及无窗口探针脚本。
2. **取得当次 Godot 启动授权后完成 M2-A 自动回归与真人试玩**：先跑通 `m2_ops_probe` 与 M1 兼容回归、宽窄窗口原图审阅，再按[只读副本规程](daily-start.md#review-copy)从已并网保留档起手完成真人经营试玩，据此裁决 M2-B 是否开启 `POWDERS / MIXED / CELLS`。

### 美术与内容

方向 A「精密工程套件」和核心 L1 已确认。L2-b 及精炼炉 L1 为候选。共享图集跨设备复用仍有错位，资产未进正式路径。灰盒先处理端口、朝向与建造反馈。贴图方案及采集器、工程师小样的顺序待美术评审。小样继续按 [Gate 1](../design/formal-art-proof-plan-v1.md#排期与授权点)评审，见 [W49](../devlogs/2026-W49.md)。世界观与正式任务内容尚未定稿。

## 第一里程碑

**已确认退出（2026-12-28）。** 按[评审清单](milestone-review-checklist.md)和[首程试玩与续档](formal-project-reset-v1.md#首程试玩与续档)核对同一默认候选。下表对应[评审记录](../devlogs/2026-W52-verification.md#m1-step2-review)。历史分批结果仅供追溯。

| 项目 | 本次结论与依据 | 边界与缺口 |
| --- | --- | --- |
| 工程独立与资产边界 | [正式 Boot](../../game/scripts/boot/boot.gd)独立运行。运行时引用未见旧线依赖，旧 Demo 可回查 | 当前为 macOS 灰盒。占位模型、正式美术与其他平台分别验收 |
| 内核对照 | [两矿复验](../devlogs/2026-W52-verification.md#共享内核复验)含主炉。两工程物料、物流、电力和内存存读共 268 点一致 | [W50 单独主炉对照](../devlogs/2026-W50.md#daily-review-1212)只复查留样。首程独有行为与文件存读另验 |
| 独立 UI、目标与存档 | [正式运行时](../architecture/formal-game-runtime-v1.md#facts)按生产事实更新目标。[真人](../devlogs/2026-W52-verification.md#default-opening-manual)选路、分两次取板、一次投齐、扩建交付并保存 | 退板、分次投料和拖动中模拟失焦有自动证据，真人操作待验。宽窄窗口原图止于取板前 |
| 主线保存与继续 | [默认新档自动回归](../devlogs/2026-W52-verification.md#default-opening)跨进程恢复备料与放炉前状态。并网后无重扣或重弹，核心与北仓均继续收板 | 真人世界主备均已并网，未重开。自动回归另用新档，交接前定点快进，交接后四个进程按自然时钟运行 |
| 10–15 分钟首程体验 | [熟悉玩家](../devlogs/2026-W52-verification.md#首程为什么短)前台 48.358 秒见首矿，112.569 秒首板入库，205.600 秒首次 DONE，模拟 222.45 秒 | 短于目标。已确认主动等板与装配折返解决，无法据此推断新玩家的理解和节奏 |
| v6 专项与入口选择 | 按[入口评审](../devlogs/2026-W52-verification.md#default-opening-review)默认 v6，自建后同世界接入 v5。[兼容回归](../devlogs/2026-W52-verification.md#default-opening)覆盖原供给、混合目录与损坏恢复 | 原整合档与 v1–v4 走模型和编解码，旧 v5、v6 另有副本。取板前保存与读回仅有自动证据 |

**默认入口选择和阶段退出分别记录。** 主线以第二炉落地、北仓收过板且已并网为完成事实。可选工艺和外矿道另记，不能补足主线时长。Step 3 已将旧 Demo 迁入 `legacy/client-demo/`。

## 本阶段边界

- 在 macOS 开发复核。Windows 为首发目标，导出与原生验收留至发布准备，Linux 范围届时评估。
- `game/` 运行时禁止 import `legacy/`（由 `scripts/check-game.py` 机械检查）。旧二维、ARPG 战斗与任务、旧 codec 和旧资源不进入正式项目。旧 schema 只作测试夹具，旧 3D 原型只作占位。
- 不开展 D1 / D2、多人、完整科技树或正式美术量产。[历史 E 阶段](../archive/planning-demo-v1/current-plan-2026-11-28.md)不作为当前排期。
- 陌生玩家盲测与试玩分发仍冻结。正式试玩与自动探针各用独立批次。[启动 Godot](../process/agent-collaboration.md#godot-启动授权)、安装依赖、打包、推送和发布须另行授权。

## 入口

[每日接手](daily-start.md) · [正式工程](../../game/README.md) · [正式美术](../design/formal-art-bible-v1.md) · [旧工程归档](../../legacy/README.md) · [历史专题](../archive/pre-formal/README.md) · [文档门禁](../STANDARDS.md#automation)
