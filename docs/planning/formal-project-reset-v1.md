# Formal Project Reset V1

更新时间：2026-12-17

状态：萝卜SAMA已确认。正式项目从产品层重置；已验证的模拟内核与核心玩法吸收，旧 Demo 代码与资源转入对照 / 归档线。

## 决策

- 同仓库新建 `game/` 作为唯一正式产品线；`client/` 保留为旧 Demo 对照线，内核提取通过后移入 `legacy/`。
- 产品层从零：美术风格、世界观、主线 / 支线、UI、新手引导与内容数据重新设计。
- 吸收已验证的内核与核心玩法：20 Hz 权威模型、真实物流、物料守恒、电力账、原子存读档，以及核心 / 研究 / 扩建循环。
- `game/` 运行时禁止 import `client/` 或 `legacy/`；旧代码只通过“提取 + 测试”进入新工程。
- 旧二维世界、ARPG 战斗 / 任务、旧存档 codec、旧资源不进入正式项目。

## 吸收与重写边界

| 处理 | 内容 |
| --- | --- |
| 吸收 | `client/scripts/factory` 的模拟、物流、电力、准入、研究、统计；`save/store` 的事务模式；`world_state`；`data/factory` 规则；对应内核测试 |
| 重写 | 视图、HUD、面板、菜单、设置；任务与叙事；新手引导；音频；正式存档 schema v1；内容数据；全部正式美术 |
| 归档 | 2D slice / map、ARPG 输入 / 战斗 / 任务、旧 codec、旧 sprites / tiles / portraits / themes、旧概念图、旧 Boot 入口、旧世界检查 |

## 目标结构

```text
RadishCatalyst/
  game/                 # 正式项目（唯一产品线）
    project.godot
    scenes/             # boot/ 与 world/，灰盒 HUD 随场景创建
    scripts/
      boot/             # 菜单、建档和继续
      world/            # 灰盒视图、输入、施工、首程引导和 HUD
      core/             # 模拟内核、首程供给与生产规则
      save/             # 正式编解码和存档事务
      view/             # 后续正式视图，当前占位
      ui/               # 后续正式 UI，当前占位
    data/factory/       # 工厂规则、配方、研究与起步数据
    assets/             # 新美术；旧 3D 原型只作占位
    tests/              # 内核、存档、正式 Boot 探针与隔离试玩
  client/               # 旧 Demo，暂留对照
  legacy/               # 归档 / 弃用
    README.md
    client-demo/        # 未来从 client/ 移入
    checks-2d/          # 旧 2D 检查
    assets-2d/          # 旧 2D 资源
  docs/ scripts/ tools/ wiki/ official-tools/
```

`legacy/` 收纳代码与资源；`docs/archive/` 继续收纳文档历史，两者不混。

## 三步迁移

| 阶段 | 做什么 | 退出条件 |
| --- | --- | --- |
| 1 结构定稿 | 本文、`game/README.md`、`legacy/README.md`、`game/` 空骨架 | 布局、归档规则、第一里程碑明确 |
| 2 内核吸收 | 提取内核并对照，验证 10–15 分钟切片和跨进程续档 | 不 import `client/`；parity 测试通过；切片可玩 |
| 3 归档旧线 | `client/`、旧 2D 检查、旧 2D 资产移入 `legacy/`；更新脚本 / 文档 / 根入口 | 旧 Demo 可从 `legacy/` 回查；`check-game` 成为主检查 |

`client/` 在 Step 2 通过前不移动。截至 2026-12-02 约 1,081 处 `client/` 引用，Step 3 必须用批量替换加检查脚本一次性处理，不手工散改。

### Step 2 早期探针快照（2026-12-02）

`game/tests/kernel_probe.gd` 在 Godot 4.7 headless 通过 20 项断言：base model 90 秒生成 77 晶体 / 9 催化剂，物料守恒；base codec 与 integrated schema 9 codec 快照 / 解码通过；integrated core / grid 可推进。随后探针副本收窄为 `scripts/core/` 的 13 个运行时文件；旧 codec 只保留 V1 / V9 与必要 validator，作为 `tests/legacy_save/` 测试夹具。正式 schema v1 / store 已通过 18 项断言：创建、保存、主档读回、继续 3 秒、第二次保存、损坏主档回退备份；v1 不持久化统计窗口历史，只保存 `statistics_ticks`。灰盒 3D 首程已可玩：Boot 新游戏 / 继续、预置铁矿线、C2 相机、中文 HUD、5 步任务与 F5 保存；headless setup 7/0、scene 14/0，窗口截图在忽略目录。建筑 / 放置、研究 / 升级、正式美术与任务数据尚未覆盖；Windows 尚未验证。证据见 [W49 周志](../devlogs/2026-W49.md)。

### Step 2 当前覆盖

[运行时架构](../architecture/formal-game-runtime-v1.md)沿用正式 schema v1，按供给区分布局与玩法。旧 Demo 与正式项目已对照主炉单线和两处晶矿的共同规则。首程专用的领板、改装与回报另由正式工程验证。

- [12 月 16 日整段试玩](../devlogs/2026-W51.md#full-review)从 v2 起步，经扩建并网、西南线投产走到外矿道回报。当前默认 v5 新增设备面板和分批投料，待复核项见[阶段进度图](current.md#progress)。
- [隔离 v6](../features/factory-first-journey-core-start-v1.md#repair)从空背包和一座停机核心起步。第一批已到修复供电和保存。第二批以采集器产出首矿为终点。整线接回默认流程的设计见[供给交接](../features/factory-first-journey-core-start-v1.md#save)，尚未实施。

## 极简核心

- Boot 现有新游戏、继续和退出。设置仍是目标项。
- 小场景：地面、C2 相机、角色、核心、采集器、传送带、加工机、发电机。
- 循环：采集 → 输送 → 加工 → 入核心 → 发电 → 再造一台设备 → 保存 / 读档。
- 最小 HUD：目标、库存、电力、交互提示。
- 5 步主任务。
- 新存档 schema v1。
- 内核 parity：物料守恒、存读档、电力账、物流吞吐。

第一里程碑不做：D1 / D2、旧二维、战斗、多人、完整科技树、正式美术量产。旧 3D 原型 GLB 只作占位与比例参考。

## 第一里程碑

“极简核心 + 10–15 分钟垂直切片”：干净启动 → 新档 → 采集 / 加工 / 发电 / 扩建 → 保存 / 读档。

退出条件：

1. `game/` 不 import `client/`，旧 Demo 仍可从原路径或 `legacy/` 回查。
2. 内核 parity 测试通过，物料账、存读档、电力账、物流吞吐与旧 Demo 对照一致。
3. 新 UI、新任务层、新存档 schema 能独立工作。
4. 10–15 分钟切片可完整走通，保存后能继续。
5. 旧 3D 原型只作占位，不作为正式资产验收。

### 首程试玩与续档

使用隔离测试存档和正式 Boot，按[运行验证指南](../reference/godot-runtime-verification-guide.md)取得窗口与人工路径证据，保留原内核对照要求。玩法与完成依据见[正式项目灰盒首程](../features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)，验证范围见 [W50 对照与续档](../devlogs/2026-W50.md#daily-review-1212)和 [W51 试玩记录](../devlogs/2026-W51.md#full-review)。按起步供给分别保留证据。

**单核心隔离档 v6。** [自动复核](../devlogs/2026-W51.md#core-repair)覆盖只采一处、已合成、已维修三个存读节点。[真人试玩](../devlogs/2026-W51.md#core-repair-manual)到 F5 保存后退出，未重开原档。下一轮按[第二批路径](../features/factory-first-journey-core-start-v1.md#first-ore)验证装配、配电、矿床放置及首矿。

**默认新档 v5 与早期供给。**

1. 原预置线已复现完成后重进回退到最后一步。原 `factory_integrated_starter_v1` 没有保存末次确认动作，继续时只展示实际生产进度。新档以第二炉、北仓交付与并网事实判定完成，重进既不要求再次确认，也不重新弹出完成面板。
2. 新档启矿后，在主炉出料带末端选择核心北侧进料口与拐点并铺带。观察待接通、真实交付、角色受遮和临时物流查看。新游戏 v5 在[设备面板与背包](../features/factory-first-journey-guidance-v1.md#inventory-transfer)之间按量取退金属板，分批送到组装机。两个构件包回库后装配精炼炉，启动发电机，选择位置、接通供电与物流。对照扩建前后的耗材、电力余量和实际产出。选路和放置失败或取消都不扣料、不重复生成设备。
3. 扩建前和完成后各验证一次保存、退出和新进程继续。先核对位置与生产状态，再看能否继续施工或恢复供货。[分批备料的四种中途状态](../devlogs/2026-W51.md#inventory-runtime)已做跨进程自动回归，[首次面板试玩](../devlogs/2026-W51.md#inventory-manual)已完成取板，拖放和失焦修正后玩家反馈可继续。后续整段试玩观察分批投料和切回应用后的操作。完成后不得重复扣料或重弹面板。放炉前继续仅做[自动复核](../../game/tests/README.md#三个进程的自然时钟回归)，并网后已有[人工继续记录](../devlogs/2026-W50.md#并网后人工继续)。
4. 新档按 10–15 分钟目标观察自然移动、操作、等待和卡点。五步结束后记录玩家是否主动继续[可选工艺](../features/factory-first-journey-guidance-v1.md#并网后的可选样本工艺)和[外矿道](../features/factory-first-journey-guidance-v1.md#用催化剂打通外矿道)。两个可选环节不改变主线完成条件。玩家停下时记录停下的位置和原因。
5. 局部副本、跨进程自动回归与整段真人体验分列。显式移位或快进仅用于定向检查。若交互或辨识受阻，先复核对应站位、提示和真实库存变化，再决定修正范围。

## 风险控制

- 旧 Demo 先不删：作为 golden save、对照运行和证据来源；Step 3 才移动。
- 提取不是复制粘贴：先划内核边界、去 UI / 场景依赖、补测试，再接入新视图。
- 探针失败就退回“旧内核 + 新表现层”，不为了“从零”硬写一遍内核。
- 旧 schema 只作测试夹具，不进正式运行时。
- 启动 Godot、安装依赖、打包、推送和发布仍须另行授权。

## 文档路由

- 正式项目入口：[game/README.md](../../game/README.md) · [运行时架构图](../architecture/formal-game-runtime-v1.md#runtime) · [接下来的事项](current.md#next-actions)
- 归档规则：[legacy/README.md](../../legacy/README.md)
- 旧 Demo 历史：[W48 周志](../devlogs/2026-W48.md)、[Demo 整合合同](../features/factory-demo-integration-v1.md)、[归档的 2026-11-28 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)
