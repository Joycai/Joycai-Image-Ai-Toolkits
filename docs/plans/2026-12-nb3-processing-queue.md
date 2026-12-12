# NB3 抠图、分割、拆图层接入统一任务队列

2026-12-12 · 基线 `main@61a1ba1b` · 功能实施完成，Windows 控件 golden 保留基线问题

## 接手入口

先检查 `git status -sb` 和最新提交，保留用户改动。按下列阶段实施，从第 0 步的回归测试开始。
每阶段勾选已完成项，记录验证结果和未决问题。若新建分支，使用 `codex/` 前缀。
本计划覆盖三个工作区模式，普通生图、放大、视频及远端 Image Batch 保持原行为。

先读根目录 AGENTS.md、`.agents/skills/joycai-add-task-type/SKILL.md`、
[生成参数](../architecture/generation-parameters.md)、[媒体计费](../architecture/media-accounting.md)、
[NB3 工作区协议](../api/nano-banana-3.md#cutout-segmentation-and-layer-workspace)。
UI 和文案使用 `joycai-ui-design`、`joycai-l10n`，按仓库要求阅读对应设计文档及动效台账。
若改动 LLM 层，先读 [三层架构](../architecture/llm-three-layer.md)。

## 已确认的问题

- `lib/state/app_state.dart` 的 `navigateToScreen` 和 `setWorkbenchTab` 都会调用
  `imageProcessingState.leave()`。状态已由 AppState 持有，但 leave 会取消运行、丢弃审核或中止加载。
- `lib/state/image_processing_state.dart` 的 `run` 逐目标请求，局部 results 仅在整组成功后写回。
  首轮失败后没有正式结果，`openReview(slot: …)` 无法用来续跑。
- `lib/screens/workbench/image_processing/image_processing_workspace.dart` 的 `_openReview`
  在 finally 无条件 dismiss，修正文字也仅存在弹窗内。需区分关闭视图、停止执行、放弃候选。
- 上一轮临时离线测试直接调用 leave，证实迟到响应被丢弃。拆层第三项失败时请求顺序为
  `0,1,2 → 0,1,2,3`，期望 `0,1,2 → 2,3`。临时测试已删除，未调用线上模型。
  当时 23 项通过含复现和截图用例，不能作为修复验收。导航路径来自代码审查，需补真实导航测试。

## 设计决策

**一次用户提交对应一个队列任务，每个目标对应一个可恢复步骤。** 新增通用
`TaskType.imageDecomposition`，复用 `ImageProcessingMode.cutout / segment / layers`。
抠图 1 步，分割 2–8 步，拆层为背景 slot 0 加 3–6 个前景。组内串行，占一个全局并发槽。
单项重跑是仅包含原目标的一条候选任务，保留原 slot。独立任务遵守全局并发限制。

| 所有者 | 职责 |
|---|---|
| TaskQueueService | 持久化入队、调度、取消、重试入口、日志、通知、终态 |
| 新执行器及步骤数据 | 冻结输入、逐项请求、文件和检查点、恢复判断 |
| ImageProcessingService | 复用原有提示词、标点参考、路由限制、透明度与画布校验 |
| ImageProcessingState | 草稿、当前任务绑定、预览选择、候选审核和采用。移除直接执行模型的循环 |

队列里的持久化任务是运行状态的唯一来源。工作区按 taskId 读取快照，再订阅更新，避免错过页面离开期间的事件。
正式结果和待审核候选分别引用不可变输出，任务 completed 只表示生成完成。原有显式采用规则继续生效。

## 执行清单

### 0 · 固化回归场景

- [x] 在 `test/state/` 和 `test/screens/workbench/` 用可控 Completer 和模拟服务覆盖工作台切页、
  主导航离开再返回、离开期间完成、关闭审核再打开。断言同一任务只提交一次，取消探针未触发。
  更新旧测试中把 leave 等同于丢弃的预期，保留显式取消、放弃及迟到响应保护。
- [x] 在 `test/services/tasks/` 加入第 3 步失败后继续的请求序列断言。使用注入的
  `openTestDatabase()` 和隔离临时目录。Widget 测试遵循 real_async 约束，禁用真实网络和付费请求。

### 1 · 任务模型、输入和存储

- [x] 修改 `lib/models/task_item.dart`，新增 Flutter-free 的版本化 `ImageDecompositionTaskData`。
  优先用现有 parameters JSON，分开保存不可变请求意图与可更新的步骤记录。定义序列化、校验、
  未知版本安全报错和旧任务兼容测试。需要新表或列时同步 onCreate、onUpgrade 与迁移测试。
- [x] 快照覆盖稳定的源图身份和工作区标识、模型行与路线、模式、有序目标、标点、背景移除清单、
  修正文字、首轮/整组候选/单项候选、父任务和基准版本。遵守 typed generation 契约，
  复用权威媒体引用，不重复存整份参数、PNG、密钥或临时 URL。执行时读取当前凭据并校验路线兼容性。
- [x] 检查 `task_queue_service.dart:addTask` 的模型解析分支（当前仅 imageProcess/videoGenerate）、
  `generation_task_data.dart` 和 `task_media_snapshot.dart`。确保新类型实际保存 modelDbId，
  使用工作区加载时的同一原图。遵循输入保留设置，无法复原或同路径内容已变时提示重新关联，
  禁止静默使用另一张图。先持久化再发布任务，重复点击不得并发创建同一轮。
- [x] 每步记录 slot、状态、尝试次数、输出文件引用与错误。将结果保存在应用管理的持久目录，
  使用任务和尝试独立文件名，先临时写入再原子改名，最后保存数据库检查点，成功后才派发进度。
  验证写盘失败、写盘后数据库失败、输出缺失和孤立文件的恢复路径，避免自动重复付费请求。

### 2 · 队列执行、续跑及计费

- [x] 在 `lib/services/tasks/task_queue_service.dart:_executeTask` 分派，在
  `task_executors.dart` 添加薄入口，复杂循环可独立为可注入服务。继续由队列统一处理终态和并发计数。
  复用 `lib/services/media/image_processing_workspace_service.dart:process`，保持
  `requireImageProcessing: true`、非流式和单目标校验。不得通过普通生图或 Batch 路径绕过校验。
- [x] 每步发送前持久化 executing 和尝试身份，成功后立刻提交检查点。首个失败停止，保存失败原因，
  后续保持待执行，向队列传播错误。按实际完成数发送进度并排除通用 ETA 定时器覆盖，
  避免将整组时长写入单次生成估算。检查 `_updateProgress`、终态计时、历史耗时查询。
- [x] 工作区和任务列表共用同一恢复入口。继续沿用原任务及成功文件，仅请求失败和待执行项。
  重新开始创建新任务。改变原图、目标、参数或模型需开启新一轮，禁止混合不同意图的结果。
  区分显式取消和自动恢复。用执行代次或等待旧执行退出，防止取消后立即重试时旧响应写入新一轮。
- [x] 检查 `lib/services/db/repositories/task_repository.dart:cleanupStuckTasks`、
  `getRecentTasks`、`getTask` 及队列初始化。重启保留完成步骤，正在发送且无确定结果的步骤标为未知，
  不自动重发。队列历史截断后仍能按 ID 找回所引用的结果。所有恢复入口共用下表约束。
- [x] 复用 LLMService 的取消、Retry-After、退避与计费机制。每次真实请求关联任务、步骤和尝试，
  保护 usage 去重，恢复成功步骤不产生新账单。仅对明确未受理的瞬时失败自动重试，建议最多 2 次。
  先验证路线的 shouldRetry 范围，若默认策略会重发结果未知的请求，收窄后再启用，避免内外层双重重试。

| 情况 | 行为 |
|---|---|
| 明确的 429 或连接未建立 | 有限退避，等待期间可取消。耗尽后保留进度 |
| 不确定是否已受理、运行中崩溃或取消后结果未知 | 标明可能已计费，用户确认后才重发该步 |
| 已返回但透明度或尺寸校验失败 | 显示具体原因，手动重试该项并提示新请求成本 |
| 配置不兼容、权限、额度或输入异常 | 停止并提示修复，校验通过后允许继续 |
| 已保存结果丢失 | 只标出受影响项，先尝试本地恢复，重新生成需确认 |
| 全部步骤完成但任务终态未写入 | 校验文件后本地完成，零新增请求 |

### 3 · 工作区、审核和任务列表

- [x] 解除两处导航与 leave 的取消绑定。页面销毁只释放页面订阅和控件。按源图、模式、任务 ID
  恢复进度、错误和输出。切换其他草稿后旧任务完成不得覆盖当前视图。用新对象/列表通知监听者。
- [x] 处理中显示已完成数、当前目标、已保存预览和取消。失败后主操作为“重试失败项并继续”，
  同时提供“重新开始”。任务列表提供“查看工作区”并定位对应任务，窄屏也能触达主操作。
  任务创建和运行不依赖弹窗或页面 mounted。查看无可用模型的历史结果仍应可用。
- [x] 关闭审核仅隐藏界面，明确放弃才清除候选。候选状态、采用关系、版本和输出引用需持久化，
  重启可还原。采用单项只替换原 slot，整组齐全后才能整组采用。基准版本已变化时阻止旧候选静默覆盖。
  处理结果不自动进入普通图库，检查 resultPaths、imageResult、onTaskCompleted 与导出路径。
- [x] 处理任务删除、历史清理及放弃候选的文件引用。仍被正式版本、候选或其他任务引用的文件必须保留。
  不删除用户原图或已导出文件。执行中禁止删除，取消后等待写入结束再清理。
- [x] 搜索 `rg -n TaskType lib test`，覆盖任务图标、卡片、详情、筛选、通知、重试入口和穷尽分支。
  四语同步更新 en、zh、zh_Hant、ja 的源 ARB。运行 `dart tool/merge_l10n.dart`，成功后运行 `flutter gen-l10n`。

### 4 · 验收与收尾

- [x] 覆盖三模式、最大目标数、整组和单项候选。断言切页期间持续完成，返回不重复提交，关闭审核不丢候选。
- [x] 注入第 3 步失败，确认调用序列严格为 `0,1,2,2,3`，前两项文件与版本不变。
  测试首项和末项失败、连续失败、取消后立即续跑、重启和重复点击。验证未知请求未经确认零重发。
- [x] 验证全局并发上限、普通任务兼容、输入快照、使用量记录、文件清理、候选冲突和只读历史查看。
  用重建队列和状态实例验证跨重启恢复，不能仅隐藏再显示 Widget。
- [x] 扩展 `test/screenshots/image_processing_workspace_test.dart` 和任务列表相关 harness，
  覆盖运行、失败、待审核。保留基线并实际查看 390/834/1024/1440 浅深色 PNG 和异常日志。
  变更共享控件或状态颜色时补跑组件画廊。截图不能代替行为断言。
- [x] Windows PowerShell 下逐条执行并检查退出码。先跑相关测试，再跑仓库三道门禁
  `dart format lib test tool`、`flutter analyze`、`flutter test -x screenshots`。
  验证 Flutter 热重载或重启可用性，记录未验证项和基线差异。线上付费验证另行授权。
- [x] 更新 NB3 API 文档中会话范围和重试说明，将长期约定写入架构文档并更新台账。
- [ ] 完整测试门禁变绿后退休本计划。四个既有控件 golden 仍在本机报错，基线与本分支的差异像素数逐张相同。

阶段 0 至 3 已通过离线回归。阶段 4 的 28 项专项测试、50 项严格截图及组件图集测试均通过。
已查看 390、834、1024 和 1440 宽度的浅深工作区及任务卡。内存数据库中的 Flutter 工作区成功热重启。
格式检查零改动，静态分析零问题。完整测试门禁 4061 项通过、7 项跳过，仅四张 Windows
Blue/Orange 控件 golden 失败。基线与本分支均为 1.73% 的像素差，比较四张实际渲染的
SHA-256 也逐张一致。线上付费和原生移动设备验证未执行。
