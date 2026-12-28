# RadishCatalyst / 异星催化

RadishCatalyst 是一款以异星化工生产经营为核心、探索反哺生产并逐步拓展角色成长和协作的工业科幻游戏。产品方向见 [Production-Centered Direction](docs/product/production-centered-direction.md)。

> 第一次得到它时，玩家觉得自己很幸运；后来能够稳定制造它时，玩家觉得自己掌握了这个世界的一部分。

我们希望玩家把异星探索中的偶然发现，逐步转化为能够理解、复现和扩展的生产能力，再用自己的工业成果开拓新的未知。设计思路见 [Discovery And Industrial Reproduction](docs/design/discovery-and-industrial-reproduction.md)。

根目录 `README.md` 只保留仓库总览和稳定入口。当前阶段、当前重点、当前不做和退出条件统一以 [docs/planning/current.md](docs/planning/current.md) 为准。

## Start Here

- 项目文档总入口：[docs/README.md](docs/README.md)
- [产品路线图](docs/planning/roadmap.md) · [六大能力与子专题](docs/features/capability-map.md)
- [项目架构与进度图](docs/architecture/architecture-map.html)（在本地浏览器打开，可搜索模块与查看上下游）
- 正式项目工程：[game/README.md](game/README.md) · [运行时架构图](docs/architecture/formal-game-runtime-v1.md#runtime)
- 旧二维空间工厂玩家帮助：[wiki/guides/spatial-factory-basics.md](wiki/guides/spatial-factory-basics.md)
- 日常推进短入口：[docs/planning/daily-start.md](docs/planning/daily-start.md)
- 当前阶段真相源：[docs/planning/current.md](docs/planning/current.md) · [进度图](docs/planning/current.md#progress) · [接下来的事项](docs/planning/current.md#next-actions)
- 周志索引：[docs/devlogs/README.md](docs/devlogs/README.md)
- 参与贡献：[CONTRIBUTING.md](CONTRIBUTING.md)
- 社区行为准则：[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- 安全策略：[SECURITY.md](SECURITY.md)

## Repository Hygiene

- 仓库文本文件统一使用 UTF-8（无 BOM）、LF 和文件末尾换行；默认格式由 `.editorconfig` 和 `.gitattributes` 约束。
- 提交前至少执行匹配的最小验证；正式 `game/` 按[探针与隔离试玩](game/tests/README.md)选取验证。启动 Godot 前须取得[本次授权](docs/process/agent-collaboration.md#godot-启动授权)，包括导入和 headless。
- 当前仓库还没有 Docker 构建入口；根目录 `.dockerignore` 只提供保守的上下文裁剪基线，避免把编辑器缓存、Git 元数据和生成目录打进未来容器上下文。

仓库静态检查

```powershell
pwsh ./scripts/check-repo.ps1
pwsh ./scripts/check-game.ps1
pwsh ./scripts/check-docs.ps1
```

macOS / Linux / Git Bash / zsh 可执行：

```bash
./scripts/check-repo.sh
./scripts/check-game.sh
./scripts/check-docs.sh
```

归档旧 Demo 静态复查单独使用 `CHECK_CLIENT_WITH_GODOT=0 sh ./legacy/checks-2d/check-client.sh`。PowerShell 见[本地验证](CONTRIBUTING.md#本地验证)。

## Repository Layout

- `game/`：正式 Godot 客户端工程（唯一产品线）。
- `legacy/`：已完成 Step 3 归档的旧 Demo 工程（`client-demo/`）与旧二维检查脚本（`checks-2d/`），仅供对照回查。
- `assets/`：可提交的源资产、设定图、音频源文件等。
- `tools/`：项目脚本、数据处理、构建或导出辅助工具。
- `scripts/`：仓库治理、正式工程静态检查与文档检查脚本。
- `docs/`：策划、设计、架构、规划、参考与归档文档（含尚未进入实现的[服务端](docs/planning/server.md)与[官方辅助工具](docs/planning/official-tools/README.md)规划）。
- `wiki/`：未来面向玩家的 Wiki 源内容。
- `.github/`：PR 模板、GitHub Actions 和 ruleset 模板。

## License

本仓库采用 source-available 许可证。代码和资料可在授权平台上查看和学习，但默认不授予复制、修改、再分发、商用或衍生作品权利。详见 [LICENSE](LICENSE)。
