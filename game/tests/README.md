# Game Probes

Step 2 的 headless 探针。运行时内核在 `game/scripts/core/`（13 个文件），正式存档在 `game/scripts/save/`；旧 codec 只保留在 `tests/legacy_save/` 作为测试夹具。

## Kernel Probe

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/kernel_probe.gd
```

覆盖 base model 最小产线、物料守恒、base codec、integrated core / grid 与 schema 9 codec。2026-12-02：20 项断言 0 失败。

## Save Probe

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/save_probe.gd
```

覆盖 core + collector + belt + storage + reactor + refinery 的创建、保存、主档读回、首帧状态一致、继续 3 秒、第二次保存、损坏主档回退备份与目录列表。2026-12-02：18 项断言 0 失败。

`legacy_save/` 不是正式运行时存档层；正式存档见 [scripts/save/README.md](../scripts/save/README.md)。
