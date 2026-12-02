# Kernel Probe

Step 2 的 headless 探针。运行时内核已收窄到 `game/scripts/core/`（13 个文件）；旧 codec 链只保留 V1 / V9 与必要 validator，放在 `tests/legacy_save/` 作为测试夹具，不是正式运行时存档层。

运行：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/kernel_probe.gd
```

探针覆盖：

- base model 的最小产线（采集器 → 传送带 → 反应器 → 终端仓）和物料守恒。
- base model 的 codec 快照 / 解码 / 继续生产。
- integrated model 的 core、grid 初始化和一秒钟推进。
- integrated model 的 schema 9 codec 快照 / 解码。

2026-12-02：20 项断言 0 失败；收窄后 16 对象 / 15 资源警告消失。结果见 [W49 周志](../../docs/devlogs/2026-W49.md)。

下一步：新建正式 schema v1 / 最小存档事务，再接最小 3D 视图与 5 步任务切片。
