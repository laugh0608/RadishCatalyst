# Assets

可提交的项目源资产目录，例如设定图、源音频、可编辑美术文件和资产说明。

大型二进制资产在提交前应确认是否适合进入 Git，必要时再引入 Git LFS 或外部资产管理方案。

## 用途与路径

- [候选批次与接入说明](art-intake.md) · `assets/art-intake/` 仅在本地保存原始候选、制作源与审阅证据。
- [历史概念图归档](../docs/reference/asset-inventory-and-transition-v1.md#历史概念图归档)：项目早期的视觉方向、世界观氛围和 UI 参考原图。
- [reference/](reference/README.md) 保留旧路线锚点与对照图。
- [third-party/](third-party/README.md) 暂存已获准下载的第三方素材包原件，原包不进版本库。

## 运行资源

- 正式项目按[美术规范](../docs/design/formal-art-bible-v1.md)和[小样验收](../docs/design/formal-art-proof-plan-v1.md)核对来源、许可、导入与接入范围。确认接入的运行资源归 `game/assets/`，保留候选只代表审阅结果。
- 旧 Demo 运行资源归 `client/assets/`，回查[旧来源及导出映射](../docs/reference/asset-source-and-export-map.md)。正式工程不直接加载旧工程或审阅目录中的资源。
