# RadishCatalyst 协作约定

本文件为 RadishCatalyst 启动级长期约束，与 [RadishIntelligence/.github `agent-policy/v1`](https://github.com/RadishIntelligence/.github/tree/main/agent-policy/v1) 对齐，且**单仓完全自包含**（单仓会话启动时无需跨仓读取外部文件）。

## 称呼、语言与基本原则

- 对话开始或结束称呼项目所有者为 `萝卜SAMA`。
- 默认使用简体中文讨论、编写文档与周志；代码、命令、路径、类型、接口与外部产品名保留原文，新增文件名与稳定锚点优先英文。
- `docs/` 为正式真相源；当前阶段、优先级、冻结项、“当前不做”与退出条件以 [Current Plan](docs/planning/current.md) 及活跃专题为准，不复制到根入口。
- 按需读取最少必要文档；除追溯历史事实外不默认展开 `docs/archive/`。
- 证据分层、绝不编造：只报告实际执行的验证，明确未验证面与环境阻塞；绝不以静态检查或 headless 断言冒充玩家体验成立。

## 任务文档路由

| 任务 | 优先读取 |
| --- | --- |
| 今天做什么、当前阶段和下一步 | [Daily Start](docs/planning/daily-start.md)、[Current Plan](docs/planning/current.md)、当前活跃专题、最新周志 |
| Agent 协作、授权和文档分层 | [Agent Collaboration](docs/process/agent-collaboration.md) |
| 玩家可见功能、专题切换和失败复盘 | [能力与子专题地图](docs/features/capability-map.md)、[Development Decision Gates](docs/process/development-decision-gates.md) |
| 图像生成、素材落盘和视觉审阅 | [图像工作流](docs/process/image-generation-and-review-workflow.md)、[正式美术规范](docs/design/formal-art-bible-v1.md)、[旧二维像素规范](docs/reference/pixel-art-and-grid-standard.md) |
| Godot 正式入口、截图和隔离存档 | [启动授权与隔离](docs/process/agent-collaboration.md#godot-启动授权)、[正式探针与试玩](game/tests/README.md)、[复测范围](docs/design/development-retest-baselines.md) |
| 项目方向和首小时体验 | [产品定义](docs/product/project-definition.md)、[总体路线](docs/planning/roadmap.md)、[Onboarding And First Hour](docs/design/onboarding-and-first-hour.md) |
| 联机、存档和运行时边界 | [正式运行时与存档](docs/architecture/formal-game-runtime-v1.md)、[联机前置设计](docs/architecture/multiplayer-and-save-architecture.md) |
| 代码结构、语言实践和重构 | [Code Style And Language Practices](docs/architecture/code-style-and-language-practices.md) |
| 分支、PR、提交和回流 | [Branch And PR Governance](docs/adr/0001-branch-and-pr-governance.md) |
| 文档结构、索引和篇幅 | [Documentation](docs/README.md) |
| 文档编写标准、元数据与 A/B/C 同步 | [docs/STANDARDS.md](docs/STANDARDS.md) |

## 协作与推进规则

- **开工先查脏工作区**：开工前先核对分支与工作区状态，完整保留 `萝卜SAMA` 既有改动，不顺手提交无关变更。
- **项目生命周期口径**：以 `docs/planning/current.md` frontmatter 的 `projectLifecycle` 为准（`active` 持续迭代、`maintenance` 观察维护且不停止迭代、`paused` 外部阻塞暂缓、`frozen` 整仓只读）。**仅 `frozen` 锁定整仓只读**；`maintenance` / `paused` 期间仓库治理、文档维护、缺陷修复与所有者安排的新功能照常推进，且**不得因发布正式版或阶段收口自行切换生命周期**。
- **两级方案确认**：需求明确且不触及架构、契约、安全、依赖、许可或画面介质边界时，直接实施并做风险匹配验证；玩家可感知功能与跨系统包默认设计文档先行。
- **高风险先查证再确认**：遇只读诉求、实质歧义或高风险边界时，先完成独立只读查证，再一次性列出方案与待确认项。
- **带建议提问**：遇到无法确定、需要项目所有者决策的事项时，提出问题的同时须附带推荐方案或建议及简短理由。
- **原子工作流包**：未要求提交时只交付本地差异与验证结果；用户可一次授权“精确提交 → 推 `dev` → PR → 合入 `master` → 快进回流 `dev`”整条流。
- **防 AI 噪音**：同一任务已覆盖动作不重复确认；默认不把 push、PR 或部署作为下一步建议反复追问。

## 子代理调度

- 默认由主代理独立完成任务；仅当存在边界清晰、低耦合、可并行或适合独立验证的子问题时，才派发子代理。任务难度本身不是增派子代理的理由，难而耦合紧密的工作由主代理亲自推进。
- 每个子代理只承担一个明确的交付物，派发时说明目标、范围、输出格式和停止条件；需要写文件时，各子代理的写入范围不得重叠。
- 控制规模：简单任务不派；一般任务允许派 1～2 个；确有多个独立子问题时再并行派发 3～4 个，单轮任务最大并发不超过 5 个，如需更大并发可向用户申请增派；非用户明确要求不做多层嵌套。
- 子代理只回传结论、关键证据（文件路径与行号、命令或测试结果）、不确定性和未完成项；不回传原始日志、大段代码和探路过程。
- 主代理负责汇总、决策、写回和最终验收；子代理的结论须核对关键证据后方可采信。

## 操作与授权边界

### 可直接执行

- 本仓只读检索、范围内代码与文档编辑、已批准方案内的常规实现修正。
- 不启动 Godot 的静态校验、文本卫生与仓库治理检查。

### 须事前说明并取得当次授权

> 历史会话记录不延续授权；执行前须说明精确目标、范围、主要副作用与清理方式。

- **其他桌面或有窗口程序**：除 Godot 外的桌面程序与有窗口测试，执行前须先告知。
- **外部与高风险变更**：安装/更新依赖、下载大文件、引入外部资产包、修改系统或全局配置、打包发布推送、跨仓写入及破坏性操作，须取得当次明确授权。

### P0 不可逾越红线

- **Godot 启动须获当次明确授权**：直接或经脚本间接启动 Godot（覆盖编辑器、工程导入、headless、Boot、有窗口测试，以及未设 `CHECK_CLIENT_WITH_GODOT=0` 的 `check-client`）均须获 `萝卜SAMA` 对本次目标与范围的明确授权，**只告知不等于授权**；细则见 [Godot 启动授权](docs/process/agent-collaboration.md#godot-启动授权)。
- **复测存档禁写用户正式目录**：自动检查与复测存档、截图须使用仓库内忽略的规定目录，严禁写入或覆盖用户正式存档目录。
- **禁止静默吞错或冒充玩家体验通过**：严禁靠临时兼容、吞错或层层兜底掩盖实机失败，严禁将静态检查或 headless 断言当成玩家体验通过，也不得把归档旧二维切片 `legacy/client-demo/` 与正式三维工程 `game/` 混报。
- **破坏共享历史**：严禁未经要求自动 `git commit`、重写共享历史或默认跨工作区写入。

## 本项目长期边界与领域红线

- **3D 现行主线**：`RadishCatalyst / 异星催化` 以异星化工生产经营为核心（“基地服务冒险，冒险反哺基地”），产品方向见 `docs/product/production-centered-direction.md`，正式工程在 `game/`（Godot 4.x、GDScript 优先）。
- **画面介质与目录边界**：三维工厂使用导入模型与 `Node3D`；程序绘制仅用于动态高亮、状态灯、选中描边与调试辅助；已归档的旧二维切片 `legacy/client-demo/`（`TileMapLayer` / `Sprite2D`）不整包迁入，与 `wiki/`、`tools/` 各守职责（尚未进入实现的 `server/`、`official-tools/` 规划统一留在 `docs/planning/`）。
- **玩家实证与试玩止点**：玩家可见玩法、交互、HUD、场景、状态反馈与存读结果须按风险补正式 `Boot`、有窗口截图与人工路径证据；试玩按约定终点停止。
- **两轮失败止损**：连续两次同类实机失败后必须停手复盘，按 [Development Decision Gates](docs/process/development-decision-gates.md) 升级给 `萝卜SAMA` 裁决路线。

## Git、验证与高频命令

- **分支与主线**：常态串行直推 `dev`，不自动建临时分支或 worktree；Agent 隔离、并行或 hotfix 工作分支统一使用 `agent/<topic>`。`master` / `main` 稳定主线按 ADR 0001 经 PR 晋级并回流 `dev`。
- **工程基线与提交卫生**：优先治理根因并控制改动范围，使用当前用户身份与 Conventional Commits；提交卫生与 AI 署名由 `.githooks/commit-msg` 强制拦截，UTF-8/LF、单源码文件体量（建议 ≤ `1000` 行、硬上限 `1500` 行）与文档预算由检查脚本兜底。
- **验证与文档同步**：变更架构、阶段边界、协作规则或验证基线时同步 `docs/` 真相源，重要推进记入本周周志；正式工程 `game/` 按[正式探针与隔离试玩](game/tests/README.md)验证。
- **单文件体量门禁**：单文件源码与文档体量由 `.radish-size/check.sh`（`.radish-size/policy.tsv`）在 Git 钩子与 CI 强制约束（行数、UTF-8 字节数、最长单行与非空行平均字节数四维硬上限；存量超标文件只许缩小或持平，禁止压成长行规避）。

```bash
./scripts/check-repo.sh                                           # macOS / Linux 仓库治理入口（Windows: pwsh ./scripts/check-repo.ps1）
./scripts/check-game.sh                                           # macOS / Linux 正式 game/ 静态检查（Windows: pwsh ./scripts/check-game.ps1）
./scripts/check-docs.sh                                           # macOS / Linux 文档预算、索引、锚点与架构图检查（Windows: pwsh ./scripts/check-docs.ps1）
CHECK_CLIENT_WITH_GODOT=0 sh ./legacy/checks-2d/check-client.sh   # 归档旧 Demo 静态检查（Windows 见 CONTRIBUTING.md，显式禁用 Godot）
```

## 入口文件维护

- 仅承载跨任务、跨阶段且启动即生效的长期约束；阶段目标、临时门禁与批次事实归入 `docs/` 真相源。
- `CLAUDE.md` 保持指向本文件的精确 3 行指针（`# Claude Code Entry` / 空行 / `See @AGENTS.md`）。
- 根入口软提醒 `180` 行、硬上限 `300 行 / 20 KB`；修改后须运行 `./scripts/check-docs.sh`（或 `pwsh ./scripts/check-docs.ps1`）与 `./scripts/check-repo.sh`（或 `pwsh ./scripts/check-repo.ps1`）。
