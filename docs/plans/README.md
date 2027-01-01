# 方案与审计台账

按轮次查阅下方的实施与验证记录。已完成的计划将结论写入台账，确需保留的设计和验收依据放入 `archive/`。
历史条目记录当时的实现状态，当前行为以[架构说明](../README.md#architecture-notes)为准。

## 仍有待办的计划

| 计划 | 实现进度与待办 |
|---|---|
| [桌面平台体验](2026-11-desktop-standards.md) | DESK-01～03 仍需原生验收，DESK-04～06 待实施。见[自绘控件审计](../custom-controls-accessibility-audit.md)、[Windows 无障碍](../windows-accessibility-validation.md)、[画廊](../gallery-keyboard-validation.md)和[浏览器](../browser-keyboard-validation.md)键盘验证。 |
| [Microsoft Store 发布准备](2026-11-windows-store.md) | WIN-01～06 的真实发布身份、安装包验收和上架材料仍需核实。见[验收记录](../testing/README.md)。 |
| [Wan 3.0 视频](2026-11-wan3-video-audit.md) | 已支持音视频参考与临时上传。仍需完善 file/link 输入，实测 WAN-09 首帧固定比例及真实区域账号上传、生成。 |
| [Gemini Interactions](2026-12-gemini-interactions.md) | P0–P2 已合并，AI Studio、Vertex 和服务端会话仍有[待实测项](../api/gemini-interactions.md#8-still-unverified-no-live-key)。 |
| [Nano Banana 3 操作设计](2026-12-nb3-operations-ui.md) | 放大、抠图、分割与图层拆分已实现。放大实测、蒙版来源和 SVG 设计仍需跟进。 |

## 已归档的设计与验收记录

- [工作流画布设计与原型](archive/2026-12-workflow-canvas-design.md)保留 Phase 1 和 1.5 的交付依据。Phase 2、3 仅为规划，当前行为见[工作流恢复](../architecture/workflow-recovery.md)。
- [API、模型配置与任务调度验收](archive/2026-12-api-task-hardening.md)记录已完成的检查。
- [提示词助手超时取证](2026-08-assistant-timeout.md)由[上下文管理说明](../architecture/assistant-context.md)和代码注释直接引用，保留原路径。

## 第六轮重构 · 工作流调度与图库菜单

- **PR 1** 每次执行工作流时独立管理串行检查点和波次调度，分开处理节点准备与执行。[5 项并发测试](../../test/services/workflow/workflow_dag_executor_test.dart)覆盖 429 共享冷却、检查点写入失败时阻止后续付费调用、暂停审核时等待已启动节点完成，以及冷却中取消时保存成功和失败两种情况。
- **PR 2** 图库右键菜单按操作分组。[4 项菜单测试](../../test/screens/workbench/image_card_context_menu_test.dart)覆盖单选、多选、临时工作区移除和视频操作。使用固定路径的隔离截图夹具，在 390、834、1024、1440 像素宽度下分别渲染浅色和深色菜单，重构前后 8 对 PNG 逐字节一致。
- 沿用第五轮修正后的估算口径，超过 150 行的方法从 92 个降至 90 个，超过 300 行的方法从 2 个降至 0 个。[架构检查](../../test/architecture/architecture_metrics_test.dart)同步收紧这两项上限。

## 第五轮重构 · 视频探测、工作流与界面回归

- **PR 1** 参考视频按路径去重，最多并发读取两个文件。删除后重新选择同一路径时，旧结果无法覆盖新结果。预览与提交共用 100 MiB 上限，提交时仍复验实际文件。常见 MP4/MOV 只读取顶层头部、`ftyp` 和 `moov`，特殊布局回退到有大小限制的整文件读取。
  在 macOS 上用 Dart AOT 探测含 96 MiB 合成 `mdat` 的样本，`moov` 位于首部、尾部各测 5 次。两种布局的耗时中位数均从约 62 ms 降到 0.42 ms，进程峰值 RSS 的中位数从约 301 MiB 降到 12 MiB。测试未清系统缓存，未测真机播放。
- **PR 2** 四种工作流模板共享模型选择和节点构造，144 组输入排除随机 ID 与时间后序列化结果一致。校验按拓扑、输入和模型绑定分开，保持诊断顺序。图片拆分每次运行独立维护并发、冷却和检查点，重试测试核对已保存图层与计费标识。
- **PR 3** 拆出图片处理配置与布局、工作流移动检查面板、渠道配置区块和模型上下文字段。回归测试覆盖跨宽度草稿、弹窗互斥与重新打开。补齐工作流和渠道编辑器的截图场景，前后 155 张 PNG 逐像素一致。
- **PR 4** 恢复四项控件 Golden，连同三项玻璃组件共七项。保留 Linux 控件基准，macOS 使用独立控件基准，容差仍为 1.5%。复核步骤见 [TESTING.md](../../TESTING.md)。
- [架构检查](../../test/architecture/architecture_metrics_test.dart)将达到 800、1000、1200、1500 行的手写文件数量上限收紧至 21、6、1、0。含 `part` 的最大库实测 2301 行，上限 2400 行。循环依赖仍为零。
- [方法长度估算](../../tool/architecture_metrics.dart)修复了记录类型返回值、参数间空行和内部局部函数导致的漏计。局部函数仍计入外层函数的长度，不独立计数。本轮另用 Dart 语法树核对长方法清单。下表以第四轮合并提交 `c3646d5` 为基线。

| 统计口径 | 超过 150 行（基线 → 本轮） | 超过 300 行（基线 → 本轮） |
|---|---:|---:|
| 原估算 | 90 → 83 | 3 → 0 |
| 修正后 | 99 → 92 | 5 → 2 |

按原口径，达到 800 行的文件仍有 21 个，超过 150 行的方法仍有 83 个，未达原定 20 个、80 个的目标。新检查按修正后的 92 个、2 个设上限。两处超过 300 行的实现分别是 [工作流执行](../../lib/services/workflow/execution/workflow_dag_executor.dart)的 `WorkflowDagExecutor.execute`（321 行）和[图片卡片菜单](../../lib/screens/workbench/widgets/gallery/image_card_context_menu.dart)的 `showImageCardContextMenu`（302 行），后续随相关功能变更复核。

## 第四轮重构 · 服务边界、编辑器与回归检查

- **PR 1** 将 OpenAI Chat 流事件解析、工具片段组装和结束校验移入 `OpenAIChatAssembler`。工作流图片处理拆出并发执行和结果映射，保留取消、计费及输出顺序。画布按钮和滚轮各用一组互逆缩放步长，横向滚动不再改变缩放比例。
- **PR 2** 将工作流画布的命中测试与节点交互分开，按职责拆分流水线视图和工作台配置面板。MCP 设置分为服务状态、连接凭据和目录编辑组件，父组件仍持有未应用草稿。
- **PR 3** 将助手消息与输入组件、视频配置组件逐步移出共享的 `part` 库。模型编辑器复用预览和保存的草稿构造逻辑，令牌预算、推理档位与传输选项各自独立。
- **PR 4** 恢复三项玻璃组件 Golden 检查，四项文字和图标差异超出原有 1.5% 容差的控件截图暂缓，复核方法见 [TESTING.md](../../TESTING.md)。[模型编辑器截图](../../test/screenshots/app_screens_model_editor_test.dart)按渠道和模型 ID 打开编辑器，避免在手机上误点底部导航后保存错误页面。
- [架构检查](../../test/architecture/architecture_metrics_test.dart)限制手写文件中达到 800、1000、1200、1500 行的数量分别不超过 23、8、1、0。含 `part` 的单库最多 2500 行。按格式估算，超过 150、300 行的方法分别最多 90、3 个。保留现有分层和零循环依赖检查。

## 第三轮重构 · PR 3 · 协议工具与文件名校验

- OpenAI Responses 将请求构造、流事件组装和会话处理分开。`protocol.dart` 保留接口并重新导出图片、视频、传输及响应工具，既有协议仍可从原入口引用。
- [Anthropic 历史测试](../../test/services/llm/anthropic_history_test.dart)直接检查并行工具结果、作者文本、签名与模型作用域，以及服务端工具回放时对原始历史的保护。
- AI 重命名与文件夹操作共用 `WindowsNameRules` 的设备名和非法字符定义。文件夹先清理尾随点和空格，AI 文件名提案遇到这些后缀仍直接拒绝。

## 第三轮重构 · PR 2 · 图片处理状态和工作区组件

- 图片处理草稿与工作区数据加载移入 `state/image_processing/`。`ImageProcessingState` 继续对外发布状态变更。
- 文件浏览器将文件网格与列表、文件夹导航条、移动平台受限提示拆为页面专用组件。屏幕保留焦点节点、快捷键处理和滚动控制器。选区变化仍由单个文件项订阅，[重建范围测试](../../test/screenshots/rebuild_scope_test.dart)先确认文件区已挂载，再检查选取文件时整个文件区不会重建。
- 工作台的尺寸选择器将尺寸与价格反馈、推荐尺寸表拆为独立组件。图库工具栏的操作由 `gallery/gallery_toolbar_actions.dart` 管理。

## 第三轮重构 · PR 1 · 任务执行与模型请求

- 任务队列保留并发调度、任务分发和终态保存。普通任务通过 `TaskAttempt` 获取当前执行的取消探针，通过 `TaskExecutionContext` 获取共享服务。图片批处理和图片拆分各有独立执行器。
- 模型请求的预检、重试等待、流式收集和视频操作移入 `services/llm/execution/`。协议选择仍由 `LLMDispatcher` 负责。流式接口已向调用方交付内容后，同一段请求不能重发。
- 回归测试覆盖任务开始时的检查点写入失败、等待重试时取消请求和交付部分文本后的流中断。见 [任务检查点](../../test/services/tasks/round3_queue_checkpoint_test.dart) 和 [请求重试](../../test/services/llm/round3_request_retry_test.dart)。

## 2026-12-31 · 第二轮重构 · 重启恢复与服务边界

- [工作流恢复](../architecture/workflow-recovery.md)按执行代次写取消标记。重启时待执行工作流默认等待任务卡确认，有未完成取消的工作流不得自动调度或审批。批量取消汇总失败项。
- 数据库仓储通过 `RepositoryContext` 访问底层能力，`DatabaseConnection` 管理连接。配置异常与解析器分离，认证不再通过异常类型反向依赖配置解析。架构测试禁止新增 import/export 循环。
- [提示词助手](../architecture/assistant-context.md)拆出消息来源、上下文处理及会话操作，缩小主循环共享的私有状态范围。
- [LLM 分发器](../architecture/llm-three-layer.md#分发器与执行辅助模块)统一决定路由，同步和流式请求共用聊天与图片协议选择。超时、协议实例、请求检查、推理档位、票据、图片分块和模型目录合并移入 `services/llm/dispatch/`。

## 2026-12-31 · 工作流检查点与模块边界

- `TaskRepository.saveTask` 在同一事务保存任务和工作流运行记录。启动时检查两份状态，旧版本遗留的已取消运行不会因队列仍为等待状态而重发。编辑器保留取消勾选的批处理值，新任务只保存有效变量。故障注入见 `test/services/tasks/workflow_tasks_test.dart`。
- `services/workflow/execution/` 分管节点、单图、批次调度与不可变状态转换，队列适配器负责落库和发布事件。模型查找、处理参数和连线输入由共享规则解析。工作流编辑、提交、审核草稿各自维护状态。
- 角色拆分限制在提交前检查，助手知识蒸馏使用显式消息来源。工具响应回放保留供应商上下文。工作台标签 ID 在 `core/workbench_tab.dart` 统一维护，媒体预览由 `widgets/media/` 共享。
- 同意服务通过应用入口注入持久化存储，未配置时拒绝发送。数据库门面保留事务边界，备份格式、导出、恢复、目录与模型映射分放在 `services/db/backup/`。
- 以 `59ae597` 为起点，`dart run tool/architecture_metrics.dart` 统计的 import/export 循环依赖从 7 组降到 1 组，最大组从 65 个文件降到 13 个。剩余数据库与模型路由之间的依赖待后续消解。统计排除生成的本地化文件，`part` 计入库体量。方法长度按格式化后的声明和缩进估算，文件及方法长度只提示复审。依赖边界由 `test/architecture/architecture_metrics_test.dart` 检查。

## 2026-12-13 · API、模型配置与任务调度整治（已验收）

同一任务的重试、恢复和删除等待旧执行完成保存。视频轮询与远端取消先校验提交来源，
认证下载沿用终态轮询的配置。无法验证来源的旧票据保留，停止自动恢复，显式重试可能重新计费。
路由判断与模型能力注册已归并，历史配置仅按兼容方向升级。
在 200 个模型、40 个计价组的测试库中，单次配置解析从 8 次查询返回 246 行降至 5 次返回 8 行。

格式与静态分析通过，非截图测试 4155 项通过、8 项跳过。真实供应商线上行为未验证。
见[验收清单](archive/2026-12-api-task-hardening.md)、[三层架构](../architecture/llm-three-layer.md)
和[媒体计费](../architecture/media-accounting.md)。

## 2026-12-13 · 提示词助手 Responses 出图

官方 OpenAI Responses 支持的主模型可在现有助手聊天中调用内置 `image_generation`。
纯图片回复可随会话恢复，图片文件随会话删除。协议细节与适用范围见
[Responses](../api/responses.md#assistant-image-generation)。真实 OpenAI 出图未实测。

## 2026-12-13 · OpenAI Responses 服务端会话

模型编辑卡片按线路选择，默认关闭。启用后校验来源和本地历史，再用
`previous_response_id` 发送增量。明确失效时完整重试一次，重试沿用开启状态。
兼容服务明确拒绝存储或续接时提示用户关闭开关。
见 [LLM 三层架构](../architecture/llm-three-layer.md)。
真实 OpenAI 与兼容中转的线上冒烟仍待验证。

`docs/plans/` 放的是**一次性的施工说明书**：某轮改动开工前写的高层设计与分期计划。
落地之后真正的记录在代码、测试和提交信息里，正文留着只会随重构烂掉——2026-09-12
清理时，八份已执行完毕的方案与三份已过期的审计报告一并删除，`plans/README.md`
（动效台账）是同一套做法。

需要回看时从 git 里取，全部在 `f709059`（清理前的 main）上是齐的：

```bash
git show f709059:docs/plans/                                  # 九份方案
git show f709059:docs/plans/2026-09-llm-endpoint-audit.md
git show f709059:docs/reports/code-review-report-20260613.md  # 三份审计
git show f709059:docs/reports/api-standards-audit.md
git show f709059:docs/reviews/2026-08-ai-capability-review.md
git show 59e392c:docs/plans/2026-09-large-file-split.md          # 大文件拆分（八片，每片的做法与发现）
```

留在这份文件里的，是**不随代码走的那部分**：哪一轮做了什么、结论现在住在哪、
以及还欠什么。

## 2026-12-12 · NB3 抠图、分割、拆图层接入任务队列

- 三种处理模式共用任务队列，每一步保存独立检查点。工作台和任务列表能恢复同一任务，迟到结果不会覆盖已采用版本。持久化、恢复和文件保留规则见[任务架构](../architecture/image-decomposition.md)。
- 分支复审覆盖了数据库写入失败、历史记录损坏、缺失图层重新关联和关闭审核后重启。
  最终格式与静态分析通过，全量测试 4063 项通过、8 项跳过，控件 golden 按要求临时停用。
  阶段验收和本机 golden 基线对比留在[已归档的执行清单](https://github.com/Joycai/Joycai-Image-Ai-Toolkits/blob/bb58c66ea271242d0f8170cf91fad4cf898e7ca6/docs/plans/2026-12-nb3-processing-queue.md)。

## 2026-12-11 · Vertex AI 服务账号 JSON 认证

- Google Cloud（Vertex）渠道的 API Key 位置可导入服务账号 JSON，压缩成单行存入原有 `apiKey` 列，无迁移。
  请求前由 `GoogleServiceAccountAuth` 换取 `ya29.*` token（内存缓存、到期前 5 分钟刷新，不落盘），
  接在 `LLMService._resolveConfig`、`LLMDispatcher.discoverModels` 与 `ChannelProbeService.probe`。
  协议细节见 [Vertex API](../api/google-cloud-vertex.md)。
- **仍欠**：用真实服务账号做线上冒烟；首次运行向导（`setup_wizard.dart`）暂不提供导入按钮。

## 2026-12-10 · Nano Banana 3 抠图 / 拆分

- 工作台新增独立模式（图像 → 抠图 / 拆分 → 视频）；保留原有工具的索引与快捷键。
- 真实请求走已配置的原生 Gemini 图像路线。抠图、分割、拆图层使用提示词逐项编辑，
  局部重跑只生成该项候选，显式采用才替换。协议和限制见 [NB3 API](../api/nano-banana-3.md#cutout-segmentation-and-layer-workspace)。
- **离线验收**：请求与候选状态测试、真实 Flutter 的四宽浅深渲染（`build/ui-screenshots/nb3_processing_*`）、
  完整工作台入口渲染（`workbench_*_imageProcessing.png`）。四张控件 golden 的本机像素差在未修改的 `main` 上逐张复现。
- **线上验收**：Vertex global `generateContent` 的合成图抠图、分割、拆层与单层候选采用通过。`429` 在测试中退避重试后恢复，应用未新增自动重试。
- **仍欠**：AI Studio / Interactions 线上验证及真实素材对齐评估；蒙版、SVG 不在本轮。

## 2026-12-10 · Nano Banana 3 放大

- 分支 `codex/nb3-upscale`（基于 `main@0d68095`，PR #437 合并后）。
- **P3 放大首片**：NB3 `imageTask` 下拉（generate/upscale，全行）；schema 收敛
  （宽高比/思考/组数隐藏，`imageSize` offer 2K/4K/8K 且停放值纠正）；≥1 源、prompt
  不要求不发送；CTA 与 prompt 卡状态；native/兼容/Interactions 三线 task 拼写；
  快照白名单补 `imageTask`；MCP 广告 upscale 约束。长期规则见
  [生成参数](../architecture/generation-parameters.md) §NB3 upscale 与
  [NB3 api](../api/nano-banana-3.md)。
- 原型截图由工作台和参数 harness 生成（`workbench_*_nb3Upscale*` 浅/深/手机、
  `generation_*` NB3 参数）。
- 本地 controls golden 超差 1.89% 为**存量环境差异**（干净 main worktree 复现同一像素差；
  CI Ubuntu 基线 P1 已通过），与本轮无关。
- **仍欠**：真实 Google 端点的 UPSCALE 冒烟；蒙版与 SVG 仍仅设计；掩膜来源决策待用户。放大任务主控件已按
  推荐下拉实现，待原型评审确认。台账与设计稿状态见
  [Gemini Interactions](2026-12-gemini-interactions.md)、[NB3 设计记录](2026-12-nb3-operations-ui.md)。

## 2026-11-19 · Token Plan 独立素材上传配置

- 已落实用户提出的去重：上传前分页查询，按大小与内容 MD5（十六进制/Base64）匹配，
  查询元数据刷新 URL；跳过已删除/变更的文件，同端点和凭据作用域在进程内串行，
  不保留 URL 缓存。文件保留在百炼账号供复用，后续独立文件管理/删除 UI 不在本次范围。

- 阿里渠道编辑器新增 Token Plan 开关、素材上传 HTTPS 地址与独立 API Key；
  现有 Token Plan 域名自动识别，四语表单沿用既有控件，无新玻璃层或数据库迁移。
- 配置存于 routes JSON `mediaUpload`，路由编辑、仓库规范化和配置副本保留它；
  套餐渠道改用普通 Key 操作 files，生成/轮询继续使用套餐 Key；普通渠道保留签名 OSS 临时上传。
  缺少独立配置时在发送素材前拒绝。
- 上传 Key 复用凭据保护、启动校验、备份脱敏、同机恢复与显式重录清理。
- 本地验证：四语合并/生成、格式与静态分析；配置回读、鉴权隔离、表单开关、
  加密与备份恢复回归。全量 3640 passed / 11 skipped，analyze 为 No issues found!。
  32 张四语 × 390/834/1024/1440 × 浅深色截图已逐图检查。
- 后续用户授权真实复现：普通 API 获取 policy/上传均 200，Token Plan 编辑提交返回
  400 `BadRequest.ResourceNotExist`（素材 404），未返回任务 ID；套餐上传接口 404、
  套餐 Key 调普通上传接口 401、素材直接 HTTPS 403。详见 API 文档 §6 实测记录。
  **该临时 OSS 路径失败**：需改用可读取的素材 URL；
  两 Key 的主账号归属尚未核实，不外推所有账号组合。独立配置 UI 的本地测试通过不代表套餐可读素材。
- 同日后续实测已跑通替代路径：普通 Key `POST /api/v1/files` 上传 → 普通 Key 查询文件
  元数据取签名下载 URL → 套餐 Key 提交/轮询 Wan 3.0 编辑 → SUCCEEDED → 下载并完整解码。
  唯一成功接单任务 `994c3e28-9066-4c64-a7cb-7acbfc989715`，约 182 秒；输出 H.264
  1280×720/30 fps、AAC 双声道、约 5.038 秒。上游输入/输出各 5 秒，未核对实扣。
  `build/wan-live-validation/edited.mp4` 为本地产物（不入 Git）；签名 URL、Key 不入文档。
  应用现已接入 files 路径和查询复用；普通上传凭据仍独立保护，未新增 DB 迁移。
  App 新代码只读真实验证连续两次复用该视频成功，POST 被硬性禁止，含一次 429 后恢复；
  真实生成沿用此前唯一成功样本，本轮未新增付费生成。
- files 接入后验收：四语源键去重/一致性检查、merge/gen-l10n、格式通过，analyze 为
  No issues found!，全量 3650 passed / 11 skipped。32 张四语 × 四宽度 × 浅深色
  截图逐图检查无溢出，繁体夹具已改用 scriptCode Hant，确认真实繁体渲染。
  测试覆盖上传/复用/分页/删除与内容变化/签名 URL 刷新/并发隔离/取消/429/凭据脱敏，
  新增与既有上传针对性测试共 20 项。

## 2026-11-19 · 跨模型视频编辑与延长（Wan 3.0 首发）

- 基于 PR #420 合并后的 `main` @ `7df1834`，分支 `codex/video-edit-extend-impl`。
- Phase 1（`399a05f`）：操作/源视频契约、操作级默认值、偏好隔离、历史 v1 快照兼容、
  源视频首位与临时上传、幂等意图前缀，以及输出/输入时长分桶结算修复。
- Phase 2（`6df7190`）：代数防竞态探测、源视频卡/预算、顶层模式和延长方向、
  停放首尾帧、可折叠参考素材、编号与透明前缀、播放器/画廊/拖拽闭环、四语文案。
- Phase 3：预览顶栏、已完成任务再编辑/延长、任务详情、独立计费与交互回归，
  API 和 [参数架构](../architecture/generation-parameters.md) 已记录长期约定。
  全部沿用 videoGenerate 与 v1 快照，无 DB 迁移；不静默切换模型、不污染用户原提示词。
  点击回归发现并修复手机配置 FAB 遮挡播放器菜单，播放器/画廊留白同步避让。
- 各阶段提交前均运行 format / analyze / 非截图全量测试。Phase 1 为 3623 passed、
  Phase 2 为 3627 passed、Phase 3 为 3633 passed（均 11 skipped）。
  本地化合并与生成通过；三个阶段的 flutter analyze 均为 No issues found!。
- 可视化矩阵：Wan 工作台 192 张新增编辑空态/正常/超限及延长三方向；播放器/全屏预览
  64 张；原生成/参考 16 张；参数面板 48 张。覆盖 390/834/1024/1440、浅深色、
  en/zh/zh_Hant/ja；两份 harness 最终 320 passed，无溢出日志。
  截图保存在 `build/ui-screenshots/`，逐图核对新增控件及操作文案，无新增截断。
  缩略图使用本地测试提取器，播放器在无原生插件的 harness 中显示降级态；
  本轮不代表原生手机或 Windows AXTree/视频解码实机验收。
- 未发起真实付费请求。仍欠独立授权实测：延长输出是否拼接原片、固定时长不大于
  源片的边界、英文方向路由、智能时长 usage 字段、非 adaptive 比例（WAN-09）、
  MOV PCM/ALAC 音轨。后续可优化随机读取 MP4 元数据；file/link 保留独立迭代。
- 临时设计计划已执行并删除；历史从 `5e74481:docs/plans/2026-11-video-edit-extend-design.md`
  取回。未改变 build_script/macOS 公证相关工作。

## 2026-11-19 · Wan 3.0 video Phase 3（WAN-10 音视频阶段）

- 基于 PR #418 合并后的 `main` @ `3d51240`，分支 `codex/wan3-video-phase3`。
- 接入视频/音频参考与百炼临时上传；官方规范要求音视频使用 URL，因此本轮
  不尝试 Base64 请求体探针。北京/新加坡使用同区域上传入口，其他官方区域本地拒绝，
  自定义网关沿用自己的原生 base。长期约束见[百炼 API §6](../api/qianwen-bailian.md#6-v1--视频异步任务仅异步)。
- 共享契约参数化素材限额：Wan 10 图/5 视频/5 音频/总计 20，MiniMax 仍为 9/3/3/12。
  全部素材先完成本地格式、大小、尺寸、帧率、时长校验，再上传私有副本；
  每类音视频总时长 ≤15 秒，输入视频+固定输出 ≤30 秒。空提示词音视频任务正常入队。
- 上传遵循既有 consent/proxy/abort；API key 不进入签名存储请求，policy/上传不触发
  付费提交标记，临时 URL 不持久化。重试重新上传，已接单恢复只轮询，清理失败不丢票据。
  v1 快照复用既有素材角色，无 DB 迁移；输入图数与视频秒数分别计入 ticket。
- 四语素材说明复用现有文件卡，四宽度浅深色新增音视频实图已逐图查看；
  手机补拍定位到提示区，数量、规格、按钮和两条素材均可见。依据维护中的设计规范
  与实际渲染，未比对原始设计稿。截图证据：
  `build/ui-screenshots/workbench_{mobile,tablet,ipad,desktop}_{light,dark}_wan3_references.png`。
- macOS / Flutter 3.47.9 / Dart 3.13.7 验证：`dart format lib test tool`
  **978 文件、0 变更**；`flutter analyze` **No issues found!**；
  `flutter test -x screenshots` **3617 通过、11 skip**。
  新增上传/工作台定向测试 10 项通过；参数表与 Wan 工作台截图 **64 项通过**，
  日志无打印异常或溢出。
- **仍欠**：file/link 独立输入设计、二选一约束及 prompt_extend 依赖；WAN-09 固定首帧比例
  实测；真实区域账号上传/生成联调。本轮仅本地模拟测试与截图，未调用付费上游，
  未验证原生手机设备。保留[施工计划](2026-11-wan3-video-audit.md)。

## 2026-11-19 · Wan 3.0 video Phase 2（WAN-08）

- 基于 PR #417 合并后的 `main` @ `df646dd`，分支 `codex/wan3-video-phase2`。
- 原生 Wan 视频将 prompt 必填与长度分开：最多 20,000 Unicode 码点，有合法
  首帧/参考图可空提示词。MiniMax 原有必填和 7,000 字符上限保留；不覆盖中转协议。
- 时长支持智能 -1 与 2–30 秒，默认仍为 5 秒；新增 seed 数字输入，留空随机，
  支持 -1/0–2147483647。复用共享 App 控件与四语文案映射，无 DB 迁移。
- 新值往返于参数、JSON 快照和 payload；旧 v1 快照仅可省略默认 seed/watermark，
  显式篡改仍拒绝。计费既有逻辑将 -1 归为未知，报告时长正常结算。
- 截图发现窄桌面英文智能时长被省略，已将该控件设为整行并复拍；手机滚动可同时
  查看智能时长与 seed。四宽度浅深色工作台以及日文参数表已逐图查看，无新增溢出。
- 验证：`dart format lib test tool` **975 文件、0 变更**；`flutter analyze`
  **No issues found!**；`flutter test -x screenshots` **3608 通过、11 skip**。
  参数表（四语、四宽度浅深色、八主题）及 Wan 工作台截图 **56 项通过**，日志无异常/溢出。
  截图证据：`build/ui-screenshots/workbench_{mobile,tablet,ipad,desktop}_{light,dark}_wan3_video.png`
  与 `generation_*.png`。验证环境：macOS / Flutter 3.47.9 / Dart 3.13.7。
- **仍欠**：WAN-09 首帧+固定比例真实上游实测，继续默认 adaptive 且允许编辑；
  WAN-10 多模态上传/约束与 file/link 仍属 Phase 3。本轮未发起付费请求，
  未验证原生手机设备。保留[施工计划](2026-11-wan3-video-audit.md)。

## 2026-11-19 · Wan 3.0 video Phase 1

- 基于已核对的本地/远端 `main` @ `1e102d8`，在
  `codex/fix-wan3-video-support` 完成 WAN-01～WAN-07。
- 原生视频声明首尾帧与参考图互斥，尾帧依赖首帧；所有图片执行 Wan
  20 MB、格式、尺寸、比例及 PNG alpha 硬校验，参考图上限提高为 10。
- 参数表补齐 21:9 与共用 watermark；纯函数 payload builder 保留直接调用防御，
  水印默认省略。历史 v1 快照可缺默认 watermark，显式篡改仍拒绝。
- MaaS 子域名自动识别为百炼，原生路径推导保持原 host；未新增 DB 迁移、
  模型/vendor 嗅探或 UI 文案。长期契约见
  [百炼 API §6](../api/qianwen-bailian.md#6-v1--视频异步任务仅异步) 与
  [生成参数](../architecture/generation-parameters.md#wan-30-video-contract-2026-11-19)。
- macOS / Flutter 3.47.9 / Dart 3.13.7 验证：format **973 文件、0 变更**；
  analyze **No issues found!**；`flutter test -x screenshots` **3603 通过、11 skip**。
  定向 payload/输入计数测试 13 项通过。
- 参数表（四语、四宽度浅深色及八主题）与 Wan 工作台截图共 **56 项通过**；
  手机滚动水印补拍后工作台 8 项再次通过，无打印异常或溢出。
  已查看 390/834/1024/1440 浅深色实际工作台、手机水印/参考图可达状态，
  以及英文和日文参数表。依据维护中的设计规范和真实渲染，未比对原始设计稿。
  证据：`build/ui-screenshots/workbench_{mobile,tablet,ipad,desktop}_{light,dark}_wan3_video.png`
  与 `generation_*.png`。未调用付费上游；未进行原生手机设备验收。
- **仍欠 Phase 2/3（WAN-08～WAN-10）**：prompt 策略、智能时长、seed、
  首帧固定比例行为确认与多模态素材扩展。保留
  [施工计划](2026-11-wan3-video-audit.md)，Phase 1 已勾选，后续按需另轮实施。

## 2026-11-08 · DESK-03 macOS 原生菜单（阶段实现）

- Settings、八个目的地与快捷键帮助接入原生菜单，复用 `AppShortcuts`；
  四语言 XIB 标签随应用语言更新，路由和原生窗口焦点限制后台导航。
- 保留 AppKit 系统菜单与 First Responder 编辑命令；补齐 Flutter 当前文本历史的
  Undo/Redo 原生入口及 ⌘Z/⇧⌘Z，涵盖模态文本框，失焦后不再修改旧字段。
- 验证：format 967 文件；analyze `No issues found!`；非截图测试
  **3586 通过、12 skip**；4 个菜单行为测试覆盖模态、失焦、语言切换与平台隔离。
  Settings harness 35 项通过，无打印异常或溢出；已查看 About 在
  390/834/1024/1440 浅深色的 8 张实际渲染。
- macOS 27.2、Flutter 3.47.9 Release 隔离探针验证了导航、禁用态、四语言、
  About 4.31.8 (1)、原生 Undo/Redo 和 Quit；未打开生产数据库或发起网络请求。
- 独立 Flutter 3.47.8 SDK 三项门禁通过（3586 通过、12 skip），完整应用隔离
  Release 验证了 Settings、Help 菜单、模态禁用态及同字段撤销/重做。
- 解锁后用户实键确认 ⌘/ 与跨字段复制粘贴均正常；完整应用四语言菜单、隐藏恢复、
  Zoom/恢复、最小化恢复、About 版本和 ⌘Q 已验。VoiceOver 临时开启后恢复关闭，
  隔离应用与测试工具均已退出。
- 后续用户实键确认 ⇧⌘/ 打开及 ⌘/ 重复关闭均通过；Services Settings 正确打开
  系统服务快捷键设置，全屏进入/退出通过。经用户授权尝试的 AppleScript 菜单控制
  被 macOS 拒绝（osascript 无辅助访问，-1719），未改系统权限。
- DESK-03 **尚未完成**：完整应用导航分发次数、原生菜单截图、VoiceOver 导览
  与非美式键盘布局继续跟进。
  原生菜单截图工具不可用时仅记录
  accessibility tree，不把 Flutter PNG 当作原生菜单截图。
  详见 [验收记录](../macos-menu-validation.md) 和
  [桌面标准计划](2026-11-desktop-standards.md)。

## 桌面标准 DESK-01 和 DESK-02 · 阶段记录

- DESK-01 已恢复桥接、隔离菜单语义，完成分段、任务筛选与置顶、导航及[剩余自绘控件审计与修复](../custom-controls-accessibility-audit.md)。
- DESK-02 已实现工作台画廊、浏览器网格与列表及跨栏键盘焦点。Flutter 3.47.8 Windows 原生验证发现的导航 tooltip 与浏览器滑块 AXTree 边界已修复，五页及主题切换复测通过。完整 Narrator 和原生验收仍待完成。

## 2026-11-07 · Microsoft Store 发布准备（实现中）

目标：Windows x64 MSIX；保留 GitHub 站外分发及现有 Mac App Store 工作。
详细依赖、实现边界及验收条件见 [Windows Store 计划](2026-11-windows-store.md)。
WIN-01 构建工具已提交；WIN-02 已开始实现。未安装测试包或提交商店。

- [ ] **WIN-01**：独立 Store 构建、真实产品身份、四语言资源与产物检查。
  - 已新增隔离构建脚本与手动 preparation workflow，显式关闭 direct define，
    生成不签名的测试身份 MSIX；正式模式必须传入 Partner Center 元数据。
  - 检查身份、递增版本、四语言、能力、运行时资源、图标及编译配置，保存产物哈希与来源。
    包校验回归测试接入现有 CI；GitHub 发布 workflow、默认 sideload 设置及 macOS 工程不变。
  - 用户尚未注册 Partner Center，本轮仅做 Windows Store 准备，不虚构正式身份。
    使用与 CI 不同的本机 SDK 必须显式选择 preparation override，正式模式禁止该覆盖。
  - 构建约定及操作入口见 [Windows Store 构建说明](../architecture/windows-store-build.md)。
  - **本机准备构建验收通过（2026-11-07）**：全新隔离源码构建 Windows x64 Release，
    生成 `4.31.8.0` 未签名 preparation MSIX，实际包通过清单/资源检查，保存
    `AppxManifest.xml` 与 `provenance.json`（含 SHA-256）。本地产物位于
    `build/windows-store/preparation-6pov79x0/artifacts/`；构建日志为 `build/win01-package-final.log`。
  - 验证：format 927 文件、0 改动；analyze `No issues found!`；非截图测试
    3530 通过、5 跳过；Store/direct 安全测试各 7 通过；Python 包校验 4 项通过；
    两份修改的 workflow YAML 解析及 `git diff --check` 通过。
  - 边界：本机 Flutter 3.47.9，CI 固定 3.47.8；尚未执行远程 workflow，未安装/启动
    应用、未跑 WACK、未进行正式身份打包或提交。上述剩余 WIN-01 验收保留未勾选；
    应用安装验收与 WACK 属于 WIN-06。
- [ ] **WIN-02**：识别 MSIX 安装、禁用便携模式、验证数据路径与迁移。
  - 已通过 Windows 原生 API 查询进程包身份；只有确认未打包的 Windows 进程可用便携模式。
    身份未知时保守禁用；路径选择、marker 读写和现有设置/向导显示共用此边界。
  - 打包 Windows 不再自动移动 Documents 中的旧数据库；保留站外 Windows 与 macOS 路径。
    已审计数据库、日志、字体、持久媒体、临时缓存及输出路径来源。
  - 后续已改用运行时包家族的 `LocalState/Joycai`，避免 Roaming AppData 合并视图；
    Windows 启动/设置复用保留源数据的显式导入，初始化 FFI SQLite 后复制 WAL 快照及自有媒体。
    原数据库及外部输出不自动迁移/加密。尚欠真实安装、升级/卸载及原生文件操作验收。
  - 验证：format 931 文件；analyze `No issues found!`；非截图测试 3536 通过、5 跳过。
    首轮 wizard 的目录 watcher 出现 Windows access-denied，针对性重跑与完整重跑均通过；
    direct 模式下新增路径/身份测试及该 wizard 测试共 7 项通过，包含真实 Windows API 调用。
    本轮未重新打包或安装 MSIX；WIN-01 留存产物不包含这些运行时改动。
- [ ] **WIN-03**：Windows 凭据保护、事务迁移、恢复与原生验收。
  - 已实现用户级 DPAPI，独立 Windows envelope、启动前迁移/验证、事务读回、
    备份脱敏及跨平台/未知密文拒绝。未打包 Windows 保留现有方式，Mac Keychain 格式不变。
  - schema 54 配合显式降级拒绝；验证发现旧 sqflite 无 handler 时会静默降级，
    因此不能宣称旧二进制仅靠版本号就安全。加密库禁止交给旧版。
  - Windows 恢复页支持重试及明确勾选后清除三类凭据；先验证 DPAPI、保存并检查 SQLite 快照，
    再事务清除凭据、关闭 MCP，保留非秘密数据以便重录。四语言说明及响应式渲染已补齐。
  - 生产 C++ DPAPI 实现通过 MSVC 原生测试；Dart 集成测试通过 stdin/stdout 调用同一原生实现，
    验证迁移、重启、轮换、损坏、失败回滚、备份及外来密文；不是已安装应用/跨用户验收。
  - [验证记录与待验收步骤](../testing/windows-store-storage-security.md)：本机无 Windows Sandbox，
    未改动用户账户、证书信任或安装包。隔离标准用户、跨用户 DPAPI、升级/卸载仍待验收。
    下载 Cookie 仍明文并受已有保留策略控制，隐私说明复核保留给 WIN-05。
  - 本轮最终验证：format 939 文件；analyze `No issues found!`；原生 DPAPI 集成启用时，
    全量非截图测试以 concurrency=2 通过 3546 项、跳过 5 项；默认并发曾触发既有 wizard watcher
    access-denied。Windows/Mac 恢复及 Windows 导入截图共 96 项通过，32 张 Mac 基线哈希不变。
    direct 模式便携/身份/凭据/原生 DPAPI/安全边界专项测试 25 项通过。
  - 全新 Windows x64 Release 未签名 `4.31.8.0` preparation MSIX 已构建并通过包校验：
    `build/windows-store/preparation-rll14jpq/artifacts/`，源码哈希与当前实现一致。
    本机仍为 Flutter 3.47.9 preparation override，CI 固定 3.47.8；未远程运行、安装或提交。
- [ ] **WIN-04**：跨供应商内容安全、共享授权、报告入口与自定义端点处置。
  - 已记录全部 21 条 wire 的[安全验收矩阵](../testing/windows-store-ai-safety.md)，
    枚举覆盖测试避免新增路由漏审。明确流式文本/图片预览可能先于最终状态展示，
    Gemini 阈值和用户共享授权不能代替输出安全验收。
  - 所有路由仍待实际端点/模型验收；正式 Windows Store 打包现在由代码阻止，
    仅 preparation 可用，无命令行绕过。GitHub 和 Mac 打包/运行行为保持不变。
  - 新增 Gemini 输出模式/旧参数矩阵、上传/轮询/恢复 client/结果获取撤权、
    邮件成功/无 handler/异常及复制回退测试。远程 HTTP 处置实现与
    已安装 MSIX 实测仍欠，不能将自动化通过视为完成 WIN-04。
    维护者于 2026-11-08 确认沿用 `joycai@joycai.cn` 与现有维护者处理流程；未发送测试邮件。
  - 2026-11-08 验证：format 941 文件零改动；analyze 无问题；原生 DPAPI 启用时全量
    非截图测试 3552 通过、5 跳过（concurrency=2）；direct 专项 32 通过；Python 打包
    guard 6 通过，包含 CLI 在读取身份/调用 SDK 前拒绝正式打包。未新增安装/付费调用。
- [ ] **WIN-05**：隐私政策、商店材料、能力说明及可用审核账号。
  - 2026-11-08：更新中英隐私政策，说明 Windows DPAPI、包内数据路径、源数据保留、
    未脱敏恢复快照及 Cookie/日志边界；保留 Mac 与站外分发的准确说明。
  - 新增[提交材料草稿](../testing/windows-store-submission.md)：四语言描述、能力说明、
    声明工作表、实际截图采集要求、许可证/素材审查结果和审核步骤。
  - 公开 main 政策仍为 11 月 5 日版本，需合并并复查匿名访问；实际候选截图、素材/字体
    权利确认、Partner Center 字段/评级/市场及限额审核账号仍待完成，未虚构验收。
  - 本轮仅文档变更；核对源代码、现有清单/NOTICES.Z 及官方政策，git diff --check 通过。
    不重复运行无代码变更的 Flutter gates；此前 WIN-04 的测试结果不冒充本轮执行。
- [ ] **WIN-06**：WACK、标准用户安装/升级/卸载及最终候选产物验收。
  - 2026-11-08：全新隔离 Release/preparation MSIX 构建及包校验通过，Store 安全测试
    8 项、Python 打包测试 6 项、原生 DPAPI helper 通过；24 个 PE 均为 x64。
    [验收记录](../testing/windows-store-release-validation.md)保留产物哈希与依赖清单。
  - 静态审计发现 Android 间接依赖带入 dartjni.dll，其 jvm.dll 未随包分发；没有其他
    PE 静态引用 dartjni，但尚不能证明运行时无用或干净环境一致，发布前需解决。
    后续已修复该 JNI 打包问题：Windows 禁止可选 Java 发现并清理旧构建 DLL，
    MSIX verifier 拒绝 JNI/JVM；全新包与 direct=true 增量构建均验证不再含相关 DLL/import。
    具体产物哈希及验证范围见上述验收记录；干净系统运行/WACK 仍待完成。
  - 本机有 WACK，但没有隔离 VM/Sandbox；用户明确要求暂时跳过依赖该环境的检查。
    未安装/签名/运行 WACK，未改变证书信任或系统账户；此项保持未完成。
  - 本轮仅新增验证记录/证据，并单独提交用户删除的 22 个 Dart/Flutter 仓库技能文件。
    GitHub release、默认 MSIX、Mac App Store 及应用代码不变；git diff --check 通过。

待确认：Partner Center 产品/发布者身份、账号类型、目标市场、商业模式及审核测试预算。
正式上传与提交审核另行决定；本地测试通过不等于商店批准。

## 2026-11-05 · AI 授权、参考图选择与 GPT Image 2.6

- AI Sharing 按实际接收方、服务和代理 origin 复用授权；路由路径、厂商标签或
  凭据变化不再重复弹窗。兼容旧记录，拒绝优先，撤回和保存失败仍阻止发送。
- 生图后的画廊刷新不再按当前列表清空参考图；仅确认文件不存在且父目录仍在时
  移除。移出临时工作区只影响对应图片，不再连带清理其他目录的参考图。
- GPT Image 2.6 Flare / Sunburst 增加独立静态图配置、四语种复杂度控件，以及
  JSON / multipart 编码、排队快照兼容。契约和文档未明确项见
  [GPT Image 实现说明](../architecture/gpt-image.md#gpt-image-26-raster-parameters-2026-11-05)。
- 验证：格式检查 927 文件无变更；静态分析无问题；全量测试 3522 通过、10 跳过。
  2.6 工作台 8 个宽度/明暗场景和参数面板 48 个场景渲染通过，无打印溢出；
  已抽查四语言、390/834/1024/1440 参数卡及窄/宽工作台实图。
- 范围：独立测试数据与本地 mock，无真实付费调用、实际用户数据改写、上传或审核。
  SVG/GIF、markup 编辑和 2.6 Batch 不在本次静态图参数接入范围。

## 2026-11-04 · Mac App Store 发布准备（待处理）

目标：先发布 **Mac App Store**，不包含 iPhone / iPad App Store。
用户已注册 Apple 开发者计划；MAS-01 已启用沙盒，MAS-02 正在分阶段实现与验收；
MAS-07 已完成上传处理及当前构建出口合规问卷；MAS-03 已接入四语言应用入口并保存商店政策 URL，
待下一构建携带入口；MAS-04 已实现统一共享授权并完成自动化验证，已完成独立签名实机验收，待最终商店产物复核；
MAS-05 已收紧 Gemini 安全设置并补充内容反馈；MAS-06 已实现 Keychain 支持的凭据保护，
已补齐隔离完整应用旧库迁移、MCP、重启、锁屏连续性及访问拒绝恢复验收；MAS-08～MAS-10 尚未进入实现阶段。
后续按下列编号逐项推进，在本节更新状态、验收证据和剩余限制；长期约定落入对应
架构文档，不把初次审查结论当作永久有效的合规证明。

审查边界：已检查源码、macOS 工程、依赖及现有发布流程，并查阅 Apple 官方规则。
已使用独立 Bundle ID 与合成数据执行本地签名沙盒实机测试（见 MAS-02）；
2026-11-05 已完成商店签名 Archive、本地 pkg 导出以及证书与 provisioning profile 匹配验证；
随后已修复应用分类缺失并通过 Validate，上传处理完成，补充当前构建出口合规问卷；
未进行 TestFlight 安装验收或提交审核，未全面检查商店后台资料。
提交前重新核对规则和最终产物。

### 按依赖顺序处理的问题

- [ ] **MAS-01 · 启用并验证 App Sandbox（已确认阻碍）**
  - **已完成配置启用（2026-11-04）**：`macos/Runner/Release.entitlements` 和
    `DebugProfile.entitlements` 均已开启 `com.apple.security.app-sandbox`。
    Debug/Profile 与 Release 都受约束；现有 DMG 脚本也使用同一 Release 配置，
    没有新增非沙盒 flavor。保留网络、用户选择文件、图片/下载目录及照片库权限；
    MCP 需要网络服务权限，JIT 仍仅在 Debug/Profile 中声明。
  - **已完成源码适配审查**：目录持久授权、Finder 拖放书签、MCP 目录授权、便携
    模式、旧数据迁移和临时结果缓存需要处理；文件操作、原生插件、`open` / `chmod`
    子进程需原生实测。详见 [macOS 沙盒约定与适配清单](../architecture/macos-sandbox.md)。
    后续适配的实现与验收进展归入 MAS-02。
  - **已验证**：Debug / Release 构建成功，两个实际应用签名中 `app-sandbox=true`，
    网络 client/server 权限保留，JIT 仅在 Debug；两个产物均通过
    `codesign --verify --deep --strict`，两份 entitlement plist 校验通过。
    format 检查 894 个文件、0 改动；analyze 为 `No issues found!`。
    非截图测试 3439 通过、9 skip；文档相对链接与 `git diff --check` 检查通过。
  - 当前 Release 产物仍含开发用途的 `get-task-allow=true`，商店分发签名归 MAS-07
    核实；签名结构验证成功不代表可提交商店。未启动生产应用，以避免恢复已有付费
    任务或改动用户数据；沙盒原生交互及重启验收仍欠，因此本项保留未勾选。
  - 验收：检查最终签名应用的 entitlement，并在沙盒环境验证启动、生成、下载、
    文件浏览、重命名、备份恢复与 MCP。确认便携模式不会写入已签名应用包。

- [ ] **MAS-02 · 持久目录授权与沙盒数据迁移（高风险，依赖 MAS-01）**
  - **第一步已实现（2026-11-04）**：统一 `DirectoryAccessService` + Swift 原生桥接，
    接入输出、工作台/文件浏览目录、知识库和 MCP；添加 app-scope bookmark entitlement。
    原生选择器保存安全作用域书签到沙盒本机 plist（不进入 JSON 备份），启动恢复先于
    状态创建/任务恢复；扫描、输出写入、知识库验证和 MCP 读取可重试授权恢复。
    过期书签刷新；离线/失效记录保留；移动后不静默重定向路径，用户重新选择。
    每根目录最多一个会话访问句柄，替换与退出时释放。MCP 只读授权与白名单同时校验，
    取消/选错目录不修改 MCP 配置；通配符和 symlink 边界保留。
  - 验证：format 896 文件、0 改动；analyze `No issues found!`；完整非截图测试
    **3446 通过、9 skip**（新增授权状态/重试/取消与 MCP 配置保留测试）。macOS
    Debug 和 Release 构建通过；最终 Release 内 app-sandbox / bookmarks.app-scope
    均为 true，`codesign --verify --deep --strict` 通过。发布签名仍属 MAS-07。
  - 第一阶段尚需独立测试用户环境中的真实系统选目录、退出重启、拒绝/失效、
    外接盘断开/重连验收；编译及 mock 测试不能代替真实沙盒授权验证。
  - **第二步已实现（2026-11-04）**：参考图片、首尾帧、视频/音频选择与 Finder
    拖入先流式复制到私有 `media/imports`；原生桥接持有同一安全作用域 URL 直至复制
    结束，成功后释放。macOS 入队前另存独立 `media/tasks` 素材快照，复制成功才保存
    并发布任务，覆盖嵌套 generation media 与旧视频参数；重命名与下载 URL 不改写。
    旧待执行任务在启动时抢救输入，失败则本地标记失败、不提交；已有远端任务不重买。
    新保底结果使用持久 `media/results`，图片/Batch 后续写入失权与视频下载重试也覆盖。
    私有素材不受清理缓存影响，暂不自动删除。旧临时结果保留显示，迁移留第三步；
    未提交草稿的 UI 选择仍为会话状态，不宣称恢复草稿界面。
  - 第二步验证：format 901 文件、0 改动；analyze 无问题；完整非截图测试
    **3456 通过、9 skip**。新增输入副本/事务失败清理、同名文件、收到结果后目录失权、
    真实 DB 入队与队列重载、缺失输入拒绝提交、远端操作 ID 保留等测试。
    H3 视频参考素材截图 16 项通过，已查看 390/834/1024/1440 明暗 8 张，无溢出。
    最终 macOS Release 构建成功（80.8 MB），deep/strict 签名验证通过。增量产物曾有
    App.framework 签名不一致；隔离旧 Release 生成目录后重新构建已解决，未手工补签。
    未启动生产应用；真实系统拖放和跨进程重启仍需验收。
  - **第三步代码已实现（2026-11-04）**：启动创建状态/队列前迁移可访问的旧临时结果；
    先复制并校验 SHA-256，再在同一事务中更新完整任务历史、Batch 输出目录、助手附件、
    图层及缓存设置。保留原文件，固定目标名支持中断重试；同名不同源不覆盖，附带 TXT
    保留同一文件名主体。拒绝 symlink/重叠根，跳过 partial；缺失文件保留历史原路径。
    失败记录控制台错误并保留旧根，不改变远端任务 ID/状态，不触发付费重提。
    原生授权识别补上进程自己的临时目录；旧 Batch 新结果不再回写旧缓存。
  - 第三步验证：format 903 文件、0 改动；analyze 无问题；完整非截图测试
    **3463 通过、9 skip**。新增 7 项迁移测试覆盖历史/附件/图层、提示词原文保留、
    同名文件/附带 TXT、复制后重试、目标冲突、DB 回滚、缺失目录/链接/重叠根。
    最终 Release（80.8 MB）及 deep/strict 签名校验通过；增量 App.framework 签名
    不一致再次出现，保留旧生成目录后从空 Release 产品目录构建解决，未手动补签。
    本轮无布局改动，未新增截图验收；真实沙盒首次迁移及跨进程行为仍未实测。
  - 站外版 Application Support 迁入沙盒的评估已记录在架构文档：Apple manifest 只覆盖
    首次创建容器；已有沙盒还需要用户选目录、完整 SQLite/WAL 快照与占用目标处理。
    JSON 备份不含任务历史/助手会话/素材，不能当作完整迁移。第三步未启用整库自动迁移，
    未读取或修改用户生产数据库。Finder 原生拖放与真实进程重启仍需独立环境实机验收。
  - MAS-01 补充的 Finder 书签接入、MCP 双重授权、持久结果回退已实现；便携模式
    限制见下。第四步已接入显式整库迁入；独立沙盒实机验收见下，剩余范围未全部完成，因此 MAS-02 不整体勾选。
  - **便携模式平台限制已实现（2026-11-04，用户决定）**：只支持 Windows。
    设置入口和 `AppPaths` 使用同一平台能力判断，macOS / Linux / 移动平台均不再
    读取或写入 `.portable` 标记，数据目录始终走系统 Application Support。
    Windows 标记与数据目录行为保持；旧标记和旧数据不删除，迁移仍待后续处理。
    验证：format 894 文件、0 改动；analyze 无问题；非截图测试 3439 通过、9 skip。
    设置页前后 harness 各 10 项通过，无 overflow；已查看修改后四宽度明暗截图及
    桌面前后对比。未做 Windows 原生实测；本轮无文案或主题变化。
  - **第四步已实现（2026-11-04）**：首次设置向导的便携模式开关及配套间距
    改用 `AppPaths.supportsPortableMode`，与设置页和底层保持 Windows-only。
    macOS 在构建 AppState/打开业务数据库/恢复队列前提供旧版数据迁入页；已有用户可从
    设置 → 应用安排下次启动进入。四语言明确说明退出旧版、切换数据而不合并、继续后恢复队列。
    用户通过系统选择旧数据目录；SQLite `VACUUM INTO` 捕获含 WAL 的一致性快照，
    只升级副本，校验数据库及私有文件 SHA-256，校验源库/素材未变化后原子切换数据目录。
    源数据及当前沙盒数据保留；失败不切换，可重试。私有 media / mcp-inputs / fonts /
    usage-journal 随库复制，精确更新已复制路径；外部和缺失文件路径保留，不冒充已迁入。
    不导入系统书签；清除迁入的 MCP 授权/令牌并禁用服务器。没有启用自动容器迁移 manifest，
    同一显式流程覆盖首次容器和已存在容器，不接触用户生产数据做测试。
  - 第四步验证：format 909 文件、0 改动；analyze `No issues found!`；非截图测试
    **3475 通过、9 skip**。新增 9 项文件/数据库迁移测试和 3 项交互状态测试，覆盖 WAL、
    已有数据保留、仅升级副本、源变化拒绝切换、链接/重叠目录、缺失引用与失败重试。
    截图 56 项通过：迁入页四语言 × 四宽度 × 明暗、初始/忙碌/失败/成功状态，以及
    向导和设置入口各八张；已查看四宽度明暗代表图与长文案，无溢出。独立启动页显式
    使用主题背景，避免主题的透明 Scaffold 在无壳层时失去对比度。
    从空 Release 产品目录构建成功（80.9 MB），deep/strict 签名验证通过；增量产物的
    App.framework 签名不一致再次通过保留旧产物并重建解决，未手动补签。
    未实际启动生产应用或迁移用户数据；原生只读目录/WAL 权限、退出重启、强制中断
    以及旧数据恢复仍需独立用户环境验收。保留的旧安装暂不提供应用内回切/自动清理。
  - **独立沙盒实机验收（2026-11-04）**：使用本地签名 Release 副本、独立
    `cn.joycai.mas02acceptance.r20261104a` Bundle ID / 容器及合成数据；未启动正式应用，
    未读取或改动用户实际数据库。系统选择目录、书签保存、文件读取/改名写入、取消选择、
    退出重启后的免重选访问均通过。整库迁入原生测试发现并修复三处问题：通知初始化
    不再阻塞首帧；SQLite 快照由引擎创建新文件（先限制暂存目录权限）；WAL checkpoint
    使用返回结果的查询接口并检查 busy。详见
    [实机验收记录](../testing/mas02-native-acceptance.md)。
    已有测试容器整库迁入、激活后 SIGKILL 重启、复制中 SIGKILL 后重试均通过；
    1 GiB 合成素材和图片 SHA-256 相同，源库/旧库校验值保留，新库完整性及附件路径正确。
    format 909 文件、0 改动；analyze 无问题；非截图测试 **3475 通过、9 skip**；
    Release 构建及独立副本 deep/strict 签名校验通过。未覆盖目录移动/删除、外接盘、
    Finder promise/drop、原生活动 WAL 和商店分发签名；不将本地验收视作 MAS-02 全部关闭。
  - **失效/离线补充验收（2026-11-04）**：独立夹具目录移动和删除后重启显示锁定、
    保留来源；取消重授权不丢配置，系统面板重新选择后恢复。64 MiB 专用 HFS+ 镜像
    卸载后刷新标锁，离线重启不丢记录；同卷重新挂载后刷新免重选恢复。
    本轮无应用代码修改；卷生命周期验收不冒充真实 USB 拔插。用户协助完成普通
    Finder 图片拖入，私有副本大小/SHA-256 一致；源测试文件改名后重启，副本仍完整，
    显式添加私有目录后可显示。临时工作区列表按既有语义不持久化。测试进程已停止、
    镜像已卸载；未覆盖 file promise/云端占位文件、视频槽位和真实外接硬件。
    `git diff --check` 通过；文档变更不重复代码门禁。详见实机验收记录。
  - **下载版与商店版彻底隔离（2026-11-09，用户明确选择）**：下载版使用
    `Joycai Image AI Toolkits Direct` 与 `cn.joycai.joycaiImageAiToolkits.direct`，
    商店版保持原名称和 ID；两版独立容器、数据库、设置和目录授权，可并存安装。
    不自动复制或共享旧数据。打包验证新增 ID/名称约束；AppInfo 的 Runner 专用
    变量避免污染插件框架身份。此前 shared-identity 下载版黑屏日志确认为
    `DatabaseService.revealCredential → ModelRepository.getChannels → AppState.loadSettings`：
    ad-hoc 版本读到原签名版密文但无 protector。现在启动前预检所有凭据字段，
    若用户手动迁入密文则显示四语言恢复说明，保留数据；不再进入黑屏或启动任务。
    实机验证：从实际 direct Release 启动，原生窗口/菜单名含 Direct，不选旧库并
    继续后进入欢迎向导；lsof 确认打开的数据库位于 `.direct` 容器，没有读取原库。
    完整构建脚本成功生成独立 Direct Installer DMG，签名及 ID/名称门禁通过；
    四语言恢复页 32 张截图通过并检查代表图，17 项凭据/界面专项通过。
    最终 format / analyze 通过，构建结束后串行完整非截图测试 3595 通过、11 skip；
    打包 Python 正反向校验通过。Xcode 默认配置解析确认商店版名称、Bundle ID 和
    Release.entitlements 保持原值。构建与测试共用 native assets，首次并行运行
    因产物被重建产生 SQLite 动态库缺失；最终串行运行已消除此干扰。
  - **下载版启动修复（2026-11-09）**：用户实机崩溃报告为 DYLD Library missing，
    具体原因是 ad-hoc + Hardened Runtime 的 Team ID 库校验拒绝 FlutterMacOS。
    direct 专用 entitlements 增加 disable-library-validation，保留沙盒与其余
    Hardened Runtime 保护，商店权限不变；包装校验新增必需项及五种正反向用例。
    direct xcconfig 统一 macOS 14.0，避免生成的 Swift package 回退到 12.0 导致构建失败。
    format / analyze 通过，非截图测试 3590 通过、11 skip；Release 构建、最终签名
    检查通过。将故障应用复制到临时目录，替换为独立 Bundle ID 并使用修复后的
    entitlements 重新签名，真实启动进入欢迎设置向导（已读取原生窗口确认），测试
    进程已停止。未更改已安装应用或其数据。已生成本地 Sandbox-Fix DMG，未发布。
  - **下载版统一沙盒（2026-11-09）**：取代下述 11-04 的无沙盒策略，direct
    DMG 改用独立沙盒 entitlements（保留 ad-hoc 签名，不引入商店 profile 或
    Keychain group）。目录书签、Finder 拖放授权、容器数据及旧数据迁入流程统一启用。
    应用设置提供可选的完全磁盘访问说明弹窗与系统设置链接，明确不能解除沙盒或
    代替目录授权。旧版数据须显式迁入，原数据保留；真实系统授权、重启及迁入验收
    仍需单独执行，不由 mock 测试代替。
    验证：format / analyze 通过，完整非截图测试 3587 通过、11 skip；direct
    文件授权专项 13 通过，系统设置跳转成功/失败/异常 3 项通过；权限设置与弹窗
    四宽度明暗及日语窄屏共 20 张截图渲染通过并检查代表图，无溢出日志。
    direct macOS Release 构建成功（81.5 MB），deep/strict 签名检查通过，实际
    app-sandbox / bookmarks.app-scope 均为 true、无 provisioning profile；打包
    校验拒绝缺少沙盒/书签以及携带商店 profile 的反向用例通过。未启动正式应用，
    未修改真实用户数据或系统隐私授权；未重新生成 DMG 或发布。
  - **GitHub 站外发布隔离（2026-11-04）**：打包 workflow 明确使用 direct 模式，
    macOS DMG 以无沙盒、本地签名构建，保留站外 Application Support 路径；不显示
    沙盒整库迁入入口，不强制 security-scoped 目录授权。默认 Runner 仍启用 MAS 沙盒。
    包装前验证实际签名并拒绝沙盒权限/profile；Release 文案明确非商店、未 Developer ID
    公证。MSIX 明确 `store: false`。商店 Archive/上传仍属后续工作。
    验证：format 910 文件、0 改动；analyze 无问题；非截图测试 **3476 通过、10 skip**
    （含默认模式跳过的站外专项）；direct 模式专项 **13 通过**；设置页四宽度明暗
    8 张截图通过并查看。两个 workflow 通过 actionlint，Bash 语法检查通过；最终
    direct Release（80.8 MB）及 DMG 构建成功，实际签名无 sandbox/profile，反向
    校验能拒绝已有沙盒验收应用。未启动站外正式 Bundle ID，未读取用户实际数据。
  - 验收：授权后退出并重启，仍能访问所选目录；目录移动、删除、授权失效时可恢复，
    不静默丢失结果、不扩大文件访问范围、不因恢复失败重复提交付费任务。

- [ ] **MAS-03 · 隐私政策及应用内入口（实现及后台配置完成，待新构建）**
  - 2026-11-05：PR #397 已合并根目录 [中英隐私政策](../../PRIVACY_POLICY.md)，
    两份 README 提供入口；隐私联系人 Joycai / joycai@joycai.cn。
  - 设置 → 关于新增「隐私政策」链接行，复用现有布局、外链按钮及打开方式，
    en / zh / zh_Hant / ja 标签和说明齐全。政策本身为中英双语。
  - 应用与 App Store Connect 使用同一公开地址：
    `https://github.com/Joycai/Joycai-Image-Ai-Toolkits/blob/main/PRIVACY_POLICY.md`。
    未携带登录信息的 HTTP 请求返回 200；浏览器可阅读已合并政策。
  - 已在 App Store Connect → App 隐私 → 简体中文保存政策 URL，保存后页面显示
    正确值。可选「用户隐私选择网址」未填写；数据收集问卷仍为「开始」，
    不把 URL 已保存等同于隐私标签申报完成。未发布隐私标签或提交审核。
  - 验证：format 910 文件无改动；analyze 无问题；非截图测试 3476 通过、10 skip。
    关于页四宽度（390 / 834 / 1024 / 1440）明暗 8 张及英/日/繁中窄屏 3 张，
    共 11 张截图通过并逐张检查，未发现新增溢出；使用独立夹具数据。
  - 当前已上传的 4.31.6 (0) 不含此入口；下次构建上传后再验收商店包中的外链打开，
    因此本项暂不整体勾选。本轮未重新打包、上传或启动用户正式应用。
  - [目录授权服务](../../lib/services/files/directory_access_service.dart)已支持 `revoke` 和 `revokeAll`，
    可在[应用设置](../../lib/screens/settings/widgets/application_section.dart)逐项或全部撤销目录授权。仅移除功能目录不会自动撤销授权。MAS-04 的显式共享授权已单独实现，
    不能以可阅读政策代替同意流程。

- [ ] **MAS-04 · 第三方 AI 数据共享授权（独立签名实机验收通过，待最终商店产物复核）**
  - 所有 AI 协议在实际 HTTP 发送前统一检查授权，覆盖工作台、批量、助手/子代理、
    AI 重命名、模型发现/测试、恢复/重试和 MCP；视频结果下载也接入同一入口。
  - 四语言首次确认展示实际接收方、服务/代理、可能发送的数据、用途和政策入口；
    拒绝或关闭不发送，并保留拒绝决定。“设置 → 关于 → AI 数据共享”支持撤回与
    下次重新询问；凭据、MCP Token 和读取政策不等于授权。
  - 决定按披露版本、服务类型、完整端点、实际接收 origin 和代理绑定并保存到本机；
    不导出、不接受备份注入，整库迁入时清除。端点/服务/代理变化重新确认。
    共享连接逐次检查，撤回可阻止旧客户端后续请求；并发询问合并、持久化失败不放行。
  - 2026-11-05 验证：analyze 无问题；非截图测试 **3496 通过、10 skip**。
    隔离内存/SQLite 与真实回环 HTTP 覆盖拒绝零发送、重启、撤回、地址变化、并发、
    写入失败、取消等待中的请求、备份及迁移排除、307 不向新接收方转发。
    弹窗/授权管理/关于页共 30 张截图，覆盖 390 / 834 / 1024 / 1440 明暗及
    英/日/繁中窄屏；繁中使用 scriptCode=Hant 重新验证，未发现新增溢出。
  - 兼容性限制：自动 HTTP 重定向目前拒绝，需最终 API 地址；依赖重定向的服务/CDN
    需后续显式授权跳转支持。撤回无法收回已发送内容，已受理的任务可能继续执行。
    等待确认仍受原有任务超时限制，失败/停止的任务需用户手动重试。
  - 2026-11-05 独立 Apple Development 签名沙盒已验证首次弹窗、队列恢复、拒绝、
    允许与撤回的跨进程恢复，以及 MCP 授权拦截；拒绝/撤回无额外 AI 请求。
    解锁后两轮重新询问补测通过：等待/关闭无发送，明确允许后才发送。早先一次未解释
    的拒绝终态未复现，保留观察。仍需最终无夹具商店产物安装复核，暂不整体勾选。
    详见 [签名实机验收](../testing/mas04-native-acceptance.md)。使用合成夹具及本机模拟服务，
    未启动正式应用、使用真实用户数据、调用付费 AI、上传或提交审核。
    长期约定见 [AI 数据共享授权](../architecture/ai-data-sharing.md)。

- [ ] **MAS-05 · 生成内容安全（Gemini 设置与反馈入口已实现，跨供应商验收待完成）**
  - 用户确认：安全选项移至「设置 → 应用设置」，所有版本需确认警告后解锁本次页面编辑。
    商店配置仅允许中等或更严格；非商店配置解锁全部档位。新默认值统一为中等过滤。
  - 商店版在设置加载/保存、最终 Gemini 请求参数构造处约束旧值，覆盖旧排队任务和
    MCP 使用的同一参数入口；不能仅靠隐藏 OFF 选项。非商店已有有效值保留并显示。
  - 「设置 → 关于」新增内容问题反馈，联系 Joycai / joycai@joycai.cn；可撰写邮件或
    复制邮箱，不自动附加/发送提示词、素材或密钥。四语言解释范围与限制。
  - 不宣称其他供应商等价过滤；Veo/Imagen 不使用这组参数，中转可能忽略它。
    未增加新的审核服务或自动上传素材，也未凭空增加用户封禁系统。
  - 验证：format 922 文件零改动；analyze 无问题；非截图测试 **3503 通过、10 skip**；
    商店/站外专项各 7 项通过；27 张商店配置及 3 张站外窄屏截图通过，已检查四宽度
    明暗设置页和长文案警告，无新增溢出。两份 workflow 通过 actionlint，站外打包全平台
    显式传入 direct 标记，CI 增加站外安全策略测试。macOS 商店配置 Release 构建通过
    （81.2 MB），未启动、上传或提交审核；测试仅使用隔离夹具。
  - 跨供应商过滤/拒绝、输出处理、最终签名包与年龄分级仍待验证，本项保持未勾选。
    实现约定与人工反馈处理流程见 [内容安全](../architecture/content-safety.md)。
  - 2026-11-08：修复本地 `dart run msix:create` 自行重编译时丢失站外标记的问题：
    默认 `msix_config.windows_build_args` 显式传入 direct=true。原命令实际构建签名
    x64 MSIX `4.31.8.1` 成功，生成 CMake 配置确认标记；站外设置/持久化/请求参数
    8 项专项通过。macOS 站外脚本已配对 Dart 标记与原生配置，本轮未在 macOS 实测。
    商店隔离脚本整段替换 MSIX 配置，不继承该参数；默认商店安全策略保持原约定。
    验证：format 962 文件零改动，analyze 无问题，非截图测试 3588 通过、6 skip；
    已检查站外桌面暗色设置页渲染，默认中等过滤位于五档的第二档。

- [ ] **MAS-06 · 密钥保护（完整应用隔离验收已完成，待最终分发复核）**
  - **2026-11-05**：macOS 商店配置以 Keychain 保存包装密钥，CryptoKit AES-256-GCM
    保护渠道 API Key、代理密码、MCP Token；站外版及其他平台保持兼容路径。
    数据库版本 53 防止旧版误读密文；JSON 备份仍脱敏，隐私政策同步说明版本边界与密钥保留。
  - 旧明文在单事务内迁移，写入后读回校验；失败回滚并可重试。新增/轮换/合并/旧备份
    导入统一加密，删除与重置删除密文。已有密文无法解密时不清空、不降级，显示四语言
    恢复页；仅在无密文的初始化阶段允许创建包装密钥，运行时密钥丢失不自动重建。
  - 三道门禁通过（3511 通过、10 跳过）；32 张恢复页截图覆盖四宽度明暗与四语言。
    独立开发签名沙盒探针已验证首次写入、新进程读取、同身份版本更新、篡改拒绝及
    密钥丢失后读写拒绝；只使用合成凭据，测试 Keychain 项已清理。
  - 商店签名配置补齐 Keychain 访问组；本地商店 Archive 验证现有描述文件匹配。
    没有启动正式 App、读取实际用户数据、上传构建或提交审核。
  - **完整应用实机补验（2026-11-05）**：独立开发签名沙盒 App + v52 合成库，验证
    三类凭据迁移、失败保留与重试、MCP 鉴权/生成/令牌轮换、备份脱敏及重启结果持久性。
    修复 Darwin PRAGMA 返回行导致的启动黑屏，以及 MCP 轮换保存失败时提前更新内存令牌。
    新增 2 项回归，三道门禁通过（3513 通过、10 跳过）；最终隔离签名构建与重启通过。
    用户手动锁屏/解锁期间 150 次采样凭据和 MCP 保持可用，符合 AfterFirstUnlock 策略；
    原生访问组拒绝 -34018 另验保留/恢复，不冒充 Keychain 锁定错误。
  - 分发安装/TestFlight、证书续期、设备重启首次解锁前状态与永久密钥丢失后的凭据重录
    仍待验收/补齐；新增本地加密需重新复核出口合规。
    本项保持未勾选，未使用 Keychain 本身不应描述为必然拒审。
    约定见 [凭据保护](../architecture/credential-protection.md)，
    证据与边界见 [MAS-06 验证](../testing/mas06-credential-protection.md)。

- [ ] **MAS-07 · 商店签名、归档与构建版本（上传处理及出口合规问卷完成，待 TestFlight 验收）**
  - **2026-11-05**：PR #394 已将 Debug/Profile/Release 改为 Apple Development 自动签名，
    启用 Hardened Runtime；接受 Xcode 推荐配置后最低系统要求由 13.5 提高到 14.0。
  - 已完成 Archive 和 `destination=export` 的本地商店 pkg 导出：应用使用 Apple
    Distribution，安装包使用 Mac Installer Distribution。嵌入 profile 的 Team ID、
    Bundle ID、证书指纹及有效期均核对通过；应用 deep/strict 签名验证通过，沙盒开启，
    商店产物不含 `get-task-allow`。完整步骤和边界见
    [MAS-07 本地分发验证](../testing/mas07-distribution-verification.md)。
  - 当前验证产物为 4.31.6、build 0、arm64/x86_64、最低 macOS 14.0。
    归档需显式传入 `MACOSX_DEPLOYMENT_TARGET=14.0`，避免生成插件包的最低系统版本冲突。
  - **Validate 复验通过（2026-11-05）**：首轮发现实际 Info.plist 缺少应用分类；
    在 Runner/Info.plist 明确写入 `public.app-category.photography`，重新归档确认后，
    Xcode Organizer 报告 “Your app successfully passed all validation checks”。
    关闭符号上传和自动构建号管理，保留 4.31.6 (0)。格式、分析及 3476 项测试通过。
  - **上传处理与出口合规（2026-11-05）**：4.31.6 (0) 上传状态「完成」、二进制
    状态「已验证」。检查 Dart HttpClient / BoringSSL 标准 TLS、散列及 MCP 认证用途；
    问卷选择标准加密，用户明确暂不在法国分发。保存后构建为「准备提交」。
    正式发布前须确认销售范围不包含法国；问卷答案不会自动修改地区配置。
  - 未进行 TestFlight 安装验收或提交审核；尚未添加测试员。
    后续核对商店记录、版本/构建号、分类及上传要求，构建号按上传要求递增。
    GitHub 站外打包流程继续独立运行，不把本次导出视为商店审核通过。
  - **2026-11-27 复验（Flutter 3.50.1 / 4.31.9 build 0）**：合入 PR #426 并补齐
    `PrivacyInfo.xcprivacy` 后，已完成全新商店配置 Release 构建（85.1 MB）、Archive 与
    `app-store-connect` / `export` 导出。`x86_64 arm64` 通用架构、`codesign --verify --deep --strict`、
    `pkgutil --check-signature`、嵌入描述文件（`H9WK585493.cn.joycai.joycaiImageAiToolkits`）、
    沙盒/钥匙串权限及不含 `get-task-allow`、`disable-library-validation` 均已验证；
    `cnativeapi` / `objective_c` / `sqlite3` 三个 native assets 框架均确认双架构、合法签名与
    `Info.plist`。尚未执行 Xcode Organizer Validate / Upload、重新填报含 CryptoKit 的出口合规或 TestFlight 验收。
  - 验收：归档通过商店验证并成功进入 App Store Connect / TestFlight。

- [ ] **MAS-08 · Privacy Manifest 与 Required Reason APIs（已补齐应用清单并完成二进制审计，待 Xcode Privacy Report 与上传复核）**
  - **2026-11-27 已实现并审计**：新增 [macos/Runner/PrivacyInfo.xcprivacy](../../macos/Runner/PrivacyInfo.xcprivacy)
    并接入 Xcode 资源构建阶段。基于导出 `.pkg` 解包产物的 `nm -u` / `strings` 符号扫描，覆盖
    `UserDefaults` (`CA92.1`)、`FileTimestamp` (`C617.1`, `3B52.1`, `DDA9.1`)、`SystemBootTime` (`35F9.1`)
    与 `DiskSpace` (`E174.1`)。包内确认应用自身、10 个插件 bundle 及 `FlutterMacOS.framework` 共 12 份清单；
    `fc_native_video_thumbnail` 与 native-assets 框架无独立清单，所需类别由宿主清单覆盖。
    详见 [MAS-07 / MAS-08 审计记录](../testing/mas07-distribution-verification.md#2026-11-27--flutter-3501--4319-0-商店归档与-privacy-manifest-审计mas-07--mas-08)。
  - 仍欠：在 Xcode Organizer 生成归档 Privacy Report 确认无上传警告，并完成 App Store Connect 的 App Privacy 问卷申报。
  - 验收：保留归档隐私报告、清单检查结果及上传验证结果，处理相关警告。

- [ ] **MAS-09 · 商业模式与审核可访问性（待产品决策）**
  - 当前为自带 API Key 的工具；缺少 IAP 本身不足以认定违规，也不能预先保证
    所有 BYOK 模式均获豁免。确认免费/付费下载、是否出售额度/订阅及外部购买入口。
  - 为审核提供可用、限额的专用服务配置和操作说明，不将生产密钥写入仓库。
  - 验收：审核员无需自己购买第三方额度即可验证核心功能；商店说明与实际收费一致。

- [ ] **MAS-10 · 商店材料与最终验收（待后台核实）**
  - 核实支持网址/联系方式、隐私政策、隐私标签、截图、年龄分级、审核说明、
    加密出口合规问卷及发行地区要求；后台未检查不代表这些材料一定不存在。
  - 用 TestFlight 版本在干净用户环境验证首次启动、渠道配置、授权拒绝/撤回、
    生成/取消/失败、保存、目录重启恢复、升级和卸载后的行为。
  - 验收：代码改动满足仓库 format / analyze / 非截图测试三道门禁；涉及 UI 时完成
    四语言与规定尺寸/主题的渲染检查；另记录原生沙盒实测，Flutter 测试不能替代它。

### 官方依据

以下为 2026-11-04 审查时使用的入口，实际实施和提交时应再次核对：

- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)：
  2.4.5（Mac 沙盒与分发）、5.1.1 / 5.1.2（隐私与第三方 AI 数据共享）、
  1.2（含 AI 内容创作的内容安全）、2.1（审核可访问性）、3.1（商业模式）。
- [macOS 沙盒文件访问](https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox?language=objc)。
- [第三方 SDK 要求](https://developer.apple.com/support/third-party-SDK-requirements/)。
- [App Privacy 填报说明](https://developer.apple.com/app-store/app-privacy-details/)。

## 2026-10-26 · GPT Image 2/2.5 Batch

已实现官方 Images 路由的异步提交、自动/手动刷新、重启恢复、未完成清理保护和
任务筛选；一项本地任务对应一项远端 Batch，未知提交结果只对账、不重新购买。
采用 task 行 JSON checkpoint（schema v51），使任务状态与恢复信息原子持久化；
明确价格快照和唯一 usage identity 防止重启重复计费。Nano Banana Batch 留待下一轮。
长期协议、恢复/备份边界与费用约定见 [GPT Image 实现说明](../architecture/gpt-image.md)。
施工提案已退役；UI 继续使用既有控件、暖石灰与语义色，四语言同步。

验证：format 通过、analyze 为 No issues found；非截图测试 3332 通过、9 skip。
四语言 × 四宽度 × 明暗的 Batch 页面和组件 gallery 共 96 个渲染通过，无 overflow；
已查看页面全矩阵及主题组件样本。未调用付费真实 API，也未做原生移动设备验证。

## 2026-10-21 · GPT Image 25-minute timeout and late results

- Added a persisted Application setting, localized in all four languages; default
  25 minutes, applied when a GPT Image request starts.
- GPT Image stream/standard waits retain the original pending request after the
  threshold and warn instead of discarding a paid late image. Explicit cancellation
  still aborts; unrelated model routes keep their existing deadline rules.
- Durable contracts: [GPT Image implementation](../architecture/gpt-image.md),
  [LLM architecture](../architecture/llm-three-layer.md),
  [UI workflow](../architecture/ui-design-workflow.md). Tests cover late saved
  results/usage/cancellation and settings persistence in all four locales.
- Before/after renders at 390/834/1024/1440, light/dark, inspected using the maintained
  repository specification. No paid upstream calls; app-exit recovery is unsupported.

## 2026-10-21 · GPT Image 2 / 2.5 流式生成与渐进预览

GPT Image 2、2.5 Flare / Sunburst（含 dated snapshot）的 Images 路由在任务与模型
均启用流式时发送 `stream: true`、`partial_images: 3`，JSON 生成与 multipart
参考图编辑共用请求构造与校验。任务列表运行卡直接显示最新预览，四语言标明尚未保存；
沿用现有不透明卡片、间距和圆角，390 / 834 / 1024 / 1440 的明暗布局一致。
预览使用独立 chunk 字段，仅驻内存，不进图库、数据库、MCP 输出或输出图片计数；
仅 completed 事件落盘并计量最终 usage，成功 / 失败 / 取消都清理预览。
缺少 completed 的流失败；已有预览后不重发。中转返回 JSON 时消费同一响应，
不重新提交；拒绝流式的中转需用户关闭现有流式开关。首包与后续间隔使用图片生成时限。
协议、超时与交互约定见 [GPT Image 实现说明](../architecture/gpt-image.md) 和
[UI 工作流](../architecture/ui-design-workflow.md)。

新增本地 HTTP 测试覆盖六个 ID 的生成 / 单图与多图编辑、逐次预览、最终 usage、
JSON 回退、错误与截断；队列测试确认预览不落盘、取消可中断仍未返回的上游，
widget 测试确认窄 / 宽布局更新和清理。format、analyze（No issues found）、
非截图测试（3275 通过、9 skip）通过；新增预览 harness 的八张明暗全宽截图已查看。
旧 task/settings harness 的两张 expanded 场景在改动前因过期模型名定位失败，
本轮新增 harness 不依赖该定位。未做付费上游或原生手机实测。

## 2026-10-19 · macOS Dock 任务角标

应用图标使用 AppKit 原生角标显示 `processing` 任务数；等待与结束状态不计入，
归零清除。由应用根节点持有 `DockBadgeService`，监听任务队列并去重跨平台调用，
其他平台不调用原生通道。约定见 [UI 工作流](../architecture/ui-design-workflow.md)。
format、analyze（No issues found）、非截图测试（3245 通过、9 skip）与 macOS debug
构建通过。新增测试覆盖状态计数、去重、清除、生命周期、平台隔离与缺少通道。
另用临时 portable 副本启动 macOS app，通过 Dart debugger 注入内存任务，
LLDB 读取原生 `NSApplication.shared.dockTile.badgeLabel`，确认 `3 → 1 → nil`；
没有调用 AI 接口。Flutter 截图不包含系统 Dock，Dock 截图工具超时，未做外观复核。

## 2026-10-18 · GPT Image 输出控制

GPT Image 2 与 2.5 Flare / Sunburst 增加背景（自动 / 不透明 / 透明）、PNG / JPEG /
WebP 和 0–100 输出压缩；生成 JSON 与编辑 multipart 使用相同字段。PNG 隐藏并
省略压缩，草稿值保留；透明 JPEG 在 schema 和原生协议两层拒绝，工作台四语言提示。
返回格式 / 背景写入响应元数据，既有按实际字节保存流程保留格式和 alpha。
旧队列快照只允许补新增字段的默认值，非默认意图不匹配仍阻止提交。
设计沿用现有表单、下拉框、滑杆与 token，无主题 / 数据库变更。
format / analyze（No issues found）通过，非截图测试 3217 通过、9 skip；参数 specimen
48 个与真实工作台四宽度 × 明暗 8 个通过，已查看明暗全宽度及英 / 日参数图。
修复英文压缩标签与透明选项窄栏省略；背景字段使用全行。未做付费上游或原生手机实测。

## 2026-10-18 · GPT Image 2 / 2.5 支持复核

按 OpenAI 官方文档复核 GPT Image 2、2.5 Flare / Sunburst 及各自 dated snapshot。
已有模型识别、尺寸约束、质量档位与 16 张参考图上限正确，无生产代码改动。
新增 12 个回归测试覆盖六个官方 ID 的 schema、生成 JSON、单图 / 多图 multipart
编辑及回包图像、用量、实际规格。当时尚未接入透明背景、输出格式 / 压缩、mask、原生渐进
预览和 Responses 图像工具。后续支持进度见 [GPT Image 实现说明](../architecture/gpt-image.md)。
format / analyze（No issues found）通过，非截图测试 3210 通过、9 skip。
无 UI 改动，无付费上游请求，第三方中转行为未经实测。

## 2026-10-18 · Nano Banana 2.1

按 Google 官方模型页与 generateContent 文档接入 `gemini-nano-banana-2.1`：
修复新命名被判为聊天模型的问题，独立 profile 提供 14 种比例、1K/2K/4K、
最多 14 张参考图，以及默认 / minimal / medium / high 图像思考参数。
工作台复用既有表单与四语言标签；原生 Gemini 与兼容 chat 分别编码思考字段。
过滤 Gemini 内部 thought 图像，保留最终图像、推理文字及用量。
参数、请求与已知边界见 [API 说明](../api/nano-banana-2.1.md)。

同轮复核旧模型：Flash Image 补齐 512 尺寸、minimal / high 思考档与 14 张参考图上限；
Pro 修复官方 `gemini-3-pro-image` ID 未命中专用 profile 的问题，提供含 21:9 的
10 种比例、1K/2K/4K 与 14 张参考图上限，保持自动思考。保留旧 3.1 Pro ID 的兼容匹配。

验证：format 与 analyze（No issues found）通过；非截图测试 3198 通过、9 skip，
包括本地假服务验证三个模型的同步 / SSE 路由和 payload。参数 specimen 48 个渲染通过；
真实工作台三个模型四宽度 × 明暗 24 个通过且已查看，窄窗展开面板并滚动至参数控件。
设计依据为既有规格、组件与渲染；无主题改动、无数据库迁移、无付费真实请求。
原生移动设备与第三方中转透传未经实测。Search grounding 的来源展示、视频/PDF
参考输入和带签名的连续图像会话未接入，未在本轮 UI 暴露相应开关。

## 2026-10-13 · MCP 图像生成第一阶段

桌面应用新增默认关闭、Bearer 鉴权的 localhost Streamable HTTP MCP 服务；
支持配置模型发现、typed 参数查询、文生图、参考图/edit、状态查询、取消和结果读取。
复用生成 schema、dispatcher 与任务队列；不新增视频或独立文本生成入口。
schema v50 原子保存请求去重键与任务，持久化错误、警告和部分结果，重连可查询，
删除历史也不会让同一请求键再次付费提交。参考图按允许目录校验并复制到应用目录；
连接凭据及本机授权不随备份导出/导入。四语言设置提供端口、允许目录、复制配置与轮换令牌。
长期设计与使用说明见 [MCP image server](../architecture/mcp-image-server.md)。

验证：format / analyze（No issues found）通过；非截图测试 3183 通过、9 skip。
真实 MCP SDK 客户端配合本机假 provider 覆盖文生图/edit、重连、去重、取消、错误脱敏、
部分结果与资源读取；迁移、备份和监听生命周期另有测试。
Connectivity 渲染 11 个与组件 gallery 32 个通过，已查看 390/834/1024/1440 明暗面板
及英/日/繁中错误状态；macOS debug build 成功。
未调用付费真实 provider，Windows/Linux 原生运行验证与视频 MCP 留作后续。
设计依据为仓库规格、已有控件与真实渲染；本轮施工说明已退役。

合入前复核修复：允许目录被 symlink 替换时不扩大授权；缺失目录不阻断其他目录或已有
结果复用；拒绝超出总像素预算/画布边界的动画帧；预览尺寸按实际返回图像报告；
provider 原始错误只留本机日志，MCP 返回稳定摘要与 HTTP 状态，避免编码后的凭据泄漏；
先持久化 processing 再访问 provider，写盘失败不提交付费请求。补充令牌撤销、Host 校验
和上述问题的回归测试。

## 2026-10-05 · 工作台生成设置与 TXT 伴随文件

图像/视频共用的「队列设置」改名为「生成设置」，按输出文件、任务执行、安全设置
组织，复用 App 控件、暖石灰表面与主题令牌。安全阈值默认折叠，执行滑杆去掉独立卡框，
宽面板并排、窄面板纵排，避免低频设置撑高初始面板。新增默认关闭的「保存提示词为 TXT」；
偏好落库，提交时快照到任务参数，每个成功落盘的图像/视频旁写同名 UTF-8 `.txt`，
记录输入图像文件名（含视频首尾帧/参考图）与完整提示词。读取持久化 generation
快照，因此等待、重启与重试不受之后的 UI 修改影响。TXT 写入失败只记警告，不重试
已付费生成、不移除媒体；TXT 不进入媒体 resultPaths。输出跟随实际结果目录（含缓存回退）。

验证：format / analyze（No issues found）通过；非截图测试 3157 通过、9 skip。
Workbench 与组件 gallery 66 个渲染测试通过，另补 Orange 主题下英/日/繁中开关点击
及持久化检查 3 个通过；后续紧凑布局 12 个截图/展开交互检查通过，
复核 390/834/1024/1440 明暗设置面板与八主题组件图。
设计依据为仓库规格、组件与前后真实渲染；未使用历史原始设计帧，未做付费上游请求或
原生手机验证。版本升至 4.29.0+0，无数据库 schema 变更。

## 2026-10-03 · 生成参数模块与共享表单

图像/视频共用 typed schema、请求快照、验证与参数编辑器；参数表拆成八个 profile
模块，完整注册表同时供计费条件词汇使用。Dispatcher 仍是唯一选路处，具体视频 wire
各自使用参数契约；别名可在已选原生 wire 内选择能力 profile，设置落库，不改变路由。
UI 复用现有 App 控件、尺寸编辑器、字体、主题与玻璃；presentation / editor registry
可独立替换控件和占行规则。Grok Imagine Image 2.0 的两项「Auto」改为 Default / Auto，
保留 unset / explicit auto 两个 API 值，四语言一起更新。

视频帧与参考图冲突显示原因并阻止提交；不支持的尾帧仍可移除。Seedream 拆图层隐藏
无效比例/组图数；透明编辑显示固定 PNG，读取实际源图 alpha 后再请求，绕过会去掉
透明通道的 JPEG 压缩。新任务只存一份 versioned generation JSON，旧平面参数仍可读；
首次提交验证 model/channel/wire/profile，已接收视频任务保留原 job/surface 恢复路径。
偏好按模型、渠道、wire、操作隔离，旧 family 值只作迁移种子，失效草稿不被擦掉。

不变量与扩展流程见 [生成参数与表单](../architecture/generation-parameters.md)，LLM/UI
架构笔记已链接它。原施工计划与执行记录保存在
`git show 3e267163:docs/plans/2026-10-03-modular-generation-parameters.md`，提交后退役。
分支 `codex/modular-generation-parameters`；无版本/数据库 schema 变更。

验证：format / analyze（No issues found）通过；全量非截图测试 3160 通过、1 skip
（Windows watcher 的一次环境失败单测重跑及四 worker 全量重跑均绿）。Workbench 与
参数 specimen 共 100 个渲染通过、无布局异常；组件/markdown gallery 32 通过。参数覆盖
四宽度、四语言、明暗与八主题，已检查真实页面和主题样本。没有付费上游请求或原生
Android/iOS 实机验证；窄桌面截图不声称原生平台覆盖。既有上游/计费债务留在下表。

## 2026-10-01 · 用量图表

用量摘要改为 Token 构成圆环（输入 / 缓存输入 / 输出，保留精确计数及占比）与缓存命中率圆环。
构成分母是全部 Token，命中率分母仅是输入 + 缓存输入；无输入时仍显示「—」。
布局按卡片可用宽度降级：桌面横排、iPad 成本在上而图表并排、窄窗/手机堆叠，手机命中率卡采用较小圆环。
实现位于 `screens/metrics/widgets/usage_summary.dart` 与 `usage_token_charts.dart`；截图补齐窄屏暗色和日语 Orange 主题。
仅验证桌面宿主的各宽度渲染，未验证原生 iPad/iPhone 设备。

## 已执行（不要重复立项）

| 方案 | 做了什么 | 结论现在住在哪 |
|---|---|---|
| `2026-08-ai-improvement-plan.md` + `2026-08-ai-capability-review.md` | M1 五个 P0 bug、M2 协议层四个共享机制（`LLMApiException` / `decodeJsonBody` / SSE 骨架 / 日志脱敏）与纪律清零、M3 三期子代理 | `architecture/llm-three-layer.md`、`architecture/assistant-context.md`；代码见 `protocols/protocol.dart`、`sub_agent_runner.dart`、`repositories/assistant_note_repository.dart`、`delegateToolFor` 的 `knowledge` / `draft` 两个 kind |
| `2026-08-vendor-protocol-model-refactor.md` | `WireProtocol` + 按 surface 解析协议、v36 `wire_protocol` 列、dashscope 三协议、模型编辑器四态 | `architecture/llm-three-layer.md`。文档最后的「未实现」两条（C 期 MiniMax 视频、`VideoJobProtocol.cancel`）**现在都已实现**（`minimax_video_protocol.dart`、`protocol.dart:150`），状态行本身已经过期 |
| `2026-08-dashscope-native-image.md` | qwen-image / wan 原生出图：一个 vendor + 一个 protocol，不新增 `ProtocolFamily` | `protocols/dashscope_images_async_protocol.dart`、`vendors/vendors.dart`。§7 的第 3 条并入下面「还欠的」 |
| `2026-09-llm-endpoint-audit.md` | 十二片 L1 全部落地（分支 `fix/llm-endpoint-audit`，一片一个 commit） | 协议事实回写进了 [`../api/`](../api/)。第 3 节的实机清单并入下面「还欠的」 |
| `2026-09-model-kind-protocol-pin.md` + `-design-prompt.md` | 模型类型声明 + 多媒体协议点单：中转站不再靠 id 猜 | `model_descriptor.dart`、`llm_dispatcher.dart`；三条没做的并入下面「还欠的」 |
| `2026-09-file-browser-folder-ops.md` | 文件浏览器目录树的新建 / 改名 / 删除 / 移动 | `services/files/folder_operations_service.dart`；与设计稿的偏离见 `architecture/design-tokens.md` §5b / §6 |
| `2026-09-file-browser-file-delete.md`（设计稿 `B1c 文件浏览器-删除文件`，`git show 7cf72e3:docs/plans/2026-09-file-browser-file-delete.md`） | 文件浏览器删除**文件**：右键菜单末组一行、选区悬浮条一枚红色字形、Delete / 退格；有废纸篓走废纸篓，没有才是永久删除 | `services/files/file_delete_service.dart`（执行时重新自证：目录 / 注册根 / 要废纸篓而本机没有，三条各自拒绝，单条失败不拖垮整批）、`screens/browser/widgets/file_delete_dialog.dart`、`core/text_editing_focus.dart`（文本框活着时，屏级快捷键整段让位：一个文本框没吃掉的键仍会上浮，而这个 handler 位于 `DefaultTextEditingShortcuts` **之下**，抢走就等于字段永远收不到——目录树的行内改名编辑器只处理 Escape，其余故意让上去。`test/screenshots/browser_shortcut_scope_test.dart` 在真实应用树上按 Cmd+A / 退格 / Delete / F2 钉住这条） |
| `2026-09-ui-rewrite-feature-inventory.md` + `-liquid-glass-design-prompt.md` | 液态玻璃翻新的功能对照表与出稿 brief（PR #219 已合入） | `architecture/design-tokens.md`。功能清单拍的是翻新**之前**的 v3.33.0，翻新之后它描述的界面已不存在 |
| `2026-09-multi-directory-nav-outline.md` + `-design-prompt.md` | 多目录导航条（设计稿 `A1b`）：画廊与文件浏览器勾选多目录后的 chip 索引、scroll-spy、四级宽度降级；浏览器补「按文件夹分组」；排序菜单改玻璃 Float（PR #248、#249） | 偏移表与 spy 在 `core/folder_outline_geometry.dart` / `folder_outline_spy.dart`（跳转靠算不靠量，视口外的 sliver 没有 RenderObject）；chip 条 `widgets/files/folder_outline_bar.dart`；分组 `FileBrowserState.groupByFolder / folderSections`；玻璃菜单的单选 / 复选 / 说明行 `AppGlassMenuItem.checked / radio / hint`。与稿的两处出入：跳转落点是组标题顶边贴判定线（标题自带 10px 上留白即稿子的 +12）；折叠 chip 的菜单行无路径副行 |
| `2026-09-spec-based-billing.md` + `-design-prompt.md` | 计费组第三种模式「按规格」：单位（张 / 秒 / 条）× 档位表（尺寸 · 质量 · 时长三个可选条件 + 单价，填得最多的行优先，全空行兜底）；请求的规格从工作台参数读、OpenAI Images 回显的实际尺寸优先；单价与数量快照进用量行，读时算钱 | 非 UI 部分已落地：v42 迁移（`fee_groups.output_unit / output_rates`、`token_usage.output_*` 四列）、`models/spec_rate.dart`、`services/llm/output_spec.dart`（归一化）、`services/billing/spec_billing.dart`（匹配与计价）、`LLMService.specUsageFor`（三条记录路径共用的纯函数）、`usage_stats.dart` 的 `spec` 部分与 `TokenUsage.unmatched`。视频仍在提交时计费（同按次）。UI 按 D2b 稿落地：`widgets/models/spec_rate_table.dart`（单位 chip + 档位表 + 校验）、`widgets/models/fee_group_summary.dart`（三种模式同一格式的摘要）、`services/billing/spec_known_values.dart`（条件取值 = 家族参数表 ∪ 协议参数表 ∪ `VeoResolution`）；用量页分组行数量列、未匹配提示与「去补档位」、明细「规格」列。与稿的出入见下面「还欠的」 |
| `2026-09-image-size-picker-design-prompt.md`（设计稿 `A1c 尺寸选择器`） | 一个尺寸选择器服务 gpt-image-2 / 2.5、qwen-image、wan2.7-image(-pro)：规则成数据（`ImageSizeRules`：网格 / 单边上下限 / 比例 / 面积）；提供成数据（`ImageSizeVocabulary`：比例 chip、档位、哨兵含义、万相官方表）；比例 × 档位两轴主控、宽高退到第三位、规则收成一行、违规只点名挡路那条并给一键修正、即时生效 + Esc 撤回、回落提示、计价档标签（只写档名、无计费组不出现）。桌面 / 平板为锚在字段右缘的玻璃浮层，手机在参数 sheet 内原地展开。按档计费行现按面积就近归档（`specRateTierOf`）。旧的 460 宽对话框删除 | `services/llm/image_size_rules.dart`、`image_size_vocabulary.dart`（纯函数，`test/services/llm/image_size_vocabulary_test.dart`）；`screens/workbench/widgets/size_picker/`（`test/screens/workbench/size_picker_test.dart`，截图 `test/screenshots/size_picker_shots_test.dart` 与 workbench `sizePicker`）。与稿的出入：手机键盘弹起时「摘要 + 宽高 + 提示」钉在键盘上方的 sticky footer 未做（sheet 整体滚动）；比例 chip 组 / 档位组内的 ← → 组内移动未做（Tab 逐个经过）；修正显形的旧值删除线改为句中写出旧值；平板浮层宽 = min(340, 字段宽 + 16)，不读抽屉宽 |
| 2026-09-14 LLM 层对照 `ai-agent-architecture` skill 审计（无方案文件；五路只读审计 → 六个分支） | 修：chat wire 完整性（内容拦截一律抛、截断/空 200/半截工具调用不再当成功、`<think>` 只认开头、③ 调用 id 唯一、回传载体按模型作用域）#265；计费与媒体（计费面接受后不重试、视频任务 id 落库并跨重启续轮询、下载校验与不给签名链接带 key、`LLMConfigException`）#263；助手运行时（恢复时修配对、压缩失败不动历史、KB 应用前复核磁盘、收尾轮撤工具）#266。补：Gemini `thinkingConfig` 与 raw parts 回传、百炼 ① 面 `enable_thinking` / `enable_search` #268；Retry-After、可中止请求、上下文预检、日志脱敏与关联 #267；OpenAI Responses 协议面 #269 | `architecture/llm-three-layer.md`（chat wire 完整性、Responses 两节）、`architecture/assistant-context.md`（不变量 10–11）、`api/responses.md`、`ai-agent-playbook/`（与 skill 同步，#264）。欠的并入下面「还欠的」 |
| D2 `用量统计` 稿 1d–1h（无方案文件，直接按稿施工） | 费用组页面：头行 + 桌面双栏 / 平板单栏 / 手机全屏页，拖拽排序（v43 `fee_groups.sort_order`） | `widgets/models/pricing_group_manager.dart` 与 `widgets/models/fee_group_*.dart`；与稿的出入见下面「还欠的」 |
| `2026-09-large-file-split.md`（八片，分支 `claude/split-*`，一片一个 PR） | 1500 行以上的八个文件拆开：`prompt_optimizer_agent` 4207→1352 · `prompt_optimizer_view` 2759→595 · `video_config_panel` 1947→573 · `openai_chat_protocol` 1784→796 · `anthropic_chat_protocol` 1670→420 · `directory_tree_item` 1593→701 · `ai_rename_dialog` 1510→477 · `model_edit_dialog` 1497→290。两种手法：并列的顶层单元拆成独立库（两个协议、`widgets/files/folder_drop_feedback.dart`、`folder_tree_row.dart`）；一个大类或大 State 用 `part` 拆，私有 static 变库私有顶层声明、State 的 builder 变 State 上的具名 extension —— **元素树一个节点不变**，所以没有把卡片改成独立 widget。顺带：`browser` 不再横向引 `workbench`；问答卡的虚线用回共享节奏；**AI 重命名的冲突逻辑下沉到 `services/tasks/ai_rename_review.dart` 并第一次有了测试，由此找到并修掉一个会删用户照片的 bug**（两行重名时点「改名」原样还回同名、「覆盖」删掉另一行刚放好的文件；现在 review 与 executor 两层都拒绝，UI 上禁用并说明）。**`llm_dispatcher.dart`（1586 行）刻意没拆：它是唯一路由表，拆开就违反那条不变量 —— 按行数扫到它不要立项。** | ④ 的文件 ↔ 不变量对照在 `architecture/llm-three-layer.md` ④ 一节；助手七个文件在 `architecture/assistant-context.md`「Where it lives」；AGENTS.md 的 map。拆分手法与各片的坑（插值里补类名会静默编译通过、extension 里库作用域优先于 `this`、截图要比像素不比字节）在上面 `git show` 的方案原文里 |
| `2026-09-assistant-output-cap.md` + `-execution.md`（八片，分支 `claude/assistant-output-cap`，一片一个 commit） | 提示词助手输出截断：模型级「最大输出」（v44 `llm_models.max_output_tokens`、协议唯一读口 `outputCapFor`、① 字段名按 `VendorProfile.outputCapField` 声明、④ 的 8192 退为兜底、编辑器区块 + 卡片 chip、发现时按键形预填上下文窗口——上限刻意不预填）；截断对策（`length` 的半截调用一个不跑、配有指向的 `output_truncated` 结果、连续两次即停并跳到模型设置，子代理同款）；压缩摘要由 App 附最新提示词而不再让模型重抄（跨次压缩接力）；四个模式提示加「交付前不写散文」；子代理 note 限长；`write_knowledge_file` 按节写入（`replace_section` / `append`，拼好后仍 stage 整文件） | `architecture/llm-three-layer.md`「输出上限」、`architecture/assistant-context.md`「The output side」与不变量 12–13、`api/usage.md` §3；设计稿链接在前者。方案原文 `git show 2e7f443:docs/plans/2026-09-assistant-output-cap.md`。欠的并入下面「还欠的」 |
| `2026-09-debt-sweep-execution.md`（二十二片 + 四次 review，分支 `claude/debt-sweep-4.9`，v4.9.0） | 清「还欠的」里用户点名的三组。① 代码：state 换新列表（视频参考图 / 文件夹切换 / 下载器日志）；视频面板头部放不下时整栏单滚动；AI 重命名「覆盖」禁用态的测试口子；截断标记与 `modelDbId` 跨重启（`LLMMessage` 上的宿主簿记字段）；按节写入的卡片标出节名、hunk 头带所在标题；九个协议的「200 里什么都没有」改抛 `LLMApiException`、`fromJson` 拒收未知 role；`VendorProfile.webSearchOn` 让编辑器与三个 payload 同答，百炼 ④ 面不再带 `web_search`。② 动效：「还欠的」七条全做（见 `plans/README.md` 第四轮）。④ 决策项：S1 / S3 走「明说 + 文件权限 + 生命周期」不上钥匙串（理由见执行文档「决策记录」）；`runTurn` 拆出四个 helper；助手一次 session 通知 1,122 → 29 次 build（`ListenableSelector`）；D2a 三条；十五个 1000–1500 行文件拆分。**与台账不符的两条**：视频 / MJ 请求早已走 `sendJsonRequest`；timeout 取证的「① 累积器」早已落地 | `architecture/assistant-context.md`（Where it lives 九个文件、截断标记持久化）、`architecture/llm-three-layer.md`（联网搜索同一答案、`llm_errors.dart`、`model_capability_tables.dart`）、`architecture/design-tokens.md`（`accentRule`、`AppMotion.sceneFor`）、`plans/README.md`、AGENTS.md map。执行文档原文 `git show 99b2784:docs/plans/2026-09-debt-sweep-execution.md`（施工记录里有每片的偏离与量出来的数字）。欠的并入下面「还欠的」 |
| `2026-09-seedream-execution.md`（七片 + 两次 review，分支 `claude/seedream-image-model-support-f4e87c`，v4.10.0） | 火山方舟 Seedream 生图：`Vendors.volcengineArk`（按量 `/api/v3` · 套餐 `/api/plan/v3` 两个同类型变体）+ `WireProtocol.arkImages` + `ModelFamily.seedreamImage` 按版本出表（5.0 pro · 5.0 lite · 4.5 · 4.0 · 3.0 + 兜底）；尺寸 = 档位 + 比例查表；水印明发默认关；5.0 pro「任务」三段（生成 / 拆图层 / 透明编辑）；中转上认得出的 Seedream 走方舟 body；组图放宽超时。顺带：变体按地址回读、同族变体卡印路径、按规格选单收 id 表。设计稿 Claude Design `D1e`。套餐端点实机出图验证 | `architecture/llm-three-layer.md`「火山方舟 · Seedream」、`api/volcengine-ark.md`（含 §7 实测）。执行清单原文 `git show 294432d:docs/plans/2026-09-seedream-execution.md`（决策记录 13 条、施工记录每片的偏离）。欠的并入下面「还欠的」 |
| `2026-09-channel-route-model.md` + `-execution.md`（十六片 + 三次评审，分支 `claude/channel-route-model-*`，PR #304 · #305 · 本轮） | 渠道 × 线路 × 模型：一份密钥一个渠道，渠道下每个协议族一条线路（v45 `llm_channels.routes` 内嵌文档、`llm_models.active_route / route_params`，读时迁移、请求逐字节不变——真实发请求比对），模型选当前线路、每条线路独立参数、切线路空白起步；改主线路先钉住跟随者；同密钥旧渠道只检测、逐组确认合并（加「请求不变」闸）；界面按 D1f：渠道栏平台 + 线路徽标、渠道编辑线路表与实际地址、向导平台优先建全部线路、模型编辑线路条与差异卡、合并审阅 | `architecture/llm-three-layer.md`「渠道 × 线路 × 模型」与红线表；代码 `services/llm/{channel_routes,model_routes}.dart`、`vendors/platforms.dart`、`services/catalogue/{route_switching,channel_merge,channel_merge_executor}.dart`。原文 `git show 9e90547:docs/plans/2026-09-channel-route-model{,-execution}.md`（执行清单的施工记录有每条偏离的理由）。欠的并入下面「还欠的」 |
| `2026-09-ark-image-stream-execution.md`（四片 + 一次 review，分支 `claude/ark-live-tests`，与套餐实测文档同一 PR） | Seedream 流式出图：方舟自家渠道上 5.0 lite / 4.5 / 4.0 发 `stream: true`，逐张下载推出；空闲守卫按单图期限计；执行器边到边存。中转与 5.0 pro 照旧同步。顺带：套餐实测补了 chat 面思考开关（不需要方言）、流式事件形状、拆图层响应形状 | `architecture/llm-three-layer.md`「火山方舟 · Seedream」流式一条、`api/volcengine-ark.md` §5 · §7 · §7.1。执行清单原文 `git show a305018:docs/plans/2026-09-ark-image-stream-execution.md` |
| `2026-09-channel-route-followups-execution.md`（八片 + 两次评审，分支 `claude/channel-route-followups`） | 渠道 × 线路欠账清零：合并连助手对话里的模型链接一起改写（库里的行与打开着的会话）、合并审阅把已选模型 / 用量记录 / 对话链接分开计数；换预设与向导同源建平台全部线路；路径「主机本身」一态（自定义平台给「用主机本身」）；联网矩阵「未实测」第三态（画像声明 `untestedWebSearch`）；向导每条线路的私有能力一词；作用域灰字紧跟标题（`AppSectionLabel.suffix`）、手机线路条横向滚动。渠道栏副行不显示渠道标签维持设计 ① 原意 | `architecture/llm-three-layer.md`「渠道 × 线路 × 模型」。原文 `git show 8285ca7:docs/plans/2026-09-channel-route-followups-execution.md`（裁定表与施工记录） |
| `2026-09-ark-layers-execution.md`（五片 + 一次 review，分支 `claude/ark-layers`，v4.15.0） | 拆图层落库与画布还原：`GeneratedImageLayer` 与图按位置对齐（`LLMResponse.imageLayers` / `LLMResponseChunk.imageLayer`，方舟逐项下载保对齐）；v46 `image_layers` 按路径存组、层号、名字、描述、框，应用内改名 / 移动带着走、覆盖时退掉旧行；全屏「图层画布」按框叠回底图、逐层显隐、点选描框、导出可见层合成图；入口是图片卡角标与右键一行。设计稿 Claude Design `A7 图层画布` | `architecture/llm-three-layer.md`「火山方舟 · Seedream」拆图层一条、`api/volcengine-ark.md` §6。执行清单原文 `git show 0ad48c6:docs/plans/2026-09-ark-layers-execution.md`（施工记录有与稿的四处出入） |
| `2026-09-capability-audit-fixes-execution.md`（十七片 + 五次 review，分支 `claude/model-capability-fixes`） | 2026-09-19 用 `ai-agent-architecture` skill 审模型能力支持（不含 Sora）后的修复。静默失败：出图 0 张判失败并带模型原话；① 流式内联图的文本闸门（不重复、不丢尾）；万相 usage 不再按 token 计费（`dashscope_usage`）；上下文压缩不带联网搜索（`llmNoServerToolsKey`）。协议：`requestStream` 续跑 `pause_turn`；MiniMax ① 思考方言 `openaiAdaptiveObject`（实测 2026-09-19）；③ 异常结束无输出按整段判失败、百炼私有面补空回复规则、GLM `sensitive` 归 `content_filter`。视频与计费：「继续原任务」续轮询 / 重下载不重新付费；按规格计费的视频行按上游回报时长改写（`video:<job id>` 行）；「与按次相同」提示只在单位为「条」时出现（按次本身不乘张数，裁定）。发送前：四条出图路由按模型尺寸控件校验（`optionsWithCheckedSize`）；④ base 自动补 `/v1`、去 `/messages`；Anthropic 思考方言只在拼写被拒时翻转。结构：Veo 分辨率 / 比例成为模型声明、面板无固定控件；视频选单与提交共用 `_videoSubmitRoute`；连接测试的补全探测保留线路；聊天线表穷举 | 代码与测试；MiniMax 实测写进 `api/minimax.md` §1。执行清单原文 `git show 5d0a825:docs/plans/2026-09-capability-audit-fixes-execution.md`（施工记录与每批 review 的发现）。欠的并入下面「还欠的」 |
| `2026-09-assistant-mode-regroup-execution.md`（五片 + 五次逐片 review + 一次整体 review，分支 `claude/prompt-assistant-design-review-39a2bd`；设计稿 Claude Design `A3d 提示词助手-模式重组`） | 提示词助手三段开关「系统提示词｜知识库｜库编辑」重组为两级「任务预设｜知识库 › 用它来：出词｜维护」——**枚举、持久化、历史图标不变**，只是三个旧值的另一种呈现。开关移到右栏顶部，未配置知识库时「知识库」段仍可点（落到状态卡），运行中两级锁定并说明；工具头徽标「任务预设 · 预设名」/「知识库 · 出词｜维护」。任务预设卡先任务后文本：编辑器默认折叠，内置「通用优化」成为选单首项（只读、可另存为预设），说明行由正文首段派生（不加库列），未保存时换预设先确认。三个模式各有空状态（预设砖 = 选中不发送；示例 = 填入不发送、接在草稿前）。维护左栏「文档｜参考图」分段。**出词⇄维护同会话切换**：`session.mode` 只在知识库对内可变，运行中 / 跨依据在 session 一层拒绝，被拒的切换不落到新会话，mode 随会话落库，暂存的改动切换后仍可应答、右栏仍列出 | `architecture/assistant-context.md`「What about a session may change」；代码 `prompt_optimizer_session.dart`（`switchKnowledgeUse`）、`optimizer_config_panel.dart` + `optimizer_config/{sys_prompt_card,preset_summary}.dart`、`optimizer/optimizer_empty_state.dart`、`optimizer_left_panel.dart`；测试 `assistant_kb_use_switch_test` · `optimizer_empty_state_test` · `optimizer_left_panel_test` · `preset_summary_test`。执行清单原文 `git show e999887:docs/plans/2026-09-assistant-mode-regroup-execution.md`（决策记录四条、每片与稿的出入与 review 处置）。欠的并入下面「还欠的」 |
| `2026-09-preset-output-kind.md`（七片，逐片 review + 一次两路独立的整体 review，分支 `claude/preset-output-kind`；设计稿 Claude Design `A3e 提示词助手-预设产出类型`） | 任务预设带一个**产出类型**（`PresetOutputKind`：提示词｜分析文本，`system_prompts.output_kind`，v47；只有 refiner 预设有，未知值回落提示词）。它是预设的属性，不是第三个模式：在提示词库的模板编辑框里选（「产出」分段 + 随选中项换字的说明，切到重命名时收起），面板不提供临时切换。类型与正文同路到 agent（`loadOptimizerPreset` → `optimizerTurnParameters` → `runTurn(outputKind:)`）；正文清空即内置预设，恒按提示词。分析类换一套框架（`_buildAnalysisSystemPrompt`）：用户消息是请求本身、完整结果写在正文、`submit_prompt` 降为可选、`ask_user` 放宽到范围不清时；**提示词类的框架由逐字副本的测试钉住**（`optimizer_output_kind_test.dart`）。分析轮里收尾的正文标 `LLMMessage.deliverable`（与 `truncated` 同样只在为真时进 JSON，恢复的会话仍认得；最后一轮的状态汇报、紧跟 `submit_prompt` 的那句、知识库会话都不标），界面只给它一行「复制」——不做卡片、版本、应用。分析轮里看完图的空回复不再算合法收尾。界面上只有少数派说话：分析类预设在库列表、选择器行、空对话磁贴上带中性标记 `AppNeutralMarker`（不跟种子色），预设卡里两种类型都有一行只读「产出」；载入分析类预设时空对话换标题 / 副标题 / 占位并给三条点名参考图编号的问法。顺带：模型不接受图片而会话带了参考图时，对话里落一张 warning 卡（原先只写任务日志），同模型同张数只说一次；助手面板的「保存」改为整行回写（原先手列字段，会把新列冲回默认）；模板编辑框的「模板用途」分段铺满整行（英文 390 宽原本溢出 95px）。 | `models/prompt.dart`、`assistant_system_prompts.dart`、`prompt_optimizer_agent.dart`（`_lastBatchSubmittedPrompt`、`_noteImagesNotOffered`）、`workbench_ui_state.dart`；`architecture/assistant-context.md` 记了 `deliverable`；方案全文 `git show 2cf3e8b:docs/plans/2026-09-preset-output-kind.md` |
| `2026-09-keyboard-shortcuts.md`（十一片 + 逐片 review，分支 `claude/workbench-file-manager-shortcuts-1e22c4`；设计稿 Claude Design `00f 键盘快捷键`） | 第一期键盘快捷键：应用级 + 工作台 + 文件浏览器。三层模型（L0 应用 / L1 屏幕 / L2 焦点区，认领从下往上）、一张注册表、两屏的文件操作同键同义。修掉两个开工前验证过的缺陷：点过目录树之后 `Delete`/`F2` 被文件夹永久抢走且点回网格也要不回来（选区类键从 L1 下放 L2，两屏各划焦点区，活动区画得出来）；改名途中按 `⌘F` 会提交半截名字（L1 让位闸门提到最前，闸门之上无例外）。前提是先把删除归一——工作台此前在 macOS/Linux 上是 `File.delete()` 永久删除，浏览器是废纸篓服务，同一批文件两种下场。新增 `⌘/` 面板、`⌘,`、`⌘\`/`⇧⌘\` 两栏开关（两屏都补了鼠标能点的回路）、`⌘⌥1…5` 工具直达、`⇧⌘C`/`⌥⌘R`/`⌘O`/`⇧⌘N`、画廊的 `Shift+点击` 区间选择；菜单 trailing 与设置页「键盘快捷键」一类全部从注册表取，不再有字面量。 | [`../architecture/keyboard-shortcuts.md`](../architecture/keyboard-shortcuts.md)（三条纪律 + 「会静默失效的几处」：屏级 handler 必须是 `FocusScope`、精确修饰键的代价、活动区认领按身份不按名字、面板读活动区的时机）；代码 `core/app_shortcuts.dart`、`widgets/ui/{focus_pane,app_key_label}.dart`、`widgets/shell/shortcut_{panel,labels}.dart`、`widgets/files/file_delete_dialog.dart`（从 `screens/browser/` 下沉，工作台才引得到）；测试 `app_shortcuts_test` · `shortcut_labels_test` · `screenshots/{browser,workbench}_shortcut_scope_test` · `screenshots/shortcut_panel_test` · `screenshots/workbench_delete_scope_test`。方案原文 `git show 4dba9b8:docs/plans/2026-09-keyboard-shortcuts.md`（§5 的裁定 D1–D8 与理由、§10 的坑）。第二、三期的登记（网格方向键与无障碍、编辑器 `⌘Z`、其余屏幕的屏级键、iPad 外接键盘、自定义键位、真剪贴板搬文件）并入下面「还欠的」 |
| `2026-09-architecture-audit.md`（无 A1–A6、A8 正文——做完一条删一条；A7 与基线：`git show 65c9190e:docs/plans/2026-09-architecture-audit.md`，八条齐全的初版：`git show 6521e52d:…`） | 对照 Flutter 架构手册在 `73aaa68` 上做的全仓审计，八条（A1–A8）全部做完。**A1（构造函数注入）已做**，分支 `refactor/state-di`：`DatabaseService.forDatabase` 是新的注入口（`_database` 从 static 改为实例字段，门面自己持有六个仓储），十个状态类 / 服务 / 仓储收可选的具名参数，`AppState` 把自己的那一个往下发给每个子状态与任务队列；测试侧新增 [`test/support/in_memory_database.dart`](../../test/support/in_memory_database.dart)，八个仓储现在收同一样东西（`db:`），三个文件（`llm_config_resolver` · `file_staging_state` · `cookie_retention`）已改成注入式并**不再需要** `private_data_dir.dart`（从 45 降到 42，余下可照此迁），两个助手仓储的 `dbProvider:` 一并并入同一个口子。**A2（用量与任务两个仓储传裸 map）已做**，分支 `refactor/usage-task-models`：新增 [`lib/models/token_usage.dart`](../../lib/models/token_usage.dart)（`TokenUsage` + `UsageBilling` 三态 + `UsageSpecBilling` / `UsageSpecSnapshot`，`output_spec` 的 JSON 在模型里解掉）与 [`usage_checkpoint.dart`](../../lib/models/usage_checkpoint.dart)；`token_usage` 的列名退回数据层（模型的 `toMap/fromMap` 与仓储的 WHERE），`screens/metrics/` 里一个都不剩，`usage_stats.dart` 里那组自由函数（`usageRowCostParts` / `calculateRowCost` / `usageRowSpec` / `usageRowUnmatched` / `usageRowSpecLabel`）变成 `TokenUsage` 上的 `costParts` / `cost` / `unmatched` / `specLabel`；视频结算从「按列名传 map」改成 `UsageRepository.updateSpecBilling(taskId, UsageSpecBilling)`；`TaskRepository` 收发 `TaskItem`，队列的历史改名走 `TaskItem.withModelId`。整库备份/导入按约定**仍走 map**。**A3（门面把模型绕着 map 转一圈）已做**，分支 `refactor/facade-takes-models`：`DatabaseService` 与 `AppState` 上十二个 add/update 方法直接收 `Prompt` / `SystemPrompt` / `PromptTag` / `LLMModel` / `LLMChannel` / `PricingGroup`，门面里的 `fromMap` 全删（`database_service.dart` 的 `Map<String, dynamic>` 42 → 30，剩下的只有备份/导入那一族与两个本来就返回裸行的读取）；工作台存回模板走新加的 `SystemPrompt.withContent`，计费组草稿 `toData()` → `toGroup()`。类型化当场翻出 map 一直藏着的三件事：测试里四处早已无列可写的 `'type'` 键；**编辑模型会把 `sort_order` 清零并抹掉 ETA 统计**、**编辑内置标签会抹掉 `is_system`**（表单没有的列经 `fromMap` 落回默认值再整行写回）——后两条已修，钉在 [`test/services/db/edit_keeps_unedited_columns_test.dart`](../../test/services/db/edit_keeps_unedited_columns_test.dart)。规矩：**有专属写入口的列，仓储的整行 update 不写它**——`ModelRepository.updateModel` 剥掉 `sort_order`（归 `updateModelOrder`）与 ETA 三列（归 `updateModelEstimation`），`PromptRepository` 的三个 update（提示词 / 预设 / 标签）同样剥掉 `sort_order`（归三个 `update…Order`），和 `LLMChannel.toMap` / `PricingGroup.toMap` 不含 `sort_order` 是同一个道理；这样编辑器开着时落地的一次重排或一次 ETA 更新也不会被保存盖回去。**没收掉的一处**：工作台把改过的预设存回模板时，写回的标题 / 类型 / 输出类型（出词｜分析）/ markdown 开关 / 标签仍是它这一会话里缓存的那份，期间在提示词库里改过名、换过输出类型都会被盖回去（`main` 上就是这样，修法是存之前重读该行）。没有专属写入口的（`is_system`）由编辑器从打开的那一行带过来。**A4 已做**：`models/` 不再导入 Flutter——`FileCategory.color` / `BrowserFile.color`（零引用、裸 Material 颜色）删掉，`icon` 与两个 `imageProvider`（`BrowserFile`、`AppImage`）成了 [`lib/widgets/files/file_visuals.dart`](../../lib/widgets/files/file_visuals.dart) 里的扩展，调用点只多一行 import；`FileImage(File(path))` 原样搬走，缓存键没变。台账当时漏了 `icon` 的第三个调用方 `TransferThumb`（在 `widgets/files/`），所以落点是 `widgets/files/` 而不是台账写的 `screens/browser/widgets/`。`test/source_layout_test.dart` 新增一条「models import no Flutter」钉住。**A5 已做（第一档）**：`TaskQueueService.queue` 交出去的是不可改的快照，而且**每次通知都换一个新列表**，不只是增删时——`TaskItem` 可变，任务开始 / 结束 / 取消时列表里没有任何东西可比，只换增删的身份仍会让返回 `queue`（或它的切片）的 `select` 静默不重建；500ms 的进度估计走 `progressTick`，不经过这里，所以多出来的只是每次通知拷一份引用——队列长度是用户级的（启动时至多载入 `reloadLimit` = 200 条）。测试与截图 harness 原来直接往交出去的列表里 `add` 来播种，改走 `setQueueForTest`。钉在 [`test/state/state_list_identity_test.dart`](../../test/state/state_list_identity_test.dart)。**第二档（`TaskItem` 转不可变 + `copyWith`）按台账的判断没做**：它牵动 `task_executors.dart` 里所有就地写进度 / 日志的路径，收益与风险不成比例；`TaskRepository.saveTask` 同步快照 `toMap()` 的写法因此继续有效，别删。**A6 已做**：268 个测试文件按 `lib/` 的分层镜像分目录——`test/core/` `test/models/` `test/state/`、`test/services/<domain>/` `test/widgets/<domain>/` `test/screens/<domain>/`（domain 与对应 `lib/` 子目录同名），另加 `test/app/`（整应用 / 导航级，归给哪一个屏幕都不对）与 `test/architecture/`（读源码而非跑某个模块的全仓审计）；`test/support/`、`test/screenshots/` 不动。分类按测试实际验证的东西（导入与断言）来，不按文件名——`optimizer_*_test.dart` 里纯逻辑的一半留在 [`test/services/assistant/`](../../test/services/assistant)，挂了 `screens/workbench/widgets/prompt_optimizer_view.dart` 之类界面的另一半去了 [`test/screens/workbench/`](../../test/screens/workbench)。纯 `git mv` + 65 个文件的相对导入（`support/...`、`screenshots/...`）按新深度补 `../` 或 `../../`，零逻辑改动。`test/source_layout_test.dart` 留在根下（约定的唯一入口），新增第十条：`test/` 根下、以及 `test/services/` `test/widgets/` `test/screens/` 各自根下都不留散文件；`test/` 下每个目录要么在 `lib/` 里有同路径的目录（任意深度），要么在约定的四个之下（`app` `architecture` `support` `screenshots`）。CI 的分片用 `find test -name '*_test.dart'`，本来就递归，没动。`flutter test -x screenshots` 用例总数迁移前后一致，加这条规则后多一条。**A8 已做**：四个屏幕（文件浏览器、模型、提示词库、工作台右栏）不再从 `initState` / 拖拽回调里直接 `DatabaseService().getSetting/saveSetting` 存面板宽度，改问 `AppState.uiPrefs`——[`lib/services/system/ui_prefs.dart`](../../lib/services/system/ui_prefs.dart) 一个文件：`UiPanel` 枚举带着四个 `settings` 键（用户盘上已有这些行，改名等于静默丢布局，键串在 `lib/` 里只许出现在这一处，[`test/architecture/panel_width_keys_scan_test.dart`](../../test/architecture/panel_width_keys_scan_test.dart) 钉住），`UiPrefs({database})` 由 `AppState` 用发给各子状态的同一个库构造；夹取（min/max）是布局事实，留在屏幕里。`grep -rl database_service.dart lib/screens lib/widgets` 16 → 12，没到台账估的「8 上下」：余下 12 个里 `usage_controller` 本来就是注入式，`backup_error_text` 只用异常类型，其余是台账判定可接受的真数据操作（备份 / 还原 / 重置 / 导入 / 清用量、首启写渠道与模型）、三个提示词列表的拖拽重排、设置页两个分区读写自己的设置行，以及 `ai_rename_dialog`（读改名模板 + 三个 `last_ai_rename_*`）——除最后这三个偏好行（形状与面板宽度相同，但挪走也摘不掉那个 import，没动）之外，再往下收就要给它们建仓储 / VM，本条明确不做。**A1 的服务层尾巴一并收掉**：`KnowledgeBaseService({database})`（不传仍是全应用那一个实例，30 个调用点不动）、`PromptOptimizerAgent.runTurn(database:)`（会话行、保留条数设置、委派笔记三样一起走注入的库——笔记带 `session_id`，只通一半会把一个会话劈在两个库里）、`ContextBudget.resolveWindow(database:)`（唯一的调用方是下载器的 `WebScraperService.discoverImages`，`DownloaderState` 把库传进去）、`AiRenameAgent.applyProposals(database:)`，前两样与最后一样由任务队列把自己的 `_db` 传下去；`WorkbenchUIState.requestKbDistill` 顺手把手里的仓储交给 `stageKbDistillRequest`。**没收的**：`services/files/` 里六处 `ImageLayerRepository()`（删除 / 移动 / 改名时带着图层行走，和 `ai_rename_agent` 同一形状）、`llm_service.dart` / `llm_usage_recording.dart` 两处挡在 `usage…Override` 测试缝后面的 `DatabaseService()`、`LLMService` 自己那个不带库的 `LLMConfigResolver()`（一轮助手对话里解析模型 / 渠道仍读单例，LLM 侧没有合上）、以及从界面直接调、手里没有库的 `applyStagedKbEdit`。`AppState` 是写死的单例，`uiPrefs` 的接线没法单测，靠初始化列表里那一行。**A7 已做**（workbench 过度集中，只切提示词助手这一刀）：先裁定了它**仍是工作台的一个页签**——`WorkbenchTab` 里的一档，四个文件还是 `workbench_screen.dart` 的 `part`、共用它的私有状态——所以落在 `lib/screens/workbench/assistant/` 而不是 `screens/assistant/`。原来散在三处的（`workbench_assistant/`、`widgets/optimizer/`、`widgets/optimizer_config/`）加上 `widgets/` 根下十个助手文件并进去，共 29 个；`result_feedback_dialog` 虽然从画廊的文件菜单打开，交出的 `ResultFeedback` 进的是助手会话，跟着助手走。`widgets/` 根下其余散文件收进 `video/`、`crop_resize/` 与新建的 `mask/`、`compare/`、`gallery/`、`config/`（图像与视频两块配置面板共用的三件，可独立 import；旁边的 `config_panel/` 是图像面板自己的两个 `part`，不是一回事）；根下只留两个确实跨域的：`canvas_overlays`（蒙版 + 裁剪）、`workbench_glass_toolbar`（画廊 / 布局 / 屏幕）。十四个助手测试跟到 `test/screens/workbench/assistant/`。纯移动：62 个文件 `git mv`，Dart 文件里变的只有 import / part 行，测试数不变，截图 harness 全过。`metadata_inspector` 名字像画廊的，实为对比视图的右栏，进 `compare/`。留给以后的：`result_tree_item` 是侧栏结果树，和根下的 `directory_tree_item` / `folder_tree_row` 是一家，哪天建 `sidebar/` 该跟过去；`test/screens/workbench/` 里非助手的测试（裁剪 / 选择条 / 视频 / 图层 / 尺寸）没有跟着建更深的镜像目录。没动的：workbench 根下十个文件、`preview/` `layers/` `size_picker/` `config_panel/`，以及图像 / 视频工作台、蒙版 / 裁剪、对比视图之间的切分——台账只要求这一刀。`feature_plan/prompt_assistant_implementation.md` 是历史方案，里面的旧路径没改。 | 各条点到的文件与测试；`AGENTS.md` 的 *Layering* / *State and data* 两节；判定**不做**的手册条目在下面「架构审计判定不做的」。 |
| `2026-09-input-image-billing.md`（设计稿 `D2c 计费组-输入图计费`，`git show 0989998:docs/plans/2026-09-input-image-billing.md`，七片 + 六轮独立 review） | 按规格计费组补上「输入图」一侧：xAI grok-imagine-image-2.0（$0.01/张）与 Seedream 5.0 pro（0.02 元/张、首张免费）按张收参考图的钱，应用原先一分没记。计费组两个标量（单价 + 每次请求的免费张数），只有单位为「张」的组收；张数取协议**实际放进请求体**的条数（七个协议发布 `input_image_count`，方舟 5.0 pro 的 `usage.input_images` 优先，每个图片块也带）；v48：`fee_groups.input_unit_price / input_free_units`，`token_usage.input_images / input_units / input_unit_price`；视频结算只改写输出四列；编辑器「输入图」一行、摘要与列表标签、用量页规格列「2K · 输入 3 张」与展开处的输入 / 输出分列；`AppDropdown` 的 trailing 限宽 | `services/billing/spec_billing.dart`（`SpecUsage.price` 的输入一侧，判据在此）、`models/token_usage.dart`（`UsageSpecBilling` 的输入三列、`toOutputMap`）、`protocols/protocol.dart`（`capReferenceImages` / `sentInputImages`）、`output_spec.dart`（`inputImageCountKey`）；不变量在 `architecture/llm-three-layer.md`，定价与 `usage.input_images` 实测在 `api/usage.md` §5、`api/volcengine-ark.md` §4；与稿的出入回写在 `D2c` 稿末与下面「还欠的」 |
| `2026-09-xai-quality.md`（设计稿 `A1f 参数栏-xAI 质量档`，`git show 8d5a5cc:docs/plans/2026-09-xai-quality.md`，六片 + 四轮独立 review） | 给 `grok-imagine-image-2.0` 补质量控件与 1.5K 档：输出按分辨率 × 质量六格标价，应用原先只发分辨率、上游按 Medium 计，档位表写 `1K · low` 命不中。能力表分两张（`_xaiImage` 比例 → 质量 low \| medium（默认 medium）→ 尺寸 1k \| 1.5k \| 2k；`_xaiImageLegacy` 按 id 尾巴给初代，平价、拒 1.5k）；协议发 `quality`、尺寸过共用的 `optionsWithCheckedSize`；计费一行不改（`OutputSpec` 早读 `quality`，`1.5K` 档 Seedream 已铺）；`AppSegmentedControl` expand 轨道的水平内边距降为 4（半栏里英文 Medium 被截）。参数名、枚举与六格实测在 `api/usage.md` §5 | `llm/model_capability_tables.dart`（两张表）、`llm/model_capabilities.dart`（`forModel` 的尾巴分流）、`protocols/xai_images_protocol.dart`、`widgets/ui/app_segmented_control.dart` |
| `2026-09-xai-reported-cost.md`（设计稿 `D2d 用量-上游报价`，`git show e3941d9:docs/plans/2026-09-xai-reported-cost.md`，七片 + 六轮独立 review） | 直接读 xAI 回报的实扣金额：协议把 `usage.cost_in_usd_ticks`（1 tick = $10⁻¹⁰，含输入图）翻成中性键 `reported_cost_usd`，记账落 `token_usage.reported_cost`（v49，NULL = 没报），**压过三种计费模式的全部算式**；档位表快照照写在同一行（`snapshotCost`），用量页明细首对「上游报价 \| 档位估算」、表算值退为 outline、分组 tooltip 一行、报价行不计「档位表未覆盖」；费用格不带标记（D2d 裁决）。中转协议不翻。顺带补测 `n:2`：输入图按请求收一次 | `llm/output_spec.dart`（键与换算）、`protocols/xai_images_protocol.dart`、`models/token_usage.dart`（`costParts.reported` / `snapshotCost`）、`db/database_migrations.dart`（v49）、`screens/metrics/widgets/usage_list.dart` |
| `2026-09-input-images-all-modes.md`（设计稿 `D2e 计费组-输入图全模式`，`git show a7e4c8a:docs/plans/2026-09-input-images-all-modes.md`，七片 + 6 轮独立 review） | 输入图费不再只对单位为「张」的组：规格模式三种单位与**按次**都收（`PricingGroup.chargesInputImages` 不看单位，按 token 仍不收）；按次行只写输入三列（`SpecUsage.inputsOnly`），`costParts.request` 带 `spec.inputCost`。五个视频协议的 `submit` 返回 `VideoSubmission{requestId, inputImages}`（组完请求体之后数），票据带张数，提交行 metadata 有 `input_image_count`。xAI 视频终态轮询读 `video.duration`（秒数结算）与 `usage.cost_in_usd_ticks`（`videoDoneEnvelope(reportedCost:)`），`settleVideoUsage` 拆成两段独立尽力而为，报价经新的 `UsageRepository.updateReportedCost` **只写 `reported_cost` 一列**。编辑器输入图行抽成 `SpecInputImagesBlock`：规格模式三种单位常在（按秒 / 按条副题「首帧 / 尾帧 / 参考图」），按次模式放在提示句下；摘要 / 卡片 / 用量页按次行分输入 / 输出。付费实测：xAI `grok-imagine-video-1.5` 首帧 / 参考图 $0.01/张、线性，报价只在终态回包。**升级注意**：4.27 之前在按张下填过、后来切到按秒 / 按条 / 按次而「停放」的输入图单价，4.28 起开始生效（不做迁移，review ④） | `services/billing/spec_billing.dart`（`chargedInputImages` / `inputsOnly`）、`protocols/protocol.dart`（`VideoSubmission`、`videoDoneEnvelope`）、`protocols/xai_videos_protocol.dart`、`llm/llm_service.dart`（`requestInputBilling`、`settleVideoUsage`）、`db/repositories/usage_repository.dart`、`widgets/models/spec_rate_table.dart`；不变量在 `architecture/llm-three-layer.md`「视频的输入图与终态报价」，实测在 `api/usage.md` §5；出入见下面「还欠的」 |
| `2026-09-code-structure-audit.md`（六片 + 四轮 review，分支 `chore/code-structure-audit`） | 对照 Flutter / Effective Dart 审分包、组织与风格，能断言的都钉进闸门。**分包**：`widgets/` 里只被一个屏幕（沿 `widgets/` 向上传递）用到的 14 个文件归位到该屏幕（`screens/models/widgets/` 的渠道编辑 / 向导 / 发现 / 头像 / 线路表 / 探测卡，`screens/workbench/widgets/config/` 的 `prompt_library_sheet` / `prompt_history_sheet`，`workbench/widgets/gallery/permission_placeholder`，`screens/batch/task_log_dialog`），`widgets/placeholders/` 随之消失；`source_layout_test` 新增一条断言钉住（设计系统除外，`main.dart` 算外壳）。重复的 `modelKindIcon` 合一（「还欠的」旧条目销掉）。**风格**：全仓第一次 `dart format`（`formatter: page_width: 100`，与 flutter/flutter 的 `analysis_options_common.yaml` 相同；720 个文件，纯格式提交记在 `.git-blame-ignore-revs`），CI 加格式闸门，AGENTS.md 闸门变三道；新开 `directives_ordering` `prefer_relative_imports` `unnecessary_lambdas` `prefer_final_in_for_each` `avoid_multiple_declarations_per_line` `prefer_const_*` `use_colored_box` `use_decorated_box` `unawaited_futures` `avoid_void_async` 并清掉存量——`unawaited_futures` 50 处全是有意不等，没有漏写的 `await`。**踩到的坑**：`use_decorated_box` 对带边框的 `Container` 不等价（`Container` 按边框宽度让出内缩），`dart fix` 照换不误，渠道向导的线路列表因此错位 1px，补 `Padding` 与位置用例、规则旁写了注释。**判定不做**：`omit_local_variable_types`（它的修复丢掉声明类型给初始化式的上下文，24 个编译错误，其余会静默变类型；框架自己走 `always_specify_types`）、行宽 80、`public_member_api_docs` 等非推荐集规则。去掉未用的 `cupertino_icons`；`sqflite` / `video_player_win` 无 import 但是插件实现，理由写在 `pubspec.yaml` | `analysis_options.yaml`（每条规则旁的理由）、`test/source_layout_test.dart`、AGENTS.md 的 *Key Commands* 与 *Layering*。执行清单原文与四轮 review 的记录：`git show 6976e9c:docs/plans/2026-09-code-structure-audit.md` |
| 界面层的数据访问改走 state / service（2026-09-25，分支 `fix/ui-data-access-via-state`，四片 + 逐片 review + 整体 review；设计文档在 `.claude/tasks/ui-data-access-via-state/`，不入库） | 对照 Flutter 架构手册审出的唯一实质偏差：14 个界面文件自己 `DatabaseService()` / `XxxRepository()` 读写。现在界面只从 state 缓存字段、state 方法、注入了数据库的屏幕控制器（`UsageController`）或 service（`FileRenameService`）拿数据；`AppState.restoreBackup` / `resetAllSettings` 是「恢复后刷新哪些 state」唯一的一份。顺手修了两个不同步的 bug：向导新建的渠道 / 模型要重启才可见；向导导入备份后图库与浏览器的设置不刷新 | AGENTS.md「Take the database, don't fetch it」的界面层一句；`test/architecture/ui_database_access_scan_test.dart` 钉住。欠的见下面「界面层的数据访问」 |

三份审计报告（`code-review-report-20260613.md` v2.3.0、`api-standards-audit.md`
基线 `d03047e`、`2026-08-ai-capability-review.md` 基线 `6a4920d`）都是带完整
`file:line` 的快照，三层重构与液态玻璃翻新之后每一个行号都已失效。前两份自己就
带着「⚠️ 历史文档」抬头。要重新体检跑一次 `/code-review` 或 `/security-review`，
不要照着旧快照改。

## 架构审计判定不做的（2026-09，不要重复立项）

对照 Flutter 架构手册审计时明确判定不做的手册条目。理由不随代码走，所以留在这里。

| 手册条目 | 为什么不做 |
|---|---|
| `freezed` / `built_value` 生成模型 | 手写模型已经不可变、`==`/`hashCode` 齐全。引入 `build_runner` 要给 CI 和每次改模型都加一道生成步骤，换来的是已经有的东西 |
| 声明式路由（`go_router`） | 全仓 `Navigator.push` 只有 6 处，导航是外壳 + 索引式目的地（`widgets/shell/app_destinations.dart`）。桌面工具这样是对的，换路由器等于为深链接重写外壳，而没有深链接的需求 |
| 拆 `llm_dispatcher.dart` | [`../architecture/llm-three-layer.md`](../architecture/llm-three-layer.md) 写明了它是**故意**做成唯一一张路由表；拆开就退回「分支到处散」的老问题。大文件拆分那一轮（`git show 59e392c:docs/plans/2026-09-large-file-split.md`）已经把它排除过一次 |
| 引入 `get_it` 之类的容器 | A1 做的是构造函数注入；要的就是它，不是再加一套查找规则 |
| 每个功能一套 ViewModel | 状态层是一组 `ChangeNotifier`，各自按屏幕/领域切，`app_state.dart` 里的注释记录了「子状态各自当 provider」这个决定的由来（合并广播导致全 app 重建的回归）。手册的 per-feature VM 在这里只会把同一件事再切一刀 |

## 还欠的（2026-09-12 对照 main 逐条复核过；2026-09-16 欠账清扫后更新）

### 界面层的数据访问（2026-09-25）

| 条 | 为什么没做 |
|---|---|
| 界面直接调用的其他有副作用的 service：`ChannelProbeService`、`ModelDiscoveryService`、`WebScraperService`、`KnowledgeBaseService`、`ImageMetadataService`、`ImageProcessingService`、`FilePermissionService`、`GpuInfoService` | 它们不碰数据库，扫描规则管不到；数量多，是另一种形状的问题（网络 / 文件 / 平台调用从 View 发起），要先定「屏幕控制器还是 state」再一起收 |
| `ImageLayerRepository.layeredPaths` 是进程级静态 `ValueNotifier` | 界面只读它、不构造 repository，不违反规则。挪进 `GalleryState` 要同时改 `services` 下 6 处 `ImageLayerRepository()` 和 `DatabaseService` 开库时的 `loadPaths()`，单开一轮 |
| 用量表：清模型数据的对话框开着时把窗口拖过手机断点（或旋转手机），删除落在数据库上，但重载的是旧形态视图的 `UsageController`，屏上列表要到下次重载才更新 | 桌面 / 手机两个视图各自持有 controller 是有意的（见 `usage_controller.dart` 头注释）；要么让两个视图共用一个，要么把清除挂到屏幕一级。main 上同一路径连对话框都关不上，本轮修到「能关、能删」为止 |
| `AppState` 在测试里跑内存库（`AppState.forDatabase`） | `AppState._internal` 往 `LLMService` 单例注册全局日志监听且不注销，多建实例就泄漏；先得把那个监听改成可注销的。经过 `AppState` 的界面测试继续用 `usePrivateDataDir` + `useRealAsyncAppState` |


### 键盘快捷键（`00f`，2026-09-20，第二 / 三期登记）

| 条 | 为什么没做 |
|---|---|
| 网格的方向键 / Tab 导航与无障碍焦点顺序 | 要先定「网格的逻辑顺序是什么」（分组视图下跨组怎么走），且该与读屏一起做。本轮只建了 pane 级焦点——它是方向键导航的地基（每张卡一个 `FocusNode` 是刻意没做的） |
| 编辑器的 `⌘Z` / `⇧⌘Z`（蒙版、绘制、裁剪、图层画布） | 撤销栈今天只有「撤一步」的按钮，要先有真正的栈 |
| 任务队列 / 下载器 / 提示词库 / 模型页的屏幕级键 | [快捷键注册表](../../lib/core/app_shortcuts.dart)的 `ShortcutScreen` 已覆盖文件浏览器、工作台和工作流，左列四个页面仍待扩展。 |
| iPad 外接键盘 | 移动平台一律不注册（D7）。外接键盘要单独想「没有 `⌘` 修饰键的物理键盘」 |
| 自定义键位 | 注册表已为它留了形状（设置页底部那行占位），但要先有冲突检测与持久化 |
| 真剪贴板搬文件（`⌘C`/`⌘X`/`⌘V`） | 浏览器已有「暂存 + 传输」这条完整的路，剪贴板是第二条；两条并存要先裁定它们的关系（暂存栏是不是剪贴板的 UI？跨应用粘贴算不算？）。本轮 `⇧⌘C` 只复制文件名 |
| 工作台的树没有焦点区节点 | 它的行本来就可获焦（点一行就把键盘从画廊拿走，这正是需要的安全性质），所以没有单独建 pane；但点树的**空白处**不会移交焦点 |
| `⌥` 在截图里是豆腐块 | harness 的字体是 Noto Sans SC，有 `⌘`/`⇧` 而无 `⌥`；应用用的系统字体三个都有。要让截图也对，得给 harness 补一个带这些字形的字体 |

### 提示词编辑器 · 放大态（A1d，2026-09-20）

放大框从「标题条 + 原样嵌进去的小编辑器」改成自己的布局：一层头、限宽无框正文、状态脚，外加分栏视图
（`lib/widgets/ui/markdown_editor_large.dart`，`markdown_editor.dart` 的 `part`；`test/widgets/ui/markdown_editor_large_test.dart`、
截图 `test/screenshots/large_editor_shots_test.dart`）。与稿的出入：

| 条 | 为什么没做 |
|---|---|
| ⌘/Ctrl+Enter、⌘/Ctrl+Shift+P 没有进 `core/app_shortcuts.dart` | 稿那边已补（`00f` 规格汇总「设置页「键盘」一节」下有这一行），注册表也随键盘快捷键第一期（#322）落了地——没进表是因为这两个键是放大框自己的 `CallbackShortcuts`，只在对话框打开时生效，既不是 L1 也不是 L2；要进表得先给注册表一个「对话框级」的层，那是第二期的事。于是它们今天也不出现在 `⌘/` 面板与设置页里 |

第一轮欠的另外四条已清（2026-09-20，#323）：Markdown 关掉即停语法高亮（`MarkdownTextEditingController.highlight`，由编辑器随开关同步；
公开的 setter 会通知，编辑器在 `initState` / `didUpdateWidget` 里走不通知的库内入口）；视图分段各段等宽、下限 56（手机 64），
长标签撑宽而不截断；手机 ⋮ 菜单换成 `AppGlassMenu`；小编辑器头部的勾选框换成 `AppSwitch`，
「开关在左、分段与放大贴右」作为裁定写进了 `A1d` 规格末尾，取代 `A1·1a` 的排布。

### Markdown 渲染 · 层级（A1e，2026-09-21）

五处各配半张样式表的 `MarkdownBody` 收进一个原语 `AppMarkdown`（`lib/widgets/ui/app_markdown.dart`，数值在
`core/design_tokens.dart` 的 `AppMarkdownMetrics`；`test/widgets/ui/app_markdown_test.dart`；样张 `component_gallery_test.dart` 的
`markdown_<种子>_<明暗>.png`）。执行清单：`git show 8aad2e6:docs/plans/2026-09-app-markdown.md`。

**为什么不是一张 `MarkdownStyleSheet`**：`flutter_markdown_plus` 只有一个 `blockSpacing`，标题、段落、列表项之间全用它，
拧不出「标题离上文远、贴自己的正文」。`AppMarkdown` 自己解析、自己排块，只把一段行内文字（段落、标题、表格单元）交给库。
要加元素时顺着这条线走，不要回去调样式表。

与稿的出入：

| 条 | 为什么 |
|---|---|
| 表格不横向滚动：等宽列铺满限宽、单元格折行 | 「窄则铺满、宽则自己横滚」要一个 `LayoutBuilder`，而工作台配置栏用 `IntrinsicHeight` 问小编辑器要高度，预览里出现一张表就会抛。有测试钉住「全部元素放进 `IntrinsicHeight` 不抛」——**这个文件里不要出现 `LayoutBuilder`** |
| 行内代码没有圆角与内距 | 库把一段行内文字合成一个 `RichText`，行内代码只能是 `TextStyle.backgroundColor`；换成 widget 会把段落劈成两个 `RichText`，断行就乱了 |
| 链接里的粗体 / 斜体不保留 | `a` 的 builder 以 `textContent` 重建一个无 recognizer 的 span；库自带的路径必带 recognizer，于是必带手形光标 |
| 引用 / 代码块 / 表格 / 图片占位的圆角是 6 不是 8 | 8 不在 4·6·10·16 的梯子上 |
| 助手回复的选区从逐块 `SelectableText` 变成整段 `SelectionArea` | `selectable` 只有一种实现；顺带可以跨块选 |

### 任务预设 · 产出类型（A3e，2026-09-20）

| 条 | 为什么没做 |
|---|---|
| 分析框架的措辞没有在真实模型上验证 | 只能靠真跑：一条识别预设 + 两张参考图，强模型与本地小模型各跑「识别参考图 1」「结合图 1、2 描述…」「补充以下信息…」三句。测试只钉住了框架里有什么、没有什么 |
| 「看不到图片」卡不写模型名，出口是「打开模型设置」 | 稿 5f 写的是模型名 + 「换一个模型」。对话视图手里没有模型表；模型字段是 `ChatModelSelector`，没有从外面打开它的口，而图片输入能力本身就在模型设置里 |
| 「看不到图片」卡不进 history | 与切换分隔线同一取舍：恢复的会话里不重现，下一轮再说一次 |
| `AppNeutralMarker` 与 `OptimizerTagBadge` 没有合并 | 整体 review 指出两者形状相近、内边距不同；后者在 screens 层，合并要先把它下沉成设计系统原语 |
| 截图 harness 只加了一帧 | `assistant_analysis`（结果 + 复制行 + 同会话的提示词卡）与画廊里的标记标本；编辑框的产出分段、分析类空对话、看不到图的卡只有 widget 测试 |

「本版导出的提示词 JSON 旧版导不进」已清（2026-09-21）。两头各修一处：

- **导出**：`SystemPrompt.toExportMap()`，`output_kind` 为默认值时不写这个键。`PresetOutputKind.parse`
  本来就把缺失读成 `prompt`，所以是零信息损失；于是一个没有分析类预设的库，4.20.0 之前的构建照样导得进。
  有分析类预设的仍然写——去掉它会导进去但悄悄换掉预设的行为，比读不进更糟。`toMap` 不动：它同时是入库的
  写路径，改类型时要写得回去。
- **两个写出方合并成一个** `promptLibraryExport`（`models/prompt.dart`）。提示词库文件（`exportPrompts`）
  与整库备份（`getPromptDataRaw`）原本各自拼这三张表的行，`toExportMap` 加进来时**只教会了其中一个**——
  备份那一头漏了，而备份文件同样能从提示词库的「导入」进来（那条路不看 `export_type`，也没有 schema 闸，
  `_validateBackup` 只守 设置 → 恢复）。现在两边都只是这个函数，后者再加两个键，没有各自的份可漏。
  这一条是 review 第二轮找出来的：第一版只修到一半。
- **导入**：`importPromptDataInto` 把每一行先滤成这个库真有的列再 `insert`（`_knownColumnsOnly`）。
  治的是以后：prompts-only 文件没有 `schema_version`（整库备份有，`_validateBackup` 直接拒），新版加一列，
  旧版的 `insert` 就在那一个键上失败，而失败发生在事务里——标签和用户提示词跟着一起回滚。现在只丢那一个键。

**仍然做不到的**，两条，冲着不同的构建去：

- **4.19.x 及更早**没有 `output_kind` 这个列（v47 落在 `98fd6d3`，那时 pubspec 还写着 4.19.1，头一个带它的发布
  是 4.20.0），所以**带分析类预设**的文件它们还是读不进，整库回滚。这条治不了：那些构建已经发出去了，而
  去掉这个键会让预设悄悄换一种行为。没有分析类预设的库现在导得进了，这是导出那一头救回来的部分。
- **4.20.0–4.22.0** 有这个列，今天的文件它们读得好好的；缺的是**滤列**。所以下一个新列对它们仍然是整库归零，
  滤列的好处要从本版之后的发布才开始兑现。

测试在 `backup_restore_test.dart` 的「prompt library import / export」两组。

### 提示词助手 · 模式重组（A3d，2026-09-20）

| 条 | 为什么没做 |
|---|---|
| 知识库未配置时输入框未禁用 | 稿 4d 写的是禁用；现状是发送时拦截并提示（原有行为），空状态示例也仍可点 |
| 未配置状态卡仍是单按钮 | 稿上是「选择文件夹… / 初始化起步文档」两个；现有 `_handleScaffoldKb` 一个流程里先问文件夹再初始化 |
| 预设卡展开态按面板 State 记 | 稿上是「按会话」；换会话不会自动折回 |
| 恢复的会话不重现「已切到维护 / 出词」分隔线 | 它不进 history（界面事实，不是对模型说的话），与 `kbEdit` 卡恢复成 chip 同一取舍 |
| 截图 harness 没有新 seed | 知识库两种空状态、切换分隔线、内置预设态只有 widget 测试，没有整屏截图 |

### 模型能力审查修复（2026-09-19）

| 条 | 为什么没做 / 要验什么 |
|---|---|
| Anthropic 4.7+ 拒收 `thinking.type: enabled` 的原文 | 方言翻转规则仍是「报文提到 effort 就不翻」。若官方拒收原文顺带建议 `output_config.effort`，翻转永远不会发生。手上没有 Anthropic key，未取到原文 |
| 视频上游时长字段 | 百炼 `usage.duration`、MiniMax `usage.output_seconds` 均为【文档】口径；Veo 的轮询不报时长（xAI 自 4.28.0 起读 `video.duration`）；Sora 已下线 |
| GLM `network_error` 结束原因 | 没有实测样本，未归类（仍按正常结束） |
| 「继续原任务」入口 | 用现有菜单项与按钮样式直接落地，未出设计稿；对上游已终态失败的任务也会显示（重跑轮询会再报一次失败，不计费） |
| l10n `videoResolution` / `videoAspectRatio` | Veo 固定控件删除后已无引用，四语未删 |

### 输入图计费（D2c，2026-09-21）

| 条 | 为什么没做 / 要验什么 |
|---|---|
| 聊天面的输入图张数 | 只有七个 images 协议（含 Midjourney）发布 `input_image_count`。中转站把按张收输入费的模型挂在聊天面（① 出图）上、又配了按规格计费组时，输入费静默记 0。没有真实用例，未做 |
| ~~视频的输入图~~ | 已做（`git show a7e4c8a:docs/plans/2026-09-input-images-all-modes.md`，v4.28.0，设计稿 `D2e`）：xAI `grok-imagine-video-1.5` 实测首帧 / 参考图 $0.01/张后两处一起开——五个视频协议报张数、判据不看单位、按次也收；xAI 视频终态的秒数与报价一并结算。剩的：720p / 1080p 是否加价未测（下表「输入图 4」）；其它视频面不报钱。Sora 与初代 `grok-imagine-video` 已下线（2026-09-22），它们的两条待办（Sora 终态 `seconds` 回显、初代是否收参考图）销掉 |
| 按 token 模式的图像输入单价 | GPT-Image-2 图像输入 $8/M、文本 $5/M，计费组只有一个输入价；`input_tokens_details.image_tokens` 已在回包里。差额很小，未立项 |
| 计费组币种 | 应用一律显示 `$`，Seedream 以人民币标价，用户只能自己换算后填。已有问题，这一轮没碰 |
| ~~xAI 的 `cost_in_usd_ticks`~~ | 已做（`git show e3941d9:docs/plans/2026-09-xai-reported-cost.md`，v4.27.0）：xAI images 协议发布 `reported_cost_usd`，落 `token_usage.reported_cost`（v49），压过三种模式；用量页按 `D2d` 显示「上游报价 \| 档位估算」。剩的：中转协议不翻这个键（中转有自己的价）；把 xAI vendor 指到原样转发 `usage` 的中转时报的是 xAI 收中转的价，不加开关；别家（方舟、OpenAI）不报钱 |
| ~~xAI 的质量参数~~ | 已做（`git show 8d5a5cc:docs/plans/2026-09-xai-quality.md`，v4.26.0）：2.0 发 `quality`（low / medium，默认 medium）与 `1.5k`；初代分到自己的表。剩一条：`auto` 由模型定档、不给；**250 最小面板宽下英文 Medium 仍会省略**（半栏 43px 对 46px），gpt-image-2 的四档轨道在同一宽度下同样——只在用户把栏拖到极限时出现，不做 |
| 明细展开处的版式 | 稿 22g 是六格三行；实现里「输入图」「输入金额」各占一整行——算式在平板半栏放不下（测试抓到 32px 溢出） |

### 火山方舟 · Seedream（2026-09-18）

| 条 | 为什么没做 / 要验什么 |
|---|---|
| Seedance 视频面 | 同一 vendor 的另一条 surface，本轮只做生图。套餐 key 打不到（全部 `404 UnsupportedModel`，§7.1），要按量 key 才能做 |
| 按量 base 的 `GET /api/v3/models` 与 4.5 / 4.0 实机 | 手上只有套餐 key：按量 base 是否有列表、4.x 的档位映射都未实测 |
| 中转站透传方舟 body 的实机 | 按路径同形推断（New API 的火山渠道），未拿中转 key 验证 |
| 拆图层「自动」的计费 | 2026-09-23 给 5.0 pro 加了分辨率「自动」（拆图层够到上游 `auto`）。生成模式的「自动」已靠回显的 `output_size` 按 2K 计价；拆图层的底图与各层尺寸各不相同，不发布尺寸，整组落到不写尺寸的 0.3 行。未知的是方舟怎么给 `auto` 出的图计价：原图若在 241–421 万像素之间（1.5K 与 2K 之外），是按 261 万分界线、还是按某个档位收，要对照账单；各层是否各按自己的像素计价也未知 |
| 链接全部下载失败时不记账 | 方舟已画已扣，协议却因「一张都没拿到」抛错，`LLMService` 的失败路径不写用量行。`billed_image_count` 只修了部分下载失败 |
| 审阅余项（2026-09-23） | `_seedream30` 的表在 `volcengine-ark.md` 里没有出处。拆图层比例控件与透明源图 alpha 验证已在 2026-10-03 生成参数模块一轮修复 |

### 输出上限（2026-09-16）

**需要真实 key 实测**（全部是「写错了不报错」的那类）：

| 条 | 要验什么 | 判据 |
|---|---|---|
| ① 新名 | 官方 OpenAI GPT-5.x 发 `max_completion_tokens` | 200 且 `completion_tokens ≤ cap` |
| ① 旧名 | DeepSeek / 百炼 compatible / MiniMax 发 `max_tokens`（文档都写「已弃用仍接受」） | 仍 200 则声明不动；否则把该 vendor 翻成 `maxCompletionTokens` |
| 本地栈 | Ollama 发 `max_tokens: 65536` 而 `num_ctx` 4096 | 预期静默截短；看编辑器的「≥ 上下文大小」提示够不够 |
| ④ 大 cap | 中转 `max_tokens: 65536` 非流式（refine / rename 路径） | 中转是否要求流式；助手路径已流式 |
| ③ 共用 | Gemini 2.5 指定 8192 + thinking 开 | `MAX_TOKENS` 出现率是否上升 |

**明确留作后续的**：

- 按节写入在「逐条确认关闭」时：第一条写入落盘后 `knowledgeStaleAt` 让该文件的读失效，第二条同文件的节写入被要求先重读——与整文件模式一样，是先读后写护栏的既有行为，没有为节模式放宽。
- 发现时只预填新行的上下文窗口；上限不预填（列表报的是模型最大值，存进去就会随每次请求发出）；已存在的模型不会因为重新「拉取模型」而补上窗口（存量行是用户的）。
- `KbSectionNotFound` 列出的标题包括模型没读过的页；页级读护栏只拦改写，不拦「看见标题名」。

### 大文件拆分（2026-09-16 欠账清扫之后）

- 已解决：第三轮 PR 3 补齐 `buildAnthropicHistory` 直接测试。
- 第二轮已将 `llm_dispatcher.dart` 的执行辅助逻辑移入 `dispatch/`，保留唯一路由表。
  其余 1000–1500 行的文件这一轮拆过一遍（十五个），行数与留下的部分记在欠账清扫那一行指向的执行文档「施工记录」里。

### 需要真实 key 才能定论（来自端点审计第 3 节）

跑完一条就把日期与端点写回 [`../api/`](../api/) 对应文件。

| 条 | 要验什么 | 怎么看 | 为什么静默 |
|---|---|---|---|
| #9 | wan2.7 收不收 `prompt_extend` | 发 `prompt_extend:false` | 可能被忽略 |
| 尺寸 1 | 初代 `qwen-image` / `-plus` / `-max` 只收五个固定尺寸（`1328*1328` 等） | 发一个自由 `宽*高`，看是否 400 | 会响；但若其实收自由尺寸，这几个模型的下拉就是白白收窄了 |
| 尺寸 2 | `wan2.7-image-pro` 改图收不收 `4K` | 带参考图发 `size:"4K"` | 会响（400），或静默降档出图而按 4K 计费 |
| 尺寸 3 | 计费档位按面积就近归档（`spec_billing.dart` `_tierOf`）与百炼实际计价是否一致 | 对照账单：1696×960 是否按 1K 计、1536×1536 按哪档 | **不响**：归错档只会记错钱 |
| 输入图 1 | Seedream 5.0 pro「首张免费」是否按每次请求 | 对照账单：两次各带 1 张参考图的请求，输入费是否为 0 | **不响**：应用按每次请求扣一次，若上游按账期只免一张，每次改图少记 0.02 元 |
| ~~输入图 2~~ | 一次请求出多张（xAI `n>1`）时输入图收一次还是乘张数 | **已测（2026-09-22）**：`n:2` + 1 张参考图 + low → 900 000 000 ticks = 2 × $0.04 + **1** × $0.01，按请求收一次（`api/usage.md` §5） | 应用的「每次请求收一次」是对的 |
| 输入图 3 | xAI 请求失败 / 被审核拦下时是否仍收输入费 | 对照账单（失败的回包里有没有 `cost_in_usd_ticks` 也值得看一眼） | **不响**：应用在一张图都没交付时不记输入费 |
| 输入图 4 | xAI 视频 720p / 1080p 是否在 $0.08/s 之外加价 | 各发一次 1 s 看终态 `cost_in_usd_ticks`（约 $0.1 一次） | **不响**：档位表按用户填的算，报价在终态才压过；不测只是提交时的估算不准 |
| 片 4 | 官方 ④ `adaptive` 是否真的开出思考 | 响应 `content` 有无非空 `thinking` block | **配置不合法时静默关闭** |
| 片 5 | `pause_turn` 续跑；MiniMax `end_turn` 停在结果块 | 第二次请求是否 200、模型是否接着写 | MiniMax 变体无任何字段说明 |
| 片 9 | DeepSeek 官方 `thinking:{type:disabled}` 是否关掉 | 响应 `reasoning_content` 是否为空 | 不报错 |
| 片 7 | 中转 chat 路由回包形状 | 同一请求跑两次 | 形状随渠道轮换 |

### LLM 审计轮（2026-09-14，#263–#269）

**需要真实 key 实测**（全部是「写错了不报错」的那类，判据写在右列）：

| 条 | 要验什么 | 判据 |
|---|---|---|
| ④ 收尾轮 | 助手/子代理最后一轮撤掉 `tools`，但历史里还有 `tool_use`/`tool_result` | 官方 ④ 是否 200；若 400，改为带工具发 `tool_choice:none` |
| ③ thinking | Gemini 3 发 `thinkingLevel` + `includeThoughts` 是否回 thought parts；2.5 的 budget 档位 | 控制台有无思考文本；3.1 Pro / 2.5 Pro 的「关闭」应 400 |
| 百炼 ① | qwen3-max 发 `enable_thinking:true` 是否回 `reasoning_content`；`enable_search` 是否真搜 | 前者看字段；后者只能用时效性问题对比开关前后（该面无来源） |
| ② Responses | New API 上 GPT-5.x 点单 Responses：工具往返、输入 token 无注入系统提示；xAI 回 `encrypted_content` | 输入 token 量级；reasoning 条目字段 |
| ① system 行 | 恒发的中性 system 行在拒收 system 角色的模型（部分 Gemma 兼容面）上是否 400 | 状态码 |
| 视频续轮询 | 提交后退出 App 再开 | 同一 job id 续轮询、无第二次提交；百炼/MiniMax 下载不带鉴权头 |

**明确留作后续的**：

- ② Responses 未接 `text.format` 结构化输出、内置 web search。（xAI 默认面已于 2026-09-15 切到 Responses；OpenAI / NewAPI 的渠道级 Responses 预设见 #271。）
- 百炼 ① 面按 vendor 声明走 `enable_thinking`，Qwen 3.7+ 因此失去强度档；要保留需要模型级方言列。
- ③ 协议类停止原因（`MISSING_THOUGHT_SIGNATURE` 等）有部分内容时仍按成功交付 + WARN。
- 结构化输出链（强制工具 → JSON mode）整体未接；目前没有调用方需要，`toolChoice` 选项协议侧已能读。

### 按规格计费（D2b 稿，已合入；三处与稿不同）

- **自定义取值的输入位置**：稿 21c 是在菜单底部就地变输入框；实现是菜单关闭后条件字段本身变成输入框（回车提交、Esc 退回、空 = 任意），归一提示放在字段 tooltip。玻璃菜单没有可编辑行，改组件不值得。
- **菜单选中项**：稿是 tint 底 + check；实现用行首 check 图标标记当前值，未做 tint 底（`AppGlassMenuItem` 的 checked 会画成复选框）。
- **记住过的自定义值**：稿说本地记住、下次出现在组尾；实现只把当前表里已有的自定义值列进菜单，不跨会话记忆。
- 用量页分组区图例行（输入 / 缓存 / 输出 / 按次·按规格）稿里有、现有页面本来就没有，未加。

### 费用组页面（D2 稿 1d–1h，已落地；与稿的六处出入）

落地的：头行（标题 + mono 计数 · 筛选 · 排序钮 · 新建组）、桌面双栏（左列表 / 右编辑卡或虚线占位卡，两栏位置不动）、组卡选中态、编辑卡下的「删除组」与保存置灰规则（组名非空 + 价格合法）、切组时未保存改动的确认、Esc 取消、排序（悬停把手 / 排序模式常显把手 / 右键菜单上移下移 / Alt+↑↓）、平板单栏（编辑卡插到组卡下方）、手机列表 + 全屏编辑页（底部玻璃栏保存、AppBar 删除、页尾列出使用它的模型、AppBar swap_vert 进入显式排序模式）。顺序存在 v43 的 `fee_groups.sort_order`，模型 / 渠道编辑框的费用组下拉跟着走。代码：`widgets/models/pricing_group_manager.dart`（宿主与布局）、`widgets/models/fee_group_{draft,editor_fields,row,edit_page,dialogs}.dart`。

- **卡片宽度**：稿是 1000 居中；实现通栏，与用量标签页的卡片流一致（那一页本来就不居中）。
- **落点指示**：稿是 2px 主色线横贯行间隙；实现沿用全应用的「空位即落点」（`00d`，`AppReorderGap` 的 tint 虚线空位 + 「放到第 n 位」）。
- **术语**：稿写「费用组」，代码与四种语言的文案一直是「费率组 / Fee Groups」，未改名。
- **按组统计的顺序**：稿的占位说明说顺序同步到用量页的按组统计；那一块按花费降序更有用，未改，占位文案只提模型 / 渠道编辑框的下拉。
- **筛选框**：只在桌面头行出现（稿 1h 的平板头行本就没有）；平板和对话框靠悬停把手与右键菜单排序。
- **保存之后**：稿 1f 说新组保存后保持选中；实际用下来「保存了却没关」像没保存，改成保存即关闭编辑卡（新组仍追加到末尾）。
- **名字里的括号**：稿没有；组名里成对的 `()` / `[]`（含全角）内容拆成名字旁的 badge（`parseFeeGroupName`），只在组卡上，编辑框和下拉仍显示原名。
- **桌面的滚动**：稿是整页滚动；实现改为卡片撑满标签页、头行固定、左列表和右编辑卡各自滚动（`PricingGroupManager.fill`）。整页滚时点下方的组，编辑卡被带到视口上方，每改一格都要来回滚。带着组进来（用量页「去补档位」）和 Alt+↑↓ 移动时列表会把选中行滚进视野。平板仍整页滚，编辑卡就插在被点的行下面。

### 模型编辑框（D2a 稿，欠账清扫之后）

三条已做（参数块引导线点单时补间到主色 35%、菜单选中行 check、点单态值用主色深）。与稿的出入：

- 设计稿这轮没读到（DesignSync 未授权），数值取自 `git show 6a4f358` 里的 D2a 简报；**没有对照稿复核**。
- 「能力 / 代理行为区块的下级缩进」没做：这两个区块没有受管辖的下级行，引导线只属于请求方式下的参数块。
- 共享 `AppDropdown` 的选中底仍是 Material 自带的；只加了 check。`ModelEditMenuField` 用的是 12% `accentTint`（阶梯上没有 10%）。

### 安全（2026-06 审查的 S1 / S3，欠账清扫里按「明说」处理）

同批的 S2、S4、S5 早已修。S1 与 S3 这一轮做了，**但没有做加密**，理由写在欠账清扫的执行文档
「决策记录」：本机构建是 ad-hoc 签名，`flutter_secure_storage` 在 macOS 上要么失败要么每次重签都弹授权；
Linux 构建没装 libsecret、最小桌面常无 keyring；便携模式下钥匙串不跟着数据库走。做了的：

- **S1**：三处填 key 的地方如实写明「明文存于本机数据库、只受系统账户的文件权限保护、不进备份」；macOS / Linux
  上数据库 600、数据目录 700（便携模式只收紧文件）；代理密码导出置空、恢复时保留本机的。
- **S3**：`CookieRepository` 的保留期（不记住 / 7 天 / 30 天默认 / 直到清除）、逐条删除、清空入口；
  任务行不再存 cookie（旧行启动时清洗，重启后恢复的下载按 host 回查历史）。

仍然成立的：key 与 cookie 在本机数据库里是明文，同一用户的其他进程可读。要真加密，前提是
正式签名的 macOS 构建（带 `keychain-access-groups`）和 Linux 的 libsecret 依赖，单开一轮。

其余 66 条按 v2.3.0 的行号写成，未逐条复核。

### Windows taskbar processing counter (2026-10-24)

- Extended the macOS counter service to Windows with the same processing-only
  counting, deduplication, startup clearing and disposal behavior.
- Added a native numbered taskbar overlay, including delayed taskbar creation and
  Explorer restart recovery. Behavior is documented in the UI design workflow.
- Shared service tests cover both platforms. Native Windows build/visual checks
  remain to be run on Windows (implementation developed on macOS).


### Unified image/video usage accounting (2026-10-27)

- Ordinary requests and Image Batch share disjoint modality/cache components.
  Optional image token prices and input-video spec rates distinguish missing from zero.
- Video submission freezes rules; terminal evidence settles atomically against
  that snapshot, retaining fractional/zero quantities and independent input costs.
  Incomplete Batch evidence merges into one row without changing original prices.
- Additive v52 migration preserves legacy history. Durable events recover failed
  writes without resubmitting generation; duplicate/stale evidence cannot double bill.
- Four-locale fee controls and usage details expose unknown, estimated and pending
  costs. Durable contract: [media accounting](../architecture/media-accounting.md).
- Verified format (888 files, zero changes), analyze (No issues found), and full
  non-screenshot regression (3377 passed, 9 skipped). Model/usage screenshot suite:
  71 passed; inspected 390/834/1024/1440 in both themes, no overflow observed.
  The existing mobile usage harness build-time setState warning also appears in
  baseline renders and remains outside this accounting change.
- No paid API calls or real user database mutations during verification.
  Missing provider evidence remains incomplete; historical prices are not inferred.
  Construction brief retired.

### MiniMax H3 family and multimodal references (2026-10-27)

- Split cloud H3 / Highspeed / Lite / Max profiles, including resolution,
  duration, Lite reference ratio and Max prompt expansion. Discover all four
  on both official MiniMax channel types; keep local H3-Base separate.
- Added persisted video/audio reference roles and workbench file selection,
  with independent removal and unsupported-route diagnostics in four locales.
  Frame ratios are visibly fixed; reference limits are nine images, three
  videos, three audio files and twelve combined.
- Validate prompt, role counts, actual media metadata, per-file and combined
  durations, codecs and final JSON byte size before POST. Local synthetic
  MP4/WAV/MP3 fixtures and loopback transport tests exercise valid/invalid paths.
- Durable facts and limitations: `docs/api/minimax.md` and
  `docs/architecture/generation-parameters.md`; UI rationale and evidence:
  `docs/architecture/ui-design-workflow.md`. Construction brief retired.
- Verified final format (874 files, zero changes), analyze (No issues found),
  and full non-screenshot tests (3348 passed, 9 skipped). Rendered parameter
  and reference views at 390/834/1024/1440, both themes and four locales;
  inspected representative widths/themes and Japanese/Traditional Chinese
  labels, plus mobile reference controls after scrolling. No overflow reported.
- No paid API calls or native Windows/mobile device verification. HEIC/HEIF
  inspection depends on host decoding support. URL/mm_file input UI,
  Context-IR and regeneration remain outside this implementation scope.

### Qwen image editing limits and automatic size (2026-11-03)

- Qwen 2.1 Pro/Turbo accept ten ordered references; 2.0/3.0 remain at three.
  Existing generic Qwen task snapshots can resolve the new 2.1 profile.
- Modern Qwen preserves integer-pixel sizes such as 1080×1920 and omits size
  for Auto. Explicit tiers still send pixels. Legacy edit models and Wan keep
  their existing defaults. Facts and UI rationale are in the API, generation
  parameters and UI workflow notes.
- Verified format (889 files, zero changes), analyze (No issues found), and
  non-screenshot tests (3412 passed, 9 skipped). Local HTTP tests assert ordered
  references, overflow rejection before POST and omitted automatic size.
- Rendered and inspected Qwen workbench at 390/834/1024/1440 in both themes and
  the size picker before/after sheets; no new overflow observed. No paid API
  requests or native phone device verification.

- 2026-11-03 Wan 2.7 audit items 1-4: explicit ratio dimensions, one-pixel size grid, reference validation, and persisted asynchronous image recovery. Regression coverage includes GET-only recovery, durable task data, invalid reference inputs, and explicit square versus adaptive keyword selection. Responsive renders cover all four widths in both themes.
