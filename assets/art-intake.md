# Art Intake

`assets/art-intake/` 仅在本机保存候选批次、制作源、测试截图及审阅记录。首次使用时按需创建批次目录。该目录由根 `.gitignore` 忽略，[资产规则](../.radish-assets/policy.tsv)禁止提交其中的文件。说明保留在目录外。

## 批次与接入

1. AI 图像按[生成与审阅工作流](../docs/process/image-generation-and-review-workflow.md)建立 `assets/art-intake/YYYY-MM-DD-batchNN/`，用能识别类别、方向和版本的文件名。正式三维小样按[制作管线](../docs/design/formal-art-proof-plan-v1.md#资产来源与管线)记录来源、版本、参数、哈希和审阅状态。
2. 保留原件与批次记录，区分候选、确认方向和实际接入。清理前另行核对范围并取得授权。
3. 正式项目通过验收并确认接入的运行资源归 `game/assets/`。旧 Demo 的像素素材归 `client/assets/`，历史锚点见[参考目录](reference/README.md)。工程不直接加载候选批次。

## 旧二维素材处理

素材整理优先使用 `tools/prepare_art_asset.py`，先用系统 Python 执行环境诊断：

```bash
python3 tools/prepare_art_asset.py --check-env
```

如需实际裁切、去底或缩放，须在取得当次安装授权后使用项目本地虚拟环境安装 `tools/requirements-art.txt`，不要依赖系统 Python 自带 Pillow。
