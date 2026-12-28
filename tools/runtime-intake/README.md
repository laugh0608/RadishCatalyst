# Runtime Intake

本目录存放仓库内忽略提交的复测批次。[Godot 启动授权与隔离要求](../../docs/process/agent-collaboration.md#godot-启动授权)适用于所有入口。保留原档、日志及证据，复跑另建批次。禁止写用户正式存档目录或系统临时目录。

## 正式工程 `game/`

| 用途 | 相对本目录的路径 | 入口 |
| --- | --- | --- |
| 自动存读与场景探针 | `check-runs/formal-first-run/<专题>/<批次>/` | [正式探针](../../game/tests/README.md) |
| 两工程内核对照 | `check-runs/formal-catalyst-parity/<批次>/` | [两处晶矿](../../game/tests/README.md#两处晶矿的内核对照) |
| 普通试玩 | `review-worlds/formal-first-run-<批次>/` | [review](../../game/tests/README.md#隔离试玩) |
| 单核心试玩 | `review-worlds/formal-first-run-core-<批次>/` | [core-review](../../game/tests/README.md#单核心真人试玩) |

普通 `review` 省略批次名会使用 `review-worlds/formal-first-run/`。新档观察选空批次，跨进程继续按同一轮约定交接。复核保留档仅从核对过的目标世界副本继续。窗口原图落点见各探针说明。

## 旧 Demo `client/`

- [工厂检查](../README.md#正式工厂定向检查)使用独立的 `check-runs/<专题>/` 和 `review-worlds/<专题>/`。旧 Boot 入树前须分别设置二维目录和工厂根，见[双根隔离示例](../../docs/reference/godot-runtime-verification-guide.md#脚本骨架模板)。
- `review-worlds/current/` 是旧二维 `run-slice-save-review-worlds` 的默认目录。Shell 与 PowerShell 脚本都会启动 Godot。[对应启动器](../../legacy/client-demo/scripts/tools/slice_save_review_launcher.gd)只注入二维目录，禁止从这里进入工厂。
- `YYYY-MM-DD-<专题>/` 保留旧专题脚本、隔离档和证据。按原批次记录回查。
