# Formal Save V1

- `formal_codec.gd`：正式 schema v1，保存身份、时钟 / ticks、实体、核心 / 研究、库存 / 背包、发现、扩建计数、电力连接。
- `store.gd`：临时档写入 → 哈希与解码校验 → 备份主档 → 发布 → 元数据；主档损坏时回退 `autosave.bak.json`。
- v1 不持久化统计窗口历史；只保存 `statistics_ticks`，读档后重建空统计窗口。模拟时钟以 ticks 为准，`time` 是派生值。
- 运行时存档根为 `user://saves`；探针使用 `user://formal-save-probe`。
- 后续当统计面板成为玩家可见功能时，再为统计历史增加正式持久化与版本迁移。
