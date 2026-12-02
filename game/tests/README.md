# Kernel Probe

Step 2 的临时探针。旧工厂脚本暂存在 `game/scripts/probe_factory/`，只用于确认内核能否脱离旧 Boot 和 UI 运行；它还不是最终 `scripts/core/` 布局。

运行：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/kernel_probe.gd
```

探针覆盖：

- base model 的最小产线（采集器 → 传送带 → 反应器 → 终端仓）和物料守恒。
- base model 的 codec 快照 / 解码 / 继续生产。
- integrated model 的 core、grid 初始化和一秒钟推进。
- integrated model 的 schema 9 codec 快照 / 解码。

2026-12-02：20 项断言 0 失败；退出时 16 个对象 / 15 个资源仍被引用，与旧 Demo 已知基线一致。结果见 [W49 周志](../../docs/devlogs/2026-W49.md)。

通过后，下一步才是把 `probe_factory` 中真正需要的文件收进 `scripts/core/`，并接最小 3D 视图。
