# Formal Save V1

- `formal_codec.gd`：正式 schema v1，保存身份、时钟 / ticks、实体、核心 / 研究、库存 / 背包、发现、扩建计数、电力连接。
- `store.gd`：临时档写入 → 哈希与解码校验 → 备份主档 → 发布 → 元数据；主档损坏时回退 `autosave.bak.json`。
- v1 不持久化统计窗口历史；只保存 `statistics_ticks`，读档后重建空统计窗口。模拟时钟以 ticks 为准，`time` 是派生值。
- 运行时存档根为 `user://saves`；[探针](../../tests/README.md)使用仓库内的独立批次，保留主档与备份。
- 后续当统计面板成为玩家可见功能时，再为统计历史增加正式持久化与版本迁移。

## 首程供给

正式 schema v1 沿用已有字段。`factory_integrated_starter_v1` 保持原预置线，`factory_first_run_v1` 对应新档。新档按供给重建初始物料账，校验预置设备、装配、北线接带和守恒。电芯固定配发 5 枚，本首程不提供制造、转移或回收电芯的操作，读档时可由剩余整芯和燃烧刻度重建已用数量及释能。若开放补充或回收，应重新评估这项约束。

`completed` 仍是加工批次计数。任务进度按[首程生产事实](../../../docs/features/factory-first-journey-guidance-v1.md#正式项目灰盒首程)派生，建造预览、临时提示和面板不写盘。原程序不识别新供给。
