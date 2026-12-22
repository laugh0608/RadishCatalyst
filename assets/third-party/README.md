# Third-Party Asset Packs

本目录存放下载的第三方素材包原件，目录内容不进版本库（见根 `.gitignore`），只有本 README 提交。

## 使用方式

1. 下载或引入外部包前，说明来源、许可、版本和落盘影响，取得当次授权。每包使用独立 `<pack-name>/` 目录，保留包内 license 或说明文件。
2. 正式项目按[小样来源策略](../../docs/design/formal-art-proof-plan-v1.md#来源策略)逐项核对 CC0 包与贴图。旧二维[候选清单](../../docs/archive/pre-formal/reference/free-asset-pack-candidates.md)仅适用于旧 Demo，该线只引入 CC0 或允许修改的免费商用包。
3. 经处理并确认接入的运行资源按所属工程放入 `game/assets/` 或 `client/assets/`，原包不直接被工程引用。
4. 在对应资产清单记录实际文件、来源、许可与改动。旧线采用 CC-BY 类素材时同时在 credits 记名。
