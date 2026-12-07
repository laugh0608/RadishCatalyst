# Legacy Save Fixture

2026-12-02 从旧 Demo `client/scripts/factory/save` 移入，仅用于 kernel probe 的 base / schema 9 codec 对照。

- 只保留 V1、V2、V3、V6、V9 codec 及必要 validator。
- 不是正式运行时存档层；正式项目会新建 schema v1，不加载本目录。
- 内部路径已改为 `res://tests/legacy_save/`，模型引用指向 `res://scripts/core/`。
