# RadishCatalyst Formal Project

这是正式项目的 Godot 4.7 工程，唯一产品线。旧 Demo 在仓库根 `client/`，仅作对照；内核提取通过后移入 `legacy/`。

## 运行

```bash
godot --path game
```

启动 Godot 前按项目约定告知萝卜SAMA。

## 结构

- `scenes/boot/`：正式 Boot。
- `scenes/world/`：正式世界场景（待建）。
- `scripts/core/`：从旧 Demo 吸收的模拟内核。
- `scripts/view/`：3D 视图、相机、输入。
- `scripts/ui/`：HUD、面板、菜单。
- `data/`：物品、配方、建筑、研究、任务数据。
- `assets/`：正式美术资产；旧 3D 原型只作占位。
- `tests/`：内核回归与 headless harness。

## 规则

- 运行时禁止 import `client/` 或 `legacy/`。
- 内核从 `client/scripts/factory` 提取，带测试；不复制旧 UI、场景或旧存档 codec。
- 新美术、新任务、新 UI、新内容从这里开始。
- 第一里程碑：极简核心 + 10–15 分钟垂直切片，见 [Formal Project Reset V1](../docs/planning/formal-project-reset-v1.md)。

## 当前状态

Step 2 headless 探针已通过：base model、integrated core / grid 与 schema 9 codec 均可在本工程运行。当前 `scripts/probe_factory/` 是临时整目录副本；下一步收窄为 `scripts/core/`，补存档事务，再接最小 3D 切片。证据见 [W49 周志](../docs/devlogs/2026-W49.md)。
