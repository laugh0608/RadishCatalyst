---
maintenance: normative
---

# ADR 0001: Branch And PR Governance

更新时间：2026-12-22

## 状态

Accepted

## 背景

仓库需要分开日常集成与稳定发布。分支角色约束 PR 的来源与去向，远端写入另按[协作授权](../process/agent-collaboration.md#授权与外部边界)执行。

如果继续在 `master` 上直接累积所有文档、规范和未来代码，后续很难形成稳定主线，也不利于多人或多代理协作。

## 决策

仓库采用以下分支与 PR 治理策略。

### 分支角色

- `master` / `main`：稳定主线，只接受 Pull Request 合并，并作为每轮阶段合并后的拓扑锚点。
- `dev`：常态开发与日常集成分支，允许直接承载日常开发提交；开始下一轮开发前必须包含默认分支最新提交。
- `agent/<topic>`：Agent 需要隔离、并行或处理紧急修复时使用的工作分支，普通集成目标为 `dev`。该前缀不提供稳定线 PR 例外。
- `feature/*`、`fix/*`：一般贡献的功能与修复分支。
- `docs/*`：文档、策划和规范分支。
- `chore/*`：基础设施、脚本、CI、仓库治理分支。
- `hotfix/*`：仅用于必须直接修复稳定主线的问题。

### 分支拓扑闭环

稳定主线与开发分支不是只做 `dev -> master` 的单向同步，而是每轮形成闭环：

```text
日常开发 -> dev -> PR -> master
              ^              |
              +---- 回流 -----+
```

- `dev` 向 `master` / `main` 的阶段 PR 优先使用 `merge commit`，完整保留原始提交身份和分支拓扑，使未继续前进的 `dev` 可以直接快进到默认分支。
- 仓库同时允许 `rebase merge` 以保持与兄弟项目一致；rebase 会保留提交粒度但重写提交身份，使用后必须以普通 merge 将默认分支回流到 `dev`。
- PR 合并后暂停向 `dev` 添加新提交；先拉取远端，将新的 `origin/master` / `origin/main` 回流到 `dev`，推送 `origin/dev` 后再开始下一轮开发。
- 标准回流命令为 `git fetch origin`、`git switch dev`、`git pull --ff-only origin dev`、`git merge --ff-only origin/master`、`git push origin dev`；默认分支为 `main` 时替换对应名称。
- 若 `--ff-only` 失败，说明同步窗口内已有新提交或远端拓扑异常；不得 `reset`、rebase 或 force push 共享 `dev`，应先检查分支图，再用普通 merge 将默认分支合回 `dev` 并执行匹配验证。
- `hotfix/*` 等例外 PR 合入默认分支后也必须执行同样的默认分支到 `dev` 回流，避免修复只停留在稳定主线。

### 合并策略

- 串行推进的普通开发默认直接在 `dev` 完成，不为了流程形式自动创建主题分支、Pull Request 或额外 worktree。
- 外部贡献、并行写入、确有隔离价值的改动或明确需要评审时，按上述角色选择主题分支并向 `dev` 发 Pull Request。Agent 不自动创建临时分支。
- 阶段性稳定后，再通过 PR 将 `dev` 合并到 `master` / `main`。
- 每次默认分支 PR 合并后，必须完成默认分支到 `dev` 的回流，闭环完成前不开始下一轮日常开发。
- 仅在必须修复主线问题时，才允许 `hotfix/*` 直接向 `master` / `main` 发 PR。

### 默认分支规则

- 禁止直接 push。
- 必须通过 PR 合并。
- 必须通过聚合检查 `Candidate Quality`；当前由 `Repo Hygiene` 组件执行统一 `check-repo`，覆盖治理合同、现行与历史文档的链接、索引、架构图及工具输入路径、文本与文档卫生、客户端静态基线、检查器单元测试、提交信息和 PR diff 空白；归档历史不纳入当前链接合同。
- 单人维护阶段不要求额外审批，但仍要求已解决会话。
- 允许 `merge commit` 与 `rebase merge`，禁用 `squash merge`；阶段 PR 优先使用 `merge commit`，若使用 rebase merge，则承担普通 merge 回流 `dev` 的拓扑成本。
- 管理员仅可通过 PR 方式绕过规则。
- 单人开发阶段不再依赖管理员 bypass 完成常规 PR 合并。

### `dev` 规则

- 作为当前阶段常态开发分支。
- 当前阶段不启用分支保护。
- 普通 `push -> dev` 不自动触发 CI；目标为 `dev` 的 Pull Request 自动运行 `PR Checks`，为其他开发者提供合并前反馈，但 `dev` 当前不启用 required checks 或 branch protection。
- 直接进入共享 `dev` 的连续开发仍按改动范围执行本地检查，不强制要求通过 PR 进入 `dev`。
- 外部贡献、并行写入、风险隔离或明确需要评审时，通过 Pull Request 合入 `dev`。
- 默认分支 PR 合并后，`dev` 必须先同步到默认分支最新 merge commit；同步完成前不得承载下一轮提交。

## 需要在 GitHub 仓库设置中完成的动作

以下规则不能仅靠仓库文件完全强制，需要仓库管理员在 GitHub Settings 中启用：

1. 创建远端 `dev` 分支。
2. 保持日常开发在 `dev` 推进，阶段性稳定后从 `dev` 向默认分支发 PR；合并后先把默认分支快进回 `dev`。
3. 对 `master` / `main` 启用 ruleset。
4. 要求 `master` / `main` 通过 `Candidate Quality` 状态检查；内部组件变化只更新聚合依赖，不频繁迁移远端 required context。
5. 开启 “Require a pull request before merging”。
6. 仓库 Merge options 中启用 `Merge commits` 与 `Rebase merging`，关闭 `Squash merging`。
7. 配置管理员仅通过 PR 绕过，不开放直接 push。
8. `dev` 当前不配置 branch protection，但每次默认分支 PR 合并后必须完成回流。

## 仓库内已落地的支撑项

- PR 模板：`.github/PULL_REQUEST_TEMPLATE.md`
- Issue Forms 与安全入口：`.github/ISSUE_TEMPLATE/`
- 社区治理入口：`CONTRIBUTING.md`、`CODE_OF_CONDUCT.md`、`SECURITY.md`
- GitHub Actions PR 检查工作流：`.github/workflows/pr-check.yml`
- Release / 手动检查工作流：`.github/workflows/release-check.yml`
- 默认分支 ruleset 模板：`.github/rulesets/master-protection.json`
- ruleset 说明：`.github/rulesets/README.md`
- 统一仓库治理检查：
  - `scripts/check-repo.py`
  - `scripts/check-repo.ps1`
  - `scripts/check-repo.sh`
  - `scripts/tests/test_check_repo.py`
- 文本编码与文件格式检查脚本：
  - `scripts/check-text-files.ps1`
  - `scripts/check-text-files.sh`
- [文档治理](../STANDARDS.md#automation)检查脚本：
  - `scripts/check-docs.ps1`
  - `scripts/check-docs.sh`
- 旧 Demo 检查脚本：
  - `scripts/check-client.ps1`
  - `scripts/check-client.sh`

当前默认分支 PR 的 CI 由稳定聚合门禁 `Candidate Quality` 收口；`Repo Hygiene` 组件通过统一入口强制治理文件与模板合同、活跃 Markdown 相对链接、JSON、文本卫生、文档篇幅、客户端静态数据、场景引用、检查器单元测试、Conventional Commits 和提交 diff 空白。旧 Demo 静态检查须[显式禁用 Godot](../../CONTRIBUTING.md#本地验证)。正式工程按[探针说明](../../game/tests/README.md)验证，启动前须取得当次授权。

## 影响

正面影响：

- `master` / `main` 可以保持稳定。
- `dev` 可以作为当前阶段真实开发与集成面。
- 默认分支的合并结果会及时回流到 `dev`；使用 merge commit 时优先快进，使用 rebase merge 时通过普通 merge 保持单一闭环。
- 文档、规范、脚本和未来代码都能纳入统一 PR 检查。
- 单人开发阶段的常规 PR 不再依赖管理员绕过审批门禁。

代价：

- 需要维护远端 ruleset 和 GitHub 仓库设置。
- 直接在 `dev` 连续开发时，需要维护者按改动风险主动执行并如实记录本地验证。
- 每次默认分支 PR 合并后增加一次快进回流与推送步骤，完成前不能继续向 `dev` 提交。
- 仓库静态检查不覆盖正式工程的运行时、窗口和真人体验。

## 二进制资产门禁

本仓采用 [Radish 系列资产规则 v1](https://github.com/RadishIntelligence/.github/tree/main/asset-policy/v1)。单个二进制超过 5 MiB 时须登记例外，新增二进制合计超过 10 MiB 时提示复核。本仓的输出路径和例外以 [policy.tsv](../../.radish-assets/policy.tsv) 为准。

新克隆在仓库根目录运行 `git config --local core.hooksPath .githooks` 启用本地钩子。PR 检查会核对新增提交中的资产。可用 `bash .radish-assets/check.sh --staged` 检查暂存区。
