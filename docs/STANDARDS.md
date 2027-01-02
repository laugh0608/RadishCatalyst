---
maintenance: normative
---

# RadishCatalyst 文档编写标准与规范（轻量版）

本规范对齐 [RadishIntelligence/.github `agent-policy/v1`](https://github.com/RadishIntelligence/.github/tree/main/agent-policy/v1)，定义 `docs/` 下文档的元数据、同步分级、导航索引与生命周期约定。文档变更历史由 Git 维护，不在 Markdown 内手工维护语义版本号或文末版本表。

## 1. 极简 Frontmatter 元数据

新正文和修改过的专题在文件顶部声明 YAML frontmatter。未触碰的存量文档沿用原貌。既有周志与历史归档修正链接时保留原记录。

```yaml
---
maintenance: living
status: open
statusNote: 等待上游契约确认（仅 partial / blocked 时必填）
---
```

### 字段约定（正交职责，互不替代）

| 字段 | 回答的问题 | 受控取值 | 说明 |
| --- | --- | --- | --- |
| `maintenance` | 这份文档由谁负责保持现状正确？ | `frozen` / `living` / `normative` | 新建及实质改写文档必填：`frozen`=定格留档（只勘误不追更）；`living`=随代码或阶段进展同步更新；`normative`=长期约束（动相关代码前必读） |
| `status` | 这项方案或任务做完了没有？ | `open` / `partial` / `done` / `blocked` / `closed` | 计划与方案类文档使用；**只写受控词本身**，严禁混入表情、日期或叙述 |
| `statusNote` | 对当前状态的简短补充说明 | 非空单行文本 | `status` 为 `partial` 或 `blocked` 时必填；无补充则省略整行，不可留空字符串 |
| `authority` | 这份文档能否作为本仓开发依据？ | 缺省或 `reference` | 缺省即本仓权威；仅外来材料、个人笔记或外部调研标 `reference`（仅参考，不据此排期或改代码） |
| `projectLifecycle` | 整个项目当前处于什么推进状态？ | `active` / `maintenance` / `paused` / `frozen` | **仅项目状态主文档（`current.md`）使用**，与文档级 `maintenance` 正交：`active`=持续主线迭代（发正式版 ≠ 转维护）；`maintenance`=发布后观察维护（**非只读，不代表停止迭代**）；`paused`=外部阻塞暂缓（**非只读**）；`frozen`=整仓只读归档（**唯一**只读锁定态）。**AI 不得因发版或收口自行切换，须由萝卜SAMA当次明确决定** |
| `lifecycleNote` | 对项目生命周期状态的简短补充 | 非空单行文本 | `projectLifecycle` 为 `paused` 或 `frozen` 时必填；存在时须同时声明 `projectLifecycle`，不可为空字符串 |

- **判定顺序**：目录级参考/归档分区（如 `reference/`、`third-party/`、`archive/`、`deprecated/`）优先于单文件字段。外来参考材料如需升级为正式规范，必须按本规范完成内容改造后再移出，禁止只删 `authority` 的“假提级”。
- **豁免文件**：`AGENTS.md`、`CLAUDE.md`、`README.md`、`CHANGELOG.md`、`SKILL.md`、第三方原件与自动生成产物不加上述 frontmatter。
- **机械校验**：仓库检查脚本对所有包含 frontmatter 的文档校验 `maintenance`、`status`、`statusNote`、`authority`、`projectLifecycle` 与 `lifecycleNote` 受控值及约束，确保机器与人工口径一致。

## 2. 三类文档入口与职责分离

| 入口角色 | 回答的问题 | 典型承载 |
| --- | --- | --- |
| **约束入口** | 动这块代码前不能违反什么红线与契约？ | 根 `AGENTS.md`、架构/领域 `normative` 专题 |
| **维护入口** | 当前做到哪一步、活跃阻塞与下一步是什么？ | `docs/planning/current.md` |
| **接入入口** | 新增一类同类模块具体要改哪些文件与注册点？ | 复杂子系统的 Onboarding/接入清单（按需建立，不与红线混写） |

## 3. 代码与文档的 A / B / C 分级同步义务

| 分级 | 触发条件 | 必需同步动作 |
| --- | --- | --- |
| **A 级** | 改变架构分层、公开契约、安全/隐私边界、数据格式或他人按文档做事的方式 | 同批更新对应专题正文与 `docs/planning/current.md` |
| **B 级** | 推进既有计划进度、完成阶段验收或切换活跃阻塞 | 在 `docs/planning/current.md` 维护当前状态，重要验收与决策记入当周周志。同步受影响的交接链接和派生视图 |
| **C 级** | 纯内部实现微调、局部修缺陷、不影响既有文档口径 | 仅写清晰的 Conventional Commit，不制造冗余文档改动 |

[产品路线图](planning/roadmap.md)定义阶段目标，[能力地图](features/capability-map.md)定义归属。行为、失败路径和验收标准归功能或技术合同。仅当合同本身改变时按 A 级改写正文。B 级若改变专题自身完成状态，同步其元数据，避免在多处复制任务清单。一次变更同时涉及 A、B 时按 A 级处理并保留验收记录。

<a id="derived-views"></a>

### 派生视图

- [离线进度图](architecture/architecture-map.html)和阶段图按上游事实更新。阶段、范围或证据变化时，核对节点、链接、状态和日期，保留既有节点 ID。`parent` 表示树中分组，`upstream` 表示直接前置或数据依赖，下游反向生成。可选分支不作为主线前置。
- 复核唯一 ID、父级、依赖无环、路径和锚点，逐项核对入口与证据是否匹配。交互或布局受影响时离线检查搜索、筛选、跳转与宽窄视口。节点数不代表完成率。

## 4. 纯导航索引、`deprecated/` 留档与方案写法

- **纯导航 `README.md`**：`docs/README.md` 及各子目录 `README.md` 仅承担导航职责（链接 + 简短标题），不在索引内堆叠长摘要、历史流水或易漂移的文档篇数；子目录已有独立 `README.md` 时，上级索引收敛为一行指针。
- **`deprecated/` 留档区**：已评估并明确决定不再实施、但保留了有价值实测数据或排错证据的方案，归入 `docs/deprecated/`（若尚未建立则按需新建）并标注 `status: closed` 与 `maintenance: frozen`，避免留在活跃规划目录误导后续会话。
- **方案与 ADR 写法**：
  - 待执行的实施计划直接给出唯一最优方案（不并列多方案推给执行者），写清**契约、边界、数据流与可验证验收标准**，不写死易过期的源码行号与整段改前改后代码；
  - ADR（架构决策记录）保持“结论前置 + 简述被否决替代方案及取舍理由”，防止后续重复踩坑。
- **坚守证据与测试底线**：文档中的验收口径必须与真实可执行测试/运行证据挂钩，严格区分静态检查、合成测试与真实环境验证，不以“静态复核”替代必要的运行测试。

<a id="archive-policy"></a>

### 历史归档与引用迁移

- 曾经实施、验证或用作决策依据的旧材料保留在[归档](archive/README.md)。工程重置前的专题按[原分类](archive/pre-formal/README.md)定位。保留文件名、原结论、失败证据和稳定锚点。`maintenance: frozen` 表示停止追更，不改变原任务的完成状态。
- 迁移前查文档、源码注释、工具输入、静态检查和图内引用。先确认是否依赖文件名、章节、原文或字节摘要。按[原位保留清单](archive/pre-formal/README.md#pinned)保护输入。旧源码注释可保留单向指针，实际引用直达归档正文。
- 同批更新入链、出链、历史快照间的互引和父子索引。旧计划的验收链接回到当时的证据，页首另给现行入口。原始对话按原貌留存。归档文档不作为阶段排期、新授权或正式验收依据。

## 5. 篇幅与检查

| 对象 | 预算 |
| --- | --- |
| 根协作入口 | 以 [AGENTS.md](../AGENTS.md#入口文件维护) 的正文预算和三行指针规则为准 |
| `docs/` 内 README、current、daily-start | 120 行硬上限，6,000 字符提醒 |
| 活跃专题 | 280 行提醒。按职责拆分，保留稳定锚点和上级导航 |
| 周志与参考正文 | 350 行提醒。优先收紧摘要或另列专项记录 |
| 归档正文 | 保留原貌，不作当前规则 |

<a id="automation"></a>

### 自动检查与人工复核

执行 `./scripts/check-docs.sh`、`./scripts/check-repo.sh` 与 `git diff --check`。Windows 入口和依赖见[本地验证](../CONTRIBUTING.md#本地验证)。两种平台共用 [Python 文档检查](../scripts/check-docs.py)。仓库治理同时运行检查器单测，PR 与发布检查沿用仓库入口。

| 检查项 | 自动检查范围 |
| --- | --- |
| 元数据 | 有头部就校验受控值、重复键、完整性和状态说明。按 Git 差异要求新增正文和修改过的专题有维护类型。现有周志、早期归档只改引用时不追补。`archive/pre-formal/` 正文统一冻结 |
| [引用与索引](../scripts/doc_links.py) | 仓库 Markdown 的本地路径、标题与显式锚点、代码行范围和图节点。含历史快照，跳过原始对话的出链。子目录索引由上级 README 直达，正文须能从本级 README 在同目录内找到。仅定义但未使用的引用不构成导航 |
| 规划层级 | 路线图、当前计划、能力地图互链，保留里程碑、六大能力与首程交接的关键锚点 |
| [架构图](../scripts/doc_map.py) | 图数据、状态、父级、依赖、跳转与证据链接。按 M1 合同检查默认单核心、交接、主线计时与扩建前后续档的依赖，退出评审不依赖旧预置线的启动顺序或选做回报 |
| [仓库入口](../scripts/check-repo.py) | 额外检查游戏、工具和旧客户端检查脚本中直接写出的 `docs/…md` 路径。内容断言和文件摘要另按工具合同核对 |

本地以 HEAD 与工作区比较。Git 仓库内的链接目标限于已跟踪文件、未被忽略的新文件及其上级目录。仅存在于本机缓存中的文件不能作引用依据。PR 按共同祖先比较，元数据义务从本仓引入这份标准时生效。检查器识别仓库常用的单行链接、引用定义、井号标题和显式 ID，跳过代码块与行内代码。外部网址、完整 Markdown 渲染、图的交互布局及业务语义仍需按风险人工复核。
