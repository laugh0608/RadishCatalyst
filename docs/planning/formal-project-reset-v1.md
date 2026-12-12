# Formal Project Reset V1

更新时间：2026-12-12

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
    scenes/             # Boot / World / UI
    scripts/
      core/             # 从 client/scripts/factory 吸收的内核
      view/             # 新 3D 视图、相机、输入
      ui/               # 新 HUD、面板、菜单
    data/               # 新内容 schema
    assets/             # 新美术；旧 3D 原型只作占位
    tests/              # 内核回归 + headless harness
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
| 2 内核吸收 | 1–2 天 headless 探针；提取 kernel；10–15 分钟切片 | 不 import `client/`；parity 测试通过；切片可玩 |
| 3 归档旧线 | `client/`、旧 2D 检查、旧 2D 资产移入 `legacy/`；更新脚本 / 文档 / 根入口 | 旧 Demo 可从 `legacy/` 回查；`check-game` 成为主检查 |

`client/` 在 Step 2 通过前不移动。截至 2026-12-02 约 1,081 处 `client/` 引用，Step 3 必须用批量替换加检查脚本一次性处理，不手工散改。

### Step 2 探针结果（2026-12-02）

`game/tests/kernel_probe.gd` 在 Godot 4.7 headless 通过 20 项断言：base model 90 秒生成 77 晶体 / 9 催化剂，物料守恒；base codec 与 integrated schema 9 codec 快照 / 解码通过；integrated core / grid 可推进。随后探针副本收窄为 `scripts/core/` 的 13 个运行时文件；旧 codec 只保留 V1 / V9 与必要 validator，作为 `tests/legacy_save/` 测试夹具。正式 schema v1 / store 已通过 18 项断言：创建、保存、主档读回、继续 3 秒、第二次保存、损坏主档回退备份；v1 不持久化统计窗口历史，只保存 `statistics_ticks`。灰盒 3D 首程已可玩：Boot 新游戏 / 继续、预置铁矿线、C2 相机、中文 HUD、5 步任务与 F5 保存；headless setup 7/0、scene 14/0，窗口截图在忽略目录。建筑 / 放置、研究 / 升级、正式美术与任务数据尚未覆盖；Windows 尚未验证。证据见 [W49 周志](../devlogs/2026-W49.md)。

## 极简核心

- 干净 Boot：新游戏 / 继续 / 设置 / 退出。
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

以下为 Step 2 待验范围。使用隔离测试存档和正式 Boot，按[运行验证指南](../reference/godot-runtime-verification-guide.md)取得窗口与人工路径证据，保留原内核对照要求。

1. 先在现有预置线上复核疑点。完成首程并确认保存成功后，在新进程中选择「继续」。检查是否又要求回核心按 F。当前[场景](../../game/scripts/world/slice_world.gd)把完成阶段设为 5，读档时却从库存等状态推导到至多 4。[存档](../../game/scripts/save/formal_codec.gd)的 `completed` 记录模型计数，[场景探针](../../game/tests/slice_scene_probe.gd)停在完成面板。先记录实际重进结果，不据此判定存档损坏。若复现，查清任务状态的恢复依据，再决定修正范围。
2. 新档从采集、输送和精炼开始。金属板入库后玩家完成发电，用产物支付一次设备建造，选择位置、接通供电与物流。对照扩建前后的耗材、电力余量和实际产出，观察设备是否投入运行。放置失败或取消不扣料、不重复生成设备。
3. 在扩建前和首程完成后各做一次保存、退出和新进程继续。前者仍能完成扩建，后者保留已建设备和完成状态。核对位置、库存、供电、物流恢复及任务提示，不重复扣料或重发任务。
4. 按 10–15 分钟目标记录自然移动、操作、等待与卡住的位置。直接设置坐标或快进模型仅用于定向检查。交互或辨识受阻时先修正对应环节，无需等正式贴图和全套资产。

## 风险控制

- 旧 Demo 先不删：作为 golden save、对照运行和证据来源；Step 3 才移动。
- 提取不是复制粘贴：先划内核边界、去 UI / 场景依赖、补测试，再接入新视图。
- 探针失败就退回“旧内核 + 新表现层”，不为了“从零”硬写一遍内核。
- 旧 schema 只作测试夹具，不进正式运行时。
- 启动 Godot、安装依赖、打包、推送和发布仍须另行授权。

## 文档路由

- 正式项目入口：[game/README.md](../../game/README.md)
- 归档规则：[legacy/README.md](../../legacy/README.md)
- 旧 Demo 历史：[W48 周志](../devlogs/2026-W48.md)、[Demo 整合合同](../features/factory-demo-integration-v1.md)、[归档的 2026-11-28 计划](../archive/planning-demo-v1/current-plan-2026-11-28.md)
