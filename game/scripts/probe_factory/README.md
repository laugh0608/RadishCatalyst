# Temporary Probe Copy

2026-12-02 Step 2 headless 探针用的 `client/scripts/factory` 整目录副本，脚本内路径已改为 `res://scripts/probe_factory/`。

它不是最终内核布局。下一步只保留必要模块到 `scripts/core/`，其余 UI、旧 codec 链和旧规则删除；正式项目不 import 本目录。
