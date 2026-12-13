# API、模型配置与任务调度修复计划

2026-12-13 · 审查基线 `7a3d80e3` · R1–R5 均已实施并经主模型逐轮验收。

全仓格式检查 1071 个文件无变更，静态分析无问题。非截图测试通过 4155 项，跳过 8 项。
接口验证使用本地模拟服务，未调用真实供应商。下文保留执行时的原始任务说明与验收清单。

## compact 后如何接手

用户要求在 compact 后由 **`gpt-6.2-sol` 子代理实施，主模型审核**。收到执行指令后，主模型先检查
`git status --short` 和当前 HEAD，记录已有修改。每轮用 `fork_turns="none"`、`model="gpt-6.2-sol"`
启动一个实施子代理，显式传入仓库路径、此文件路径、当前阶段和前一轮结论。新代理需先读根目录
`AGENTS.md` 和本计划。按 R1 → R2 → R3 → R4 → R5 串行执行，避免共享文件并发改写。
主模型每轮独立检查差异和测试，问题退回实施代理修正，验收后继续。最后由主模型整体验收。
各阶段可独立交付，不自动提交、推送、开 PR 或调用真实付费 API。

先读 [LLM 三层架构](../../architecture/llm-three-layer.md)、[拆图任务](../../architecture/image-decomposition.md)
和[媒体计费](../../architecture/media-accounting.md)。保留三层架构、配置兼容、媒体计费及会话授权语义。
基线的 11 个定向测试文件共 206 项通过，覆盖视频恢复、拆图、线路切换、Interactions 和 Responses。
R1、R2 是代码审查发现的风险，尚无专项复现。先写可控失败用例，若当前代码已有保护，记录证据并缩小改动范围。

## R1 · 取消、重试、恢复和删除互斥（P1）

- [x] 实施完成　[x] 主模型验收

入口：`lib/services/tasks/task_queue_service.dart` 的 cancelTask、retryTask、resumeVideoJob、
removeTask、_executeTask，以及 `task_executors.dart`、`image_decomposition_tasks.dart`、
`image_batch_tasks.dart` 和 `lib/services/db/repositories/task_repository.dart`。

1. 用内存数据库和 Completer 阻塞第一次请求。确认已进入执行后取消，分别立即重试、恢复、删除，
   再放行旧请求的成功或异常。覆盖并发上限 1 和 2，另测连续点击重试。禁止用 sleep 猜时序。
2. 复用拆图任务已有执行记录思路，按任务 ID 隔离每次执行，取消信号只属于当次执行。
   旧实例收尾前不得启动同 ID 的新实例。等待后重新查队列和状态，避免并发动作绕过检查。
   删除与最终保存串行化，防止数据库 replace 重新插入已删除记录。避免等待自身或阻塞无关任务。
3. 核实保存失败、取消时已收到上游票据、迟到回调和退出路径。每次执行只释放一次并发槽，
   旧结果不能覆盖新状态或重复触发完成通知。保留已接受请求的计费证据、拆图检查点和 Batch 结算规则。

验收：断言上游请求次数、峰值同 ID 执行数、通知次数、最终队列和数据库重载结果。
回归 `test/services/tasks/` 下的 task_queue_remove_task、task_queue_resume_video、
video_job_resume、image_job_resume、image_decomposition_queue、image_batch_tasks 测试。

## R2 · 固定已提交异步任务的来源（P1）

- [x] 实施完成　[x] 主模型验收

入口：`task_executors.dart` 的视频提交、轮询、取消、下载，`llm_service.dart` 的配置解析，
`llm_dispatcher.dart` 的协议选择和 `TaskRepository.cleanupStuckTasks`。对照异步图片和 Batch 已有保护。

1. 用两个本地假端点模拟 A 提交、渠道改到 B、继续轮询或重启恢复。记录实际请求目标和提交次数。
   分别覆盖同渠道修改 base path、同协议换渠道、切换项目或地域、模型删除和同目标凭据轮换。
2. 从实际提交使用的配置生成来源记录，与上游 ID 和协议一同保存。优先复用现有任务参数版本机制。
   校验渠道、模型、最终服务地址和适用的线路或部署身份。不得保存密钥、认证头、带签名 URL 或服务账号文档。
3. 轮询、远端取消、需要认证的下载均使用经过校验的同一份配置，避免校验后重新解析导致目标变化。
   目标不符时保留票据，不向新目标发送旧 ID，不自动重新提交。允许同目标正常轮换密钥。
   区分公开签名下载链接与需认证的服务端地址，沿用既有下载限制。
4. 区分旧记录无来源字段与新记录损坏。明确旧任务能证明什么，无法确认来源时保留可恢复信息，
   提供明确提示，禁止静默改投或重新付费。若必须改表，同步升级和新建路径并补迁移测试。

验收：模拟重启后原目标恢复零重提，换目标时 B 收到零次旧任务请求，计费仍用提交快照且只结算一次。
覆盖旧记录、损坏记录、用户明确重试生成新票据。复跑 R1 的视频和图片恢复测试。

## R3 · 收拢路由和特殊策略（P2）

- [x] 实施完成　[x] 主模型验收

1. 先给 `lib/services/llm/llm_dispatcher.dart` 建立行为对照测试。覆盖自动选择、显式选择、
   已失效选择、媒体与聊天、原生 Google、Vertex、兼容中转、Responses 和 Gemini Interactions。
2. 对照 usesGeminiInteractions 与 _usesGeminiInteractions，将菜单查询和实际发包共享的判定归一。
   保留展示兜底与请求拒绝的区别。图片处理的厂商资格、端点与地域约束分开命名，
   保留 NB3 的 global 限制，不套用普通 Interactions 的地域范围。
3. Dispatcher 继续拥有路由决策。优先用私有函数或 Dart part 隔离策略，按需要提取超时和推理档位。
   不改变默认协议、错误重放、会话授权、计费和超时数值，不为缩短文件强行拆分。

验收：运行 route_resolution、image_processing_routes、gemini_interactions_routing、
responses_channel_default、gpt_image_timeout 和会话回归测试。断言菜单、实际目标、请求协议一致。

## R4 · 模型能力注册与历史兼容（P2）

- [x] 实施完成　[x] 主模型验收

1. 对照 `model_capabilities.dart` 的 profiles、idRoutedTables 与 `generation/generation_profiles.dart`
   的 byWire，先固定现有 ID、默认能力、协议列表顺序和计费选择器可见范围。
2. 让重复注册关系由同一声明派生。保留稳定的持久化字符串和模型分类边界，
   不要求所有 Profile 均可供用户手动选择。区分模型能力与厂商准入。
3. 将 `generation/generation_request.dart` 的历史升级例外提取为有方向的兼容规则。
   验证 openaiImage2 → openaiImage26、dashscopeQwenImage → 21/3，拒绝逆向或跨协议误配。
   保留模型、渠道、schema 版本检查。

验收：注册项无重复或悬空引用，旧配置往返不变。运行 generation_profiles、generation_schema、
image_size_picker、nano_banana_3 和模型线路切换测试，比较重构前后的默认值与列表顺序。

## R5 · 配置查询与回归收尾（P2）

- [x] 实施完成　[x] 主模型验收

1. 跟踪 `llm_config_resolver.dart` 和 `model_repository.dart` 的普通请求、连续轮询查询次数及读取行数。
   整数主键按行查询模型和价格组，旧字符串标识保留原排序与首个匹配语义。按测量结果合并代理配置读取。
2. 验证缺失模型、线路失效、凭据更新、代理修改、计价与会话授权撤销仍即时生效。
   不引入无失效机制的全局缓存。用相同数据集报告前后查询数量和行数，避免仅以耗时下结论。
3. 补充 llm_config_resolver 和仓库层测试。仅为稳定的分层约束增加架构检查，
   将最终不变量写回架构文档。所有阶段验收后更新台账，按仓库惯例归档或移除一次性计划正文。

## 每轮交付与主模型审核

- 实施代理交付：复现条件与修复前结果、改动文件、行为差异、测试命令和结果、未覆盖风险。
  主模型记录每轮起点和文件差异，包含未跟踪文件，保留用户本地工作。
- 主模型核查：独立阅读实际代码和测试断言，复跑关键用例。重点检查并发交错、错误路径、
  旧数据兼容、请求目标、凭据处理、重复提交与计费。发现问题先修复再验收。
- 代码改动按 AGENTS.md 通过 `dart format lib test tool`、`flutter analyze`、
  `flutter test -x screenshots`。Windows 分步运行并核对退出码。若涉及可见提示，遵循四语本地化流程；
  有 UI 改动时执行对应截图检查。最终报告区分本地验证、未验证线上行为和遗留风险。
