# 节点式生成工作流（Workflow Canvas）设计方案

> 本稿归档于 Phase 1 和 1.5 交付后（PR #452）。第 7 节的 Phase 2、3 是后续设想。
> 当前取消与重启行为见[工作流恢复说明](../../architecture/workflow-recovery.md)。

- **状态**：Phase 1 与 Phase 1.5 已完成（新增 `ImageProcessNode`、`ImageMuxNode`、批处理变量列表、`cosplaySynthesisAndProcess` 模板与 UI 细节优化；通过 `dart format` / `flutter analyze` / `flutter test -x screenshots` 及 390/834/1024/1440 浅深色、暂停审核态、图像处理与批处理面板截图复核）
- **分支**：`codex/workflow-canvas-design`（基于 `main@9752da9`）
- **交互原型**：[workflow-canvas-prototype.html](../prototypes/workflow-canvas-prototype.html)（单文件离线可运行，支持节点拖拽、连线、模板切换、流式提示词审核暂停、分支并行/失败重试、缓存复用、明暗/多主题色/减少视觉效果与响应式三档预览）
- **视觉依据**：本方案与原型严格依据仓库维护的 [design-tokens.md](../../architecture/design-tokens.md)、`lib/core/app_theme.dart`、`lib/core/constants.dart`、`lib/core/app_semantic_colors.dart`、`lib/core/design_tokens.dart` 与 `lib/widgets/glass/app_glass.dart` 重建；历史 Claude Design 原帧不可用，未宣称与其逐帧对照。

---

## 0 · 背景、定位与非目标

### 用户痛点
以典型的 **Cosplay 双图合成** 为例：用户需要准备「图 1 角色本体」「图 2 服装/场景参考」与「合成任务指令」，先切到「提示词助手」让 LLM 读图并生成详细提示词，再手动复制提示词切回「图像工作台」，勾选同样的图 1 + 图 2，分别提交给多个图像模型（如 Nano Banana 3 与 GPT Image 2.6），最后再去画廊对比结果。

这一链路存在四个核心摩擦：
1. **跨界面往返割裂**：画廊、提示词助手、图像工作台之间靠手工复制粘贴衔接，参数与参考图极易遗漏或错配。
2. **无法保存为可复用配方**：同一套 Cosplay 合成/精修/多模型对比流程，下次换角色或换服装又得重做一遍。
3. **缺少局部重跑与成本保护**：只想改模型 B 的分辨率或微调一句 LLM 提示词时，缺乏依赖图感知；容易重复调用昂贵的 LLM 或把已经付费成功的模型 A 也重跑一遍。
4. **缺少后续视频扩展骨架**：未来要把合成结果继续送入 Veo 3 / Wan 3.0 生成视频，现有表单式工作台难以直观表达「文 → 图 → 视频」的多阶段依赖。

### 产品定位
面向多供应商 API 与创作者的**高层语义节点工作流**——借鉴 ComfyUI 的节点连线与无限画布体验，但屏蔽底层张量、Latent、Sampler 等本地推理复杂度，原生复用 Joycai 已有的：
- **三层 LLM 路由与能力表**（`LLMDispatcher`、`ModelDescriptor`）
- **提示词助手代理能力**（`PromptOptimizerAgent`、`KnowledgeBaseService`、`view_image` / `submit_prompt`）
- **统一生成参数系统**（`generation_params` 注册表、`ImageOutputConfig`、`GenerationSchema`）
- **任务队列、检查点崩溃恢复与精准计费**（`TaskQueueService`、`ImageJob`、`video_job_origin`、`TokenUsage`）

### 非目标
- 不做本地 Stable Diffusion / ComfyUI 底层算子（KSampler、VAE、ControlNet 张量）。
- 不做任意图灵完备循环或脚本节点：**严格采用 DAG（有向无环图）**，从结构上杜绝失控循环烧费。
- Phase 1 不强制接入 MCP 自动触发与子图嵌套（留到 Phase 3）。

---

## 1 · 核心架构方案对比与推荐

### 决策 1 · 入口与导航
| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| **A1 · 独立顶级目的地（推荐）** | 新增 `AppDestination.workflow`（图标 `Icons.account_tree_outlined` / `account_tree`），位于「工作台」之后 | 满屏画布空间充足；不挤压已经饱和的 `WorkbenchGlassToolbar`；快捷键与焦点域与画廊完全解耦；左侧素材抽屉可直连 `GalleryState` 实现双向闭环 | 顶栏导航栏多一个目的地（桌面 `NavLensGroup` / 手机「更多」菜单） |
| A2 · 工作台模式第四项 | 在 `图像 / 抠图拆分 / 视频` 后加 `流程` | 不增加顶栏项 | 工具条窄宽下极易折叠溢出；画布与画廊共享 `WorkbenchLayout` 导致双层状态耦合、键位冲突风险高 |

**推荐：A1**。同时在 `AppDestination` 中将「流程」排在 `workbench` 之后，按 `Ctrl/⌘ + 1…N` 的既有约定统一由 `AppShortcuts` 派生提示。

### 决策 2 · 任务队列与执行模型
| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| **B1 · 单条 `TaskType.workflowRun` + 节点级检查点（推荐）** | 一次运行占任务队列 1 条记录，内部由 DAG 调度器维护每个节点的运行态、尝试号、输出路径、计费上下文与远端票据 | 延续 `imageDecomposition`（`docs/architecture/image-decomposition.md`）的检查点与崩溃恢复体系；任务列表干净不碎片化；节点失败、暂停审核、重启对账都天然内聚 | 需要设计一份版本化的 `workflow_run` 快照文档 |
| B2 · 每个节点拆成独立 `TaskItem` | 节点 A 结束后向队列插入节点 B/C | 复用单任务执行器改动小 | 任务列表瞬间被大量中间节点淹没；「暂停审核」和「多节点并行分支隔离」难以原子管理 |

**推荐：B1**。每条 `workflowRun` 内部复用现有的 `_executeImageProcessTask` / `PromptOptimizerAgent.runTurn` / 未来 `_executeVideoGenerateTask` 的核心服务调用，避免复制业务逻辑。

### 决策 3 · Flutter 画布实现方式
| 方案 | 做法 | 优点 | 缺点 |
|---|---|---|---|
| **C1 · 自研轻量原生画布（推荐）** | `InteractiveViewer` 或矩阵变换 + `CustomPainter` 画点阵网格与三次贝塞尔连线 + `ValueNotifier` 隔离高频拖拽/连线更新防全屏重建 + 节点本体复用 `widgets/ui` 控件 | 零重度第三方依赖；100% 遵循 `design-tokens.md` 与 `AppEffects` 减少视觉效果；可控无障碍与检查器替代连线 | 需要自行编写节点拖拽、端口吸附与自动布局（DAG 分层布局逻辑简单，约百余行） |
| C2 · 引入第三方 node-editor 包 | 使用 pub.dev 现有节点编辑器 | 起步快 | 样式难与暖石灰/配对主题色一致；常与 Impeller/Skia 渲染、Windows AXTree 无障碍及 `AppGlass` 冲突，维护风险高 |

**推荐：C1**。本项目已有 `drawing_canvas.dart`（用 `ValueNotifier` 隔离 120Hz 指针更新的先例）与 `layer_canvas_page.dart`，模式高度一致。

---

## 2 · 类型化端口与节点体系

### 2.1 端口类型契约
为避免仅靠颜色区分（无障碍要求），每种端口同时具备 **形状 + 图标 + 语义标识色 + 文字标签**。端口标识色属于独立「数据流语义调色板」，**不占用** `AppSemanticColors`（成功/警告/信息/错误）与 `colorScheme.primary`（选中/主操作）。

| 端口类型 | 形状 | 图标 | 用途 | 兼容规则 |
|---|---|---|---|---|
| `image` | 圆形 | `image` | 单张图片（带路径/尺寸/指纹） | 可连入 `image` 或 `imageList`（自动追加） |
| `imageList` | 圆角矩形（多入） | `collections` | 有序图片组，连入线显示 `[1]`、`[2]` 序号，可在检查器内拖拽排序 | 仅接收 `image` / `imageList`；支持多条连线扇入 |
| `text` | 菱形 | `notes` | 提示词/任务指令文本 | 一对多扇出，可连入多个模型的提示词端口 |
| `video`（Phase 2） | 胶囊 | `movie` | 视频文件（附 `VideoSourceProbe` 元数据） | 可连入 `video` 端口（编辑/延长/输出） |
| `audio`（Phase 2） | 三角/波形 | `graphic_eq` | 参考音频 | 仅连入支持参考音频的视频模型端口 |

> **自动防错**：拖线期间高亮所有兼容端口；若类型不匹配或将形成环路（Kahn 环检测），实时拒绝落点并用文字原因提示（例如「类型不匹配：文本不能连入图片输入」「禁止循环连线」）。

### 2.2 Phase 1 首发节点清单

| 节点类型 | 图标/分类 | 输入端口 | 输出端口 | 核心能力与复用来源 |
|---|---|---|---|---|
| `ImageInputNode` | 输入 | — | `image` | 支持从画廊/素材栏拖入或系统选图；可选「角色标签」（如角色本体/服装参考）；缩略图角标复用 `AppOverlay.imagePlate` 显示分辨率。 |
| `TextInputNode` | 输入 | — | `text` | 多行提示词/任务意图输入；支持从 `PromptRepository` 一键载入提示词库模板。 |
| `LlmPromptNode` | 提示词与 LLM | `imageList` (可选), `text` (任务指令) | `text` (生成后提示词) | 两种执行模式：<br>① **单次直出**（低耗时/低成本，适合轻量润色）；<br>② **助手代理模式**（复用 `PromptOptimizerAgent.runTurn`，支持 `view_image` 按需看图、`KnowledgeBaseService` 知识库检索、`submit_prompt` 交付干净提示词）。<br>内置 **「生成后暂停审核（Checkpoint Pause）」** 开关与 **「锁定人工覆写」**，防止 LLM 偏题时盲烧下游多模型生图费用。 |
| `ImageGenerateNode` | 图像生成 | `imageList` (可选参考图), `text` (提示词) | `image` | **100% 复用** `LLMDispatcher.generationSchemaFor` 与 `generation_params` 参数面板；支持模型、宽高比、分辨率、Batch 异步开关、独立别名。多个生图节点可并排接同一组上游实现多模型对比。 |
| `OutputPreviewNode` | 输出 | `imageList` (支持多路汇集) | — | 汇集一个或多个模型输出；卡片展示模型徽标、耗时、预估/实报费用；支持一键 **「并排对比」**（复用 `ComparatorView`）、打开 `MediaPreviewDialog`、导出到沙盒授权目录或回流画廊。 |
| `ImageMuxNode`（可选） | 工具 | `imageList` | `imageList` | 在复杂多图流程中显式整理参考图顺序与角色说明（简单 2 图 Cosplay 流程无需放置此节点，直接多线连入 `imageList` 即可）。 |
| `ImageProcessNode`（Phase 1.5） | 图像处理 | `image`, `text` (可选) | `image` | 复用 NB3 抠图/分割/拆层/放大能力（`image_decomposition`），串起「Cosplay 合图 → 4K 放大 / 透明抠图」。 |

### 2.3 Phase 2 视频扩展节点（架构预留）
- **`VideoGenerateNode`**：输入 `firstFrame (image)`、`lastFrame (image)`、`referenceImages (imageList)`、`sourceVideo (video)`、`referenceAudio (audio)`、`prompt (text)` → 输出 `video`。直接复用 `LLMDispatcher.canRunVideoJob` 与 `video_job_origin` 票据校验/恢复机制。
- **`VideoOutputNode`**：预览播放器（复用 `VideoPreviewHandler`）、时长/规格读数与导出。

---

## 3 · 典型用例拆解：Cosplay 双图合成与多模型对比

```text
[图 1 · 角色本体] ─────────┬──────────────────────────────┐
   (ImageInput)            │ [1]                          │ [1]
                           ▼                              ▼
[图 2 · 服装/场景] ────────┼─► [LLM 提示词生成] ────┬──► [图片生成 A · Nano Banana 3] ─┐
   (ImageInput)            │     (LlmPromptNode)    │       (ImageGenerate)           │ [1]
                           │     · 助手代理模式      │                                 ▼
[任务提示词 · 合成指令] ───┴─►   · 知识库: 已启用    │                          [结果输出 · 对比汇集]
   (TextInput)                   · ⏸ 生成后暂停审核  │                                 ▲
                                                    └──► [图片生成 B · GPT Image 2.6] ─┘ [2]
                                                            (ImageGenerate)
```

- **数据流清晰可见**：`图 1` 与 `图 2` 同时连入 `LLM 提示词生成`（供视觉模型理解人物特征与服装细节）和下游两个 `图片生成` 节点（保证参考图原像素直达生图模型，不经过文本二次转述失真）。
- **人工审核卡点**：`LLM 提示词生成` 完成后自动暂停（琥珀色 `待审核` 态），用户可在节点或右侧检查器微调提示词，点击「确认并继续下游」，才同时触发 A、B 两个生图模型并行出图。
- **局部重跑体验**：出图后若对模型 A 满意、只想把模型 B 从 `2:3` 改为 `3:4`，只需修改 B 的参数再点「运行流程」，画布会自动将上游 1/2/3/4 和分支 A 标记为绿色 **`已缓存复用 (0ms · ¥0)`**，仅重新请求模型 B。

---

## 4 · DAG 执行引擎、局部重跑与可靠性设计

### 4.1 预检与拓扑排序
点击「运行流程」后，提交任务队列前先执行同步/异步预检：
1. **结构校验**：Kahn 算法拓扑排序，确认无环、无悬空必填端口（如无提示词且无参考图的生图节点）。
2. **能力与路由校验**：调用 `LLMDispatcher.generationSchemaFor` 校验每个节点的模型是否存在、线路是否支持图像/参考图/异步 Batch。
3. **授权与沙盒快照**：调用 `ai_consent_service` 确认各接收方授权；复用 `TaskMediaSnapshot` 将所有外部输入图安全拷贝至应用私有任务目录，避免运行中源文件被移动或失权。
4. **费用与风险预估**：在工具条/运行面板展示节点预估成本（来自 `PricingGroup` / `TokenUsage` 规则），无可用模型时直接禁用运行并给出引导跳转。

### 4.2 确定性签名与缓存复用（Dirty Propagation）
每个节点运行前计算 `inputSignature = sha256(节点类型 + 版本 + 自身参数 + 上游各端口输出的 contentHash/artifactId + 模型/线路指纹)`：
- **缓存命中**：若上次运行该节点成功、输出文件存在且 `inputSignature` 未变 → 跳过请求，标记 `cached`。
- **脏传播**：任一节点参数或上游输出变化 → 仅将其自身及可达下游标为 `dirty`（界面显示「待更新」徽标）。
- **三种局部运行动作**：
  - `仅重跑此节点`（强制刷新当前节点，默认暂停或询问是否级联）
  - `从此节点向下运行`（上游全复用，仅执行本节点及其下游）
  - `强制全量重跑`（忽略缓存，适合测模型随机性）

### 4.3 并发、限流与故障隔离
- **同层有界并发**：按 DAG 波次调度，受 `TaskQueueService` 并发上限与每工作流独立限流门控制（默认 2–4）。
- **共享 429 冷却门**：沿用 `image-decomposition.md` 的共享冷却机制，某节点命中 429 或连接级未受理错误时，暂停派发同波次新请求，退避后再恢复。
- **分支故障隔离**：如 `图片生成 B` 失败，`图片生成 A` 的已付费产物仍完整落盘并直达 `结果输出`；UI 在 B 节点及检查器提供内联诊断与 **「重试此节点」**，重试时不重跑 A 或 LLM。

### 4.4 崩溃恢复与精准计费
- **检查点持久化**：节点进入 `sending` 前先行写入 SQLite 检查点（`nodeId`、`attempt`、`inputSignature`）；远端受理后立刻保存 `ImageJob` 或 `video_job_origin` 票据，重启后先对账本地文件与远端票据，**绝不重复付费提交**。
- **细粒度计费**：每次节点 LLM/图像/视频调用使用 `contextId = "workflow:<runId>:<nodeId>:<attempt>"` 写入 `TokenUsage`，支持在结果输出节点和运行历史中查看「单节点耗时/费用 + 整次运行合计」。

---

## 5 · 数据模型、持久化与分层架构合规

遵循 `AGENTS.md` 的分层铁律与自动化架构扫描测试：

| 层级 | 目录/文件（未来实现落点） | 职责与合规约束 |
|---|---|---|
| `models` (1) | `lib/models/workflow/workflow_graph.dart`<br>`workflow_node.dart`、`workflow_edge.dart`、`workflow_run.dart` | 纯 Dart 不可变数据结构（无 Flutter import，通过 `source_layout_test`）；包含 `toJson`/`fromJson` 与 `schemaVersion`。 |
| `services` (2) | `lib/services/workflow/workflow_validator.dart`<br>`workflow_signature.dart`、`workflow_scheduler.dart`<br>`workflow_templates.dart`、`workflow_codec.dart` | 环检测、端口兼容性校验、签名哈希、DAG 调度、内置模板与脱敏 JSON 导入/导出（**不含 API Key 与本机私密绝对路径**）。 |
| `services/db` (2) | `lib/services/db/repositories/workflow_repository.dart`<br>`database_migrations.dart`（Schema v58） | 新增 `workflows` 与 `workflow_runs` 表，`onCreate` 与 `onUpgrade` 同步维护；`updateWorkflow` 剥离独立写入的 `sort_order`（符合 `edit_keeps_unedited_columns_test`）。 |
| `services/tasks` (2) | `lib/services/tasks/workflow_tasks.dart`（`part of task_queue_service.dart`） | 在 `TaskType` 新增 `workflowRun`，执行器内部调用既有 LLM/助手/生图服务，禁止绕过 `LLMDispatcher` 或嗅探模型 ID。 |
| `state` (3) | `lib/state/workflow_state.dart` | 注入 `DatabaseService`（默认单例）；每次变更交付新不可变列表/图快照后再 `notifyListeners()`（保 `Selector` 精确刷新）；维护画布 Undo/Redo 栈。 |
| `screens` (5) | `lib/screens/workflow/workflow_screen.dart`<br>`canvas/`、`nodes/`、`inspector/`、`widgets/` | 所有单屏专属组件留在 `lib/screens/workflow/` 下；UI 层禁止直接实例化 `DatabaseService()` / `WorkflowRepository()`（符合 `ui_database_access_scan_test`）。 |
| `l10n` (0) | `lib/l10n/src/{en,zh,zh_Hant,ja}/workflow.arb` | 四语言同步更新后运行 `dart tool/merge_l10n.dart` → `flutter gen-l10n`。 |

---

## 6 · UI/UX 规范、状态矩阵与响应式设计

### 6.1 视觉系统与液态玻璃预算
- **暖石灰灰阶**：窗口底 `#EBEAE6 / #121210`（`surfaceContainer`，画布点阵底在此上绘制）；左右栏 `#F6F5F2 / #191917`（`surfaceContainerLow`）；节点卡与检查器面板 `#FCFBF9 / #1F1F1C`（`surface`）；卡内嵌输入/缩略图底 `#F0EFEB / #292926`（`surfaceContainerHigh`）；发丝线 `#D8D6D0 / #33322E`（`outlineVariant`）。
- **主色三形态**：运行按钮与选中角标用实底 `primary/onPrimary`；选中节点环、连线高亮、焦点环用纯色 `primary`；选中行与激活标签用 `accentTint` (12%) + `onAccentTint`。
- **玻璃预算（严格 ≤3 层）**：
  1. **G1 全宽**：顶栏窗口/导航条（1 层）
  2. **G2 浮动**：顶部居中画布工具条（流程名、撤销/重做、运行/继续/暂停、导出 JSON）
  3. **G2 浮动**：底部画布缩放与整理条（`-` / `%` / `+` / 适配 / 自动整理 / 小地图）
  - **节点卡、左右侧栏、输入框、输出预览全部不透明**；开启「减少视觉效果」（`AppEffects.reduced`）时所有玻璃层退化为不透明面板 + 1px 发丝线，尺寸位置零跳动。

### 6.2 完整状态矩阵
| 状态 | 表现 | 用户操作 |
|---|---|---|
| 空画布 | 居中空状态卡提供「Cosplay 双图合成」「单图精修放大」「空白开始」快捷入口 | 一键载入模板或从左侧添加节点 |
| 未保存草稿 | 顶栏流程名旁显示中性 `未保存` 徽标 | `Ctrl/⌘+S` 保存；切换流程时提示确认 |
| 校验错误 | 工具条红色计数胶囊 + 问题节点红框 + 右侧错误清单 | 点击错误条目平滑定位画布至该节点 |
| LLM 流式/待审核 | 流式时虚线动态连线 + 呼吸状态点 + 实时文本；暂停时琥珀色 `待审核` 横幅 | 可在节点内或检查器改写提示词，点击「确认并继续下游」 |
| 缓存复用 | 节点角标绿色 `已缓存 · 0ms`，边框保持平静 | 可点击「仅重跑此节点」强制刷新 |
| 单分支失败 | 失败节点显示 `errorContainer` 原因摘要，其他成功分支照常汇入输出 | 一键「重试此节点」或切换备用模型再跑 |
| 无可用模型 | 模型下拉显示禁用态提示并附跳转「模型」页面按钮 | 跳转配置渠道或模型 |

### 6.3 响应式三档
- **Desktop（≥1000px）**：左侧可折叠栏（节点/素材/模板，248px）+ 无限画布 + 右侧检查器（316px）。
- **Tablet（600–999px）**：满屏画布，左右面板改为浮层抽屉（`AppMotion.sceneOf` 动画），顶栏自动紧凑。
- **Mobile（<600px）**：默认切换为 **「步骤流水线视图（Pipeline Card View）」**——将 DAG 按拓扑波次展开为纵向卡片流（输入组 → LLM 生成/审核 → 并行出图 → 对比输出），保证 ≥44px 触控命中区、底部主运行按钮避让 `AppDock` 净空，并保留「画布预览」切换入口。

### 6.4 键盘快捷键与无障碍
- 接入 `AppShortcuts` 三层模型，新增 `ShortcutPane.canvas`：
  - `Space + 拖拽`：临时抓手平移；`Delete / Backspace`：删除选中节点或连线（**严格受 `isTextEditingFocused()` 守卫**）；
  - `Ctrl/⌘ + Z / Shift+Z`：撤销/重做；`Ctrl/⌘ + Enter`：运行流程；`Shift + 1`：适配画布；`Ctrl/⌘ + S`：保存。
- **键盘/无障碍连线替代**：右侧检查器提供「上游输入绑定」下拉选择器与顺序调整按钮（↑/↓/断开），无需鼠标拖拽即可完成全部编排。

---

## 7 · 分期路线图

| 阶段 | 范围 | 交付与验收重点 |
|---|---|---|
| **Phase 1（MVP）** | `WorkflowScreen` 顶级入口、类型化端口与自研轻量画布、`ImageInput` / `TextInput` / `LlmPrompt`（直出+助手代理+暂停审核）/ `ImageGenerate`（复用参数面板）/ `OutputPreview`、单条 `TaskType.workflowRun` 检查点与缓存局部重跑、3 个内置模板、JSON 脱敏导入导出、手机流水线视图、四语文案 | 跑通 Cosplay 双图合成与多模型对比全链路；通过 format / analyze / `flutter test -x screenshots` 与 390/834/1024/1440 浅深渲染核查 |
| **Phase 1.5** | `ImageProcessNode`（复用 NB3 抠图/分割/拆层/放大）、`ImageMuxNode`、批处理变量列表（一次跑多套服装/多角色） | 与现有 `ImageProcessingState` / `LayerCanvasPage` 衔接 |
| **Phase 2** | `VideoGenerateNode` / `VideoOutputNode`（`video`、`audio` 端口，复用 `canRunVideoJob` 与 `video_job_origin` 恢复） | 支持「Cosplay 合图 → Veo 3 / Wan 3.0 首帧视频」端到端闭环 |
| **Phase 3** | 子图封装（节点组复用）、MCP 工具触发已保存工作流运行、运行历史对比 | 开放自动化与高级创作者工作流分享 |

---

## 8 · 已确认的关键决策

以下 5 项已于 2026-12-31 确认并作为 Phase 1 实现基线：

1. **导航入口**：独立顶级导航 `AppDestination.workflow`（图标 `Icons.account_tree_outlined` / `account_tree`，位于「工作台」之后）。
2. **任务队列形态**：单次运行占 1 条 `TaskType.workflowRun` 队列记录 + 节点级检查点（`workflow_runs` 表）。
3. **LLM 提示词节点默认行为**：新建节点及内置 Cosplay 模板默认开启「生成后暂停审核」（`pauseForReview: true`）。
4. **Phase 1 节点范围**：不包含 `ImageProcessNode`（NB3 放大/抠图，留待 Phase 1.5），不包含 `VideoGenerateNode` / `VideoOutputNode`（留待 Phase 2，仅预留 `video` / `audio` 端口类型）。
5. **移动端体验**：`<600px` 默认竖向步骤流水线视图（Pipeline Card View），支持一键切换画布预览，保持 ≥44px 触控命中区并避让 `AppDock` 净空。
