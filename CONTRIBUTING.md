# 参与 RadishCatalyst

感谢你关注 RadishCatalyst / 异星催化。先看[当前规划](docs/planning/current.md)和[每日接手入口](docs/planning/daily-start.md)，确认本次目标、玩家路径和未解冻范围。

## 贡献前先确认

- 安全漏洞不要提交公开 Issue 或 Pull Request，请按[安全策略](SECURITY.md)私下报告。
- 参与讨论、评审和其他项目交流时，请遵循[社区行为准则](CODE_OF_CONDUCT.md)。
- 本仓库采用 [RadishCatalyst Source-Available License 1.1](LICENSE)，不是开放源码许可证。查看源码不自动授予复制、修改、再分发、商用或衍生开发权利；外部贡献以 `LICENSE` 第 5 节的贡献授权条款为准。
- 不提交真实凭据、个人数据、用户正式存档、未脱敏日志或无法确认授权的第三方代码与资产。
- 玩家可感知功能、跨系统开发包、存档 / 联机边界或架构级变化，应先通过 Issue、专题文档或设计讨论确认范围；单点修复和不改变正式边界的小型文档改进可以直接提交 PR。

## 开始之前

建议按以下顺序阅读：

1. [日常推进入口](docs/planning/daily-start.md)
2. [当前阶段与边界](docs/planning/current.md)
3. [六大能力](docs/features/capability-map.md)中当前规划指向的功能合同
4. [开发决策闸门](docs/process/development-decision-gates.md)
5. 与改动直接相关的设计、架构或复测文档

玩家可见功能默认采用“功能设计文档先行”。若阶段目标、专题文档、代码和验证基线互相冲突，应先判断哪一方已经过期，再在同一变更中统一口径。

## 工作流

1. 项目所有者或已授权维护者串行推进普通任务时，直接在最新 `dev` 开发和提交；外部贡献、并行写入、确有隔离价值的高风险改动或明确需要评审时，才从主题分支向 `dev` 发起 Pull Request。
2. 普通贡献可用 `feature/*`、`fix/*`、`docs/*`、`chore/*`。Agent 需要隔离、并行或处理 hotfix 时使用 `agent/<topic>` 工作分支，不自动创建分支或 worktree。仅 `hotfix/*` 可作为紧急修复稳定线的例外 PR 来源，工作分支名不授予例外。
3. `master` / `main` 只接收阶段性 `dev` 晋级或明确的 hotfix，不接受普通功能分支。
4. 提交遵循 Conventional Commits，例如 `feat(factory): add conveyor placement preview` 或 `docs(governance): add security policy`。
5. 不在提交信息中添加 AI 协作者署名；提交作者应是对变更负责的真实贡献者。
6. PR 只记录实际完成的验证，并明确列出未执行、受环境阻塞或仍需人工复核的项目。

完整分支、合并与默认分支回流规则见 [ADR 0001](docs/adr/0001-branch-and-pr-governance.md)。

## 变更说明要求

Pull Request 应覆盖适用内容：

- 玩家或开发者目标、实现范围和明确非目标；
- 与当前阶段、活跃专题和既有系统边界的关系；
- 对玩法、场景、HUD、输入、存档 schema、联机边界和兼容性的影响；
- 新增或替换资产的来源、处理方式和许可证；
- 实际验证、人工复核证据、未验证内容、已知风险和回滚方式；
- 架构、阶段、流程或验证基线变化所对应的文档同步；
- 目标为 `master` / `main` 时的合并策略及合并后 `master` / `main -> dev` 回流安排。

不要把自动检查通过写成玩家体验已经通过。玩法、交互、HUD、场景、状态反馈或存读结果等玩家可见目标，应按 [启动与隔离规则](docs/process/agent-collaboration.md#godot-启动授权)及[正式工程验证入口](game/tests/README.md)补正式入口、截图或人工路径证据。

## 本地验证

1. 仓库治理运行 `./scripts/check-repo.sh` 或 `pwsh ./scripts/check-repo.ps1`。它包含文档、文本、治理合同、正式 `game/` 静态检查与归档旧 Demo 静态复查，PR 模式另查提交信息；单独检查正式工程可运行 `./scripts/check-game.sh` 或 `pwsh ./scripts/check-game.ps1`。
2. 正式 `game/` 按[探针与隔离试玩](game/tests/README.md)选择存读、内核、场景或窗口验证。玩家可见变化须另核对真实入口和人工路径。任何 Godot 启动都须有[本次明确授权](docs/process/agent-collaboration.md#godot-启动授权)，包括 headless。未运行的项目写入未验证清单。
3. 仅涉及归档旧 Demo `legacy/client-demo/` 的静态检查可用 `CHECK_CLIENT_WITH_GODOT=0 sh ./legacy/checks-2d/check-client.sh`。Windows 在独立 PowerShell 进程中设置 `$env:CHECK_CLIENT_WITH_GODOT = "0"` 后执行 `pwsh ./legacy/checks-2d/check-client.ps1`。仅在授权范围内加 `--with-godot` 或 `-WithGodot`。结果不覆盖正式工程。

文档专项运行 `./scripts/check-docs.sh` 或 `pwsh ./scripts/check-docs.ps1`。两者调用同一个 Python 3.9+ 标准库实现。PR 预检可传 `--base-ref <基线>`，PowerShell 使用 `-BaseRef <基线>`。需要本地 Git 可解析的提交或引用。范围见[自动检查说明](docs/STANDARDS.md#automation)。移动专题先查[归档与原位依赖](docs/STANDARDS.md#archive-policy)。

## 资产与许可证

提交贡献即表示你有权提供相关内容，并接受 `LICENSE` 第 5 节的贡献授权。第三方代码、字体、音频、模型、图片、像素素材和其他资产必须标明来源、许可证与必要的修改说明；不得提交来源不明、授权不兼容或超出许可范围的材料。

RadishCatalyst 的原创美术与游戏资产保留全部权利。参与项目不代表获得在其他项目中提取、训练、复用、改编或再分发这些资产的许可。
