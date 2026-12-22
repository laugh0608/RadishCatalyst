# Demo Presentation Rebuild V1

更新时间：2026-07-12

状态：已暂停；`R1` 最终参考图复核未通过，`R2-A` 两轮生成也未产出可接入场景板。项目转入目的、结构与个人 + AI 开发方式复盘，本专题不自动续接。

## 背景与问题

2026-04 至 2026-07 期间，表现层先后使用 `draw_rect` 叠线、SVG 分件、`Polygon2D` 拼装和脚本生成 PNG 四代介质，共堆积约 20 个视觉层脚本、1.5 万行绘制代码，层与层以"降权"方式共存。多轮截图复核证明这条路线的上限是示意图：画面始终读成流程图与色块，而不是游戏。

2026-07-02 项目级复盘判定失败根因是介质而不是执行：代码生成美术无法跨过"像一款游戏"的门槛。本专题把表现层一次性切换到"真实资产 + 引擎场景组合"，并按包删除旧视觉层。

## 玩家价值

- 看到：真实贴图的岩地与金属平台、有体积和材质的设备、有形象的角色和敌人。
- 做：与之前完全相同的纵切操作——修核心、采晶体、入料加工、整备、抗污染、写入核心。
- 理解：这是一款 2D 工业科幻 ARPG，而不是规划板。

## 素材来源

- 主管线：AI 生成，提示词与风格规范见 [AI Art Prompt Library](../pre-formal/reference/ai-art-prompts.md)。
- 补位与兜底：CC0 免费素材包，见 [Free Asset Pack Candidates](../pre-formal/reference/free-asset-pack-candidates.md)；角色行走动画优先由素材包承担。
- 设备风格锚点定稿存 `assets/reference/style-anchor.png`；宽幅场景的构图、透视、尺度与密度同时以 [首屏宽幅参考原图](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-06-25-demo-first-screen-wide-reference.png) 为参照。

## 范围与分包（串行推进）

### P0 素材锚定包

- 提示词库与素材目录已建立（本包文档部分已完成）。
- 萝卜SAMA 生成第一批基础反应器候选，审阅定稿风格锚点。2026-07-04 已定稿 `a0_reactor_v4`。
- 第二批首屏核心设备与第三批地面 tile 已通过审阅；主候选已处理到 `client/assets/sprites/demo_presentation_rebuild/` 与 `client/assets/tiles/demo_presentation_rebuild/`。
- 下载评估 1 到 2 个 CC0 素材包作为角色补位与兜底；该项不阻塞已审定设备 / 地面进入 P1。
- 出口：锚点定稿，第二、三批核心素材通过审阅并形成可提交运行时资产。

### P1 首屏重建包

- 用 `TileMapLayer` 铺基地首屏地面：异星岩地 + 金属平台，tile 64px。
- 前哨核心（受损 / 修复）、基础反应器、储存、整备台、过滤器改为独立小场景：`Sprite2D` 主体 + 状态灯节点 + 既有交互组件，编辑器内摆放。
- 玩家挂真实 sprite，移除 `player_controller.gd` 的 `_draw()` 绘制；敌人同理。
- 首屏范围内关闭全部旧视觉层。
- 出口：新档首屏截图对比锚点参考成立。
- 2026-07-05 进度：首屏核心区主体、玩家可见性和真实资产主读法已成立；后续不继续围绕首屏做同类调参。
- 2026-07-06 复盘：实机截图证明"资产已接入"不等于"首分钟成立"；设备堆叠、旧语义轮廓、HUD 截断和交互范围仍破坏玩家读法。

### R0 首分钟体验重基线包

- 暂停 `P2` 录像与 `P3` 删除收口，不再把单张定点截图当作阶段通过证据。
- `Boot` / `GameRoot` / 地图链路是正式项目入口，Godot 打开主场景不能只看到空壳节点；不新增临时工作台场景名来绕开正式项目。
- 开局只保留玩家、损坏前哨核心和少量环境道具；基础反应器、储存、整备台、过滤器、采集器和控制台不得一开始挤在首屏。
- 修复核心后，下一步必须能在场景中看到晶体簇，并以晶体 / 残骸采集作为明确目标。
- 修复核心后，晶体路径需要同步出现中段管线、路径道具、工作灯和残骸提示，避免下一目标只靠 HUD 文案成立。
- 旧规划色块、旧 art pass、交互物语义轮廓先硬禁用，后续 `P3` 再删文件和修剪检查。
- 收紧交互范围；玩家不站到目标前方时不应提前弹出交互提示。
- 当前目标优先交互覆盖"恢复前哨"和"勘探晶体矿脉"，但远距离目标仍必须在玩家朝向前方。
- HUD 先收束为可读的目标、状态和当前交互提示，不继续堆小字。
- 角色首版不要求完整动画组，但静态 sprite 不得按方向整张旋转；先用固定朝向 / 翻转 / 轻微步态摆动替代。
- 出口：新档第一分钟截图序列能读成"损坏核心 -> 修复 -> 去晶体矿脉采集"，且没有旧流程图色块突然出现。
- 2026-07-08 进度：首轮实机截图暴露靠近晶体时旧层回流和晶体路径不够可读；已补 `GameRoot` 末尾压制、核心到晶体中段路径资产和修复前 / 修复后显隐检查，下一步必须重跑正式入口截图序列。

### R1 地形+光影地基包

2026-07-09 架构级路线决策。`R0` 补的是首分钟流程读法（保留复用），但实机对比 [首屏宽幅参考原图](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-06-25-demo-first-screen-wide-reference.png) 暴露真正打转根因：参考图是一张一次性画出的整幅场景，地形、光影、投影、色调同源；当前实机是把各自独立生成的 sprite 摆在近黑空背景上，缺的是场景地基而不是资产数量。

铁律：**地基不成立就不摆任何物件。** 按下面顺序做，每步出截图对比锚点：

2026-07-11 调色板决策：反应器风格锚点继续约束设备材质、视角和左上光向；宽幅参考图约束场景图底关系。地表采用浅暖砂岩灰，建筑保持暗青灰金属，旧暗青岩地只作深阴影，不再作地表主色。

1. 连续地形层：`TileMapLayer` 用 `alien_rock_ground` 等既有 tile 铺满相机视野，替换近黑空背景。
2. 基地平台层：`metal_platform_floor` 拼出有边界的基地落座面，把散落物件收拢进基地区。
3. 全局光照 + 色调：复用资产烘焙的统一左上光，以 `CanvasModulate` 建立整体 color grade，并用区域地面保留暖基地 / 冷晶体与污染带差异；无 normal map 时不强接只会均匀增亮的 `DirectionalLight2D`。
4. 接地阴影：每个建筑 / 物件一层落地投影，消除悬浮感。
5. 构图收拢：物件按"焦点核心站 + 前中后景疏密"重摆，不做均匀网格平铺。

前四步是"像不像游戏"的主体。旧视觉层继续硬禁用，本包不删文件（留给 `P3`）。

2026-07-11 进度：第 1、2 步已通过正式入口截图验收。C1 / C2 三个真实候选以 4x4 宏块保留完整纹理关系，连续浅暖砂岩无黑底，暖灰金属平台以明确边界承托损坏核心、玩家和修复后路径设备；当前进入第 3 步统一光向与整体色调，不继续同类 atlas 调参。

2026-07-12 进度：第 3 步已通过正式新档 / 修复核心后截图验收。首轮场景级暖色调导致全屏偏黄褐，唯一一次根因修正改为压红、保蓝的中性日光基线；活跃首屏与晶体路径 sprite 归一 RGB、保留状态 alpha，基地浅暖地面、暗青金属与晶体冷色差异成立。下一步进入第 4 步接地阴影，不继续调色。

2026-07-12 进度：第 4 步首轮通过正式新档 / 修复核心后截图验收。新增可复用 `GroundShadow` 原生 `Sprite2D` 组件，直接引用目标贴图透明轮廓，按物件高度贴合脚底并统一向右下压缩投影；首屏核心、玩家、可见基地设备和修复后晶体路径关键物件同步显隐。阴影未形成大片黑污，未遮挡平台纹理、能量灯、交互环或 HUD 提示；玩家旧 `_draw()` 圆形假阴影已移除。下一步进入第 5 步构图收拢，不继续调阴影。

2026-07-12 进度：第 5 步第二轮通过正式新档 / 修复核心后截图验收。运行时平台与晶体地面改为非对称轮廓，首屏道具收成核心主体、右侧支撑物和下方前景设备簇；修复后主晶体保持既有玩法锚点并提高视觉权重，卫星簇、工作灯和残骸沿右上 / 右下形成层次。首轮因平台下半部空金属场过大未通过，唯一根因修正只收紧平台轮廓；第二轮确认基地首屏同时满足场景成立四要件，`R1` 不再继续同类调参。

2026-07-12 最终复核：萝卜SAMA 以正式新档实机截图再次对照宽幅参考图，撤回上述通过结论。四要件只能证明局部没有黑底、悬浮和均匀撒点，不能证明整景达到目标；独立切图的透视 / 比例不统一、正交平台拼块、受流程显隐限制的稀疏首屏和大面积原型 HUD 仍使画面读成贴图拼盘。同一介质两轮已失败，`R1` 到此停止，不再缩平台、挪 sprite、补 tile 或调阴影。

- 不做：不新增玩法 / 区域 / 资源 / 存档字段；不新增程序绘制视觉层或色块拼装；不新建检查脚本文件。
- 原出口（最终未满足）：基地首屏满足下方四要件且参考图对比成立；同一步最多重试一次，仍不成立升级为素材 / 介质决策。

### R2 统一宽幅场景地基包

玩家目标：新档第一眼应接近宽幅参考图的完整工业前哨，而不是先识别出地砖、平台块和若干独立设备；修复核心后仍能保留同一整景，只改变状态主体与可交互前景。

- 介质：以一张真实宽幅场景板 `Sprite2D` 承载浅暖地形、不规则平台边界、道路 / 高差、静态管线、围栏、工作灯、背景设施和远景环境密度；其上叠加独立的玩家、状态核心、关键交互设备、碰撞 / 锚点和反馈层。
- 烘焙边界：场景板不得包含玩家、HUD、文字、受损 / 修复核心、会显隐或变状态的交互设备；应为核心和 3 到 4 台关键设备留下清楚插槽，并保留现有首分钟出站路径。静态背景设施可承担工业密度，但不可伪装成可交互主体。
- 统一性：场景板与交互资产都使用同一 3/4 俯视透视、左上光向、浅暖地表和暗青灰金属体系；相机尺度、角色 / 建筑比例及 HUD 占比按宽幅参考图重新校准。
- 实现边界：继续使用真实栅格资产与 `Sprite2D`，不新增 `_draw()`、`Polygon2D`、`ColorRect`、脚本生成贴图或程序绘制视觉层。`R1` 代码暂作过渡，待 `R2` 正式入口成立后再随 `P3` 清理。

串行开发包：

1. `R2-A` 场景板生成：独立图像会话只生成并落盘最多 3 张候选，不承担审阅、处理、代码接入或 Godot 验证。
2. `R2-B` 场景板审阅与接入：独立执行会话缩放检查、确认交互插槽 / 路径 / HUD 安全区，定稿后接入正式地图；不在此会话生成图片。
3. `R2-C` 交互资产生成：另开图像会话，生成同机同视角的核心状态对与同透视关键设备；玩家若现有形象无法统一，再作为单独素材类别处理。
4. `R2-D` 正式入口整合：叠加交互层、碰撞与反馈，校准相机和 HUD；从 `Boot -> GameRoot -> VerticalSliceMap` 取得新档 / 修复后截图并复核。

出口：两态截图在统一透视、尺度层级、工业密度、地形 / 平台融合和主场景占比上实质接近宽幅参考图，同时核心、玩家、能量灯和交互提示清楚可读。只满足原四要件不再算通过；同一实现方式第二轮仍失败即停手升级。

本包不做：`P2` / `P3`、玩法 / 区域 / 任务 / 存档扩展、素材包横向扩充、工程整改 `H1` 到 `H4`。

2026-07-12 最终结果：两轮各 3 张候选均无可定稿项。第二轮已能把晶体工作面移到右侧，并分别改善路径或插槽，但没有候选同时满足连续路径、`1 + 3~4` 交互插槽、静态 / 交互设施语义与 HUD 安全区。根因主要是生成模型不能稳定控制多项精确空间约束，次要是单张生成式场景板不适合作为运行时玩法装配底板；不是继续细化提示词可以解决的问题。

决策：触发两轮失败闸门，停止第三轮生成，不进入 `R2-B` / `R2-C` / `R2-D`。候选保留在 `assets/art-intake/2026-07-12-batch01/` 与 `batch02/` 作为失败证据；后续路线由 [Project Purpose And Solo AI Development Review](../pre-formal/planning/project-purpose-and-solo-ai-development-review.md) 重新决定。

### P2 三区扩展包

- 晶体矿脉、污染边界、核心稳定站换用同一资产家族：地面变体 tile、晶体簇、污染贴花、核心稳定站主体。
- 出口：四个核心区截图对比成立，录制第一段 60 秒实机录像。
- 2026-07-05 进度：晶体 / 污染地面、远场采集器 / 过滤器和核心稳定站主体已接入；当前只补三区定点截图证据，失败时只收束对应场景摆位、范围和可读性。
- 2026-07-06 复判：2 / 5 / 6 号定点截图不能代表连续体验成立；待 `R0` 通过后再重做路径截图 / 录像判断。

### P3 旧层清除收口包

- 删除旧视觉层脚本与对应场景节点、`sprite manifest` 和生成脚本 `tools/generate_demo_first_screen_raster_assets.py`。
- 修剪因删层失效的检查脚本；不新建检查。
- 出口：`client/scripts/map/` 只保留运行时与新表现结构，行数账目写入周志。

## 旧层处置清单

先硬禁用，后续 `P3` 删除（纯视觉层、历代 art pass 与交互语义轮廓）：

`demo_initial_art_identity_layer`、`prototype_visual_priority_layer`、`demo_industrial_base_visual_layer`、`demo_crystal_resource_visual_layer`、`demo_pollution_boundary_visual_layer`、`demo_core_stabilization_visual_layer`、`demo_first_industrial_path_visual_layer`、`demo_first_industrial_path_handoff_art_pass`、`demo_crystal_workface_asset_art_pass`、`demo_base_handoff_asset_art_pass`、`demo_playable_scene_rebuild_layer`、`demo_base_first_screen_scene_layer`、`demo_base_first_screen_art_pass`、`demo_base_startup_presentation_layer`、`demo_default_path_asset_language_art_pass`、`demo_scene_focus_depth_layer`、`demo_region_industrial_value_layer`、`demo_core_scene_space_layer`、`demo_pollution_short_challenge_readiness_art_pass`、`demo_pollution_to_core_handoff_art_pass`、`demo_base_completion_outcome_art_pass`。

保留并逐步瘦身（承担玩法与运行时职责）：

`vertical_slice_map` / `vertical_slice_map_surface`（场景承载结构）、`current_objective_guidance_layer`（目标指引，改为轻量高亮）、`interactable_target_selector` / `interactable_visual_refresher`（交互反馈）、`enemy_counterattack_runtime`、`phase_well_frontier_runtime`。

`VerticalSliceMap.tscn` 中的旧 `ColorRect` / `Polygon2D` 装饰节点随 `R0` 先硬禁用，后续 `P3` 分区清除。

## 不做

- 不新增玩法、区域、资源、任务、配方、敌人种类或存档字段。
- 不新增临时工作台、临时 Demo 场景或一次性编辑器专用入口；编辑器可见性必须回到正式场景。
- 不新增 `client/scripts/checks/` 检查脚本文件；只维护已有检查或修剪失效检查。
- 不做完整动画组；角色首版允许静态 sprite + 程序位移与旋转。
- 不追最终美术质量；目标是"低保真但成立的游戏画面"。
- 不新增程序绘制视觉层、脚本生成贴图或色块拼装作为画面主介质。

## 场景成立四要件（验收硬口径）

`R1` 的四要件仍是必要条件，但已证明不是充分条件。`R2` 还必须满足：统一 3/4 俯视透视与尺度、地形 / 平台 / 静态工业结构同源成景、首屏工业密度接近宽幅参考图、HUD 不压缩主场景。缺任一条即判不成立，真实资产平铺或局部检查全绿都不算通过。

## 验收与证据

- 每个包收口做一次实机截图，对比 `assets/reference/style-anchor.png` 与 [首屏宽幅参考原图](https://github.com/laugh0608/RadishCatalyst/blob/2fe1320b710daf070a383eed4e00c972933b7bb2/assets/concept-art/2026-06-25-demo-first-screen-wide-reference.png)，按"场景成立四要件"给出具体差距清单；同一实现方式最多重试一次，仍失败升级为素材 / 介质决策。
- `R0` 当前以新档第一分钟截图序列为主证据；未通过前不恢复 `P2` 录像。
- P2 起每周录制 60 秒实机录像作为唯一主进度证据。
- 自动检查只兜底资源加载、场景引用和主线可完成。
- 专题出口：四核心区真实资产渲染、玩家敌人有 sprite 形象、旧层删除完毕、录像可被不了解项目的人识别为一款 2D 工业科幻游戏。

## 取代关系

本专题取代以下专题的未尽事项，相关文档保留作历史记录，不再单独推进：

- `demo-playable-ui-and-art-pass-v1`（执行线整体并入）
- `demo-base-first-screen-asset-quality-pass-v1`
- `demo-base-first-screen-raster-art-pack-v1`
- `demo-base-first-screen-scene-v2`
- `demo-playable-scene-rebuild-v1`
- `demo-first-screen-assetized-scene-v1`
- `demo-crystal-workface-assetized-scene-v1`
- `demo-base-handoff-assetized-scene-v1`
- `demo-industrial-base-visual-and-scene-v1`（视觉余项）

核心循环与叙事节拍专题（`demo-core-loop-playable-v1`、`demo-narrative-beats-v1`）在本专题期间挂起，重建完成后恢复。
