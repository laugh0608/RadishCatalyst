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
| 玩家可见功能、专题切换和失败复盘 | [Feature Documents](docs/features/README.md)、[Development Decision Gates](docs/process/development-decision-gates.md) |
| 图像生成、素材落盘和视觉审阅 | [Image Generation And Review Workflow](docs/process/image-generation-and-review-workflow.md)、[Pixel Art And Grid Standard](docs/reference/pixel-art-and-grid-standard.md) |
| Godot 正式入口、截图和隔离存档 | [Godot Runtime Verification Guide](docs/reference/godot-runtime-verification-guide.md)、[Development Retest Baselines](docs/design/development-retest-baselines.md) |
| 项目方向和首小时体验 | [Creative Development Brief](docs/product/creative-development-brief.md)、[Onboarding And First Hour](docs/design/onboarding-and-first-hour.md) |
| 联机、存档和运行时边界 | [Multiplayer And Save Architecture](docs/architecture/multiplayer-and-save-architecture.md)、相关架构专题 |
| 代码结构、语言实践和重构 | [Code Style And Language Practices](docs/architecture/code-style-and-language-practices.md) |
| 分支、PR、提交和回流 | [Branch And PR Governance](docs/adr/0001-branch-and-pr-governance.md) |
| 文档结构、索引和篇幅 | [Documentation](docs/README.md) |

## 协作与推进规则

- **开工先查脏工作区**：开工前先核对分支与工作区状态，完整保留 `萝卜SAMA` 既有改动，不顺手提交无关变更。
- **生命周期冻结降级**：若 `docs/planning/current.md` 标注 `PAUSED` / `FROZEN` / `MAINTENANCE`，本仓默认锁定只读；除明确点名的小修外，不新建组件、重构或升级依赖。
- **两级方案确认**：需求明确且不触及架构、契约、安全、依赖、许可或画面介质边界时，直接实施并做风险匹配验证；玩家可感知功能与跨系统包默认设计文档先行。
- **高风险先查证再确认**：遇只读诉求、实质歧义或高风险边界时，先完成独立只读查证，再一次性列出方案与待确认项。
- **子代理分工**：可自主使用只读调研/审阅子代理；并发写入型子代理须明确文件分工并指定单一整合者。
- **原子工作流包**：未要求提交时只交付本地差异与验证结果；用户可一次授权“精确提交 → 推 `dev` → PR → 合入 `master` → 快进回流 `dev`”整条流。
- **防 AI 噪音**：同一任务已覆盖动作不重复确认；默认不把 push、PR 或部署作为下一步建议反复追问。

## 操作与授权边界

### 可直接执行

- 本仓只读检索、范围内代码与文档编辑、已批准方案内的常规实现修正。
- 不启动 Godot 的静态校验、文本卫生与仓库治理检查；只读调研或审阅子代理。

### 须事前说明并取得当次授权

> 历史会话记录不延续授权；执行前须说明精确目标、范围、主要副作用与清理方式。

- **【Godot 启动授权红线】**：启动 Godot 须有 `萝卜SAMA` 对本次目标与范围的明确授权，覆盖编辑器、工程导入、headless、Boot、有窗口测试与脚本间接启动；**只告知不等于授权**，详见 [Godot 启动授权](docs/process/agent-collaboration.md#godot-启动授权)。
- **其他桌面或有窗口程序**：除 Godot 外的桌面程序与有窗口测试，执行前须先告知。
- **外部与高风险变更**：安装/更新依赖、下载大文件、引入外部资产包、修改系统或全局配置、打包发布推送、跨仓写入及破坏性操作，须取得当次明确授权。

### 默认不执行 / 严禁

- 严禁未经当次明确授权直接或经脚本间接启动 Godot（未获授权时 `check-client` 须确保 `CHECK_CLIENT_WITH_GODOT=0`）。
- 严禁未经要求自动 `git commit`、重写共享历史、添加 AI 署名或默认跨工作区写入。
- 严禁把旧二维切片 `client/` 与正式三维工程 `game/` 混报，或将旧仓库代码整包迁入。
- 严禁靠临时兼容、吞错或层层兜底掩盖实机失败；严禁将复测存档/截图写入用户正式存档目录。

## 本项目长期边界与领域红线

- **3D 现行主线**：`RadishCatalyst / 异星催化` 以异星化工生产经营为核心（“基地服务冒险，冒险反哺基地”），产品方向见 `docs/product/production-centered-direction.md`，正式工程在 `game/`（Godot 4.x、GDScript 优先）。
- **画面介质与目录边界**：三维工厂使用导入模型与 `Node3D`；程序绘制仅用于动态高亮、状态灯、选中描边与调试辅助；保留的旧二维切片 `client/`（`TileMapLayer` / `Sprite2D`）与 `wiki/`、`official-tools/`、`tools/` 各守职责。
- **自动检查全绿 ≠ 体验成立**：玩家可见玩法、交互、HUD、场景、状态反馈与存读结果，须按风险补正式 `Boot`、有窗口截图与人工路径证据。
- **两轮失败止损**：连续两次同类实机失败后必须停手复盘，按 [Development Decision Gates](docs/process/development-decision-gates.md) 升级给 `萝卜SAMA` 裁决路线。
- **试玩与存档隔离**：试玩按约定终点停止；自动检查与复测存档、截图须使用仓库内忽略的规定目录，不污染用户正式存档。
- **工程与文件基线**：优先治理根因并控制改动范围；单源码文件建议 ≤ `1000` 行、硬上限 `1500` 行；仓库文本统一 UTF-8 无 BOM 与 LF。

## Git、验证与高频命令

- **分支策略**：常态串行直推 `dev`，不自动建临时分支或 worktree；隔离、并行或 hotfix 场景统一使用 `agent/<topic>`。
- **主线与回流**：`master` / `main` 稳定主线按 ADR 0001 经 PR 晋级并回流 `dev`；使用当前用户身份与 Conventional Commits，禁添 AI 署名。
- **验证与文档同步**：变更架构、阶段边界、协作规则或验证基线时同步 `docs/` 真相源，重要推进记入本周周志；正式工程 `game/` 按[正式探针与隔离试玩](game/tests/README.md)验证，未获 Godot 授权时仅做静态复核并列明待验证路径。

```bash
./scripts/check-repo.sh                                  # macOS / Linux 仓库治理入口（Windows: pwsh ./scripts/check-repo.ps1）
./scripts/check-docs.sh                                  # macOS / Linux 文档预算入口（Windows: pwsh ./scripts/check-docs.ps1）
CHECK_CLIENT_WITH_GODOT=0 sh ./scripts/check-client.sh   # 旧 client/ 静态检查（Windows: pwsh ./scripts/check-client.ps1，不启动 Godot）
```

## 入口文件维护

- 仅承载跨任务、跨阶段且启动即生效的长期约束；阶段目标、临时门禁与批次事实归入 `docs/` 真相源。
- `CLAUDE.md` 保持指向本文件的精确 3 行指针（`# Claude Code Entry` / 空行 / `See @AGENTS.md`）。
- 根入口软提醒 `180` 行、硬上限 `300 行 / 20 KB`；修改后须运行 `./scripts/check-docs.sh`（或 `pwsh ./scripts/check-docs.ps1`）与 `./scripts/check-repo.sh`（或 `pwsh ./scripts/check-repo.ps1`）。
