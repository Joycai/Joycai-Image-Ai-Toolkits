# Gemini Interactions API 接入（已合并，部分线上验证待办）

P0 和 P1 已随 PR #437（`0d68095`）合并，P2 服务端会话已随 PR #439（`a160527`）合并。
P3 已交付放大和独立抠图 / 拆分工作屏。进度表保留各阶段的测试范围，后续以
[协议待实测项](../api/gemini-interactions.md#8-still-unverified-no-live-key)、
[会话实现](../architecture/llm-three-layer.md)和 [NB3 设计记录](2026-12-nb3-operations-ui.md)为准。

2026-12-11 [Vertex 后续复测](../api/google-cloud-vertex.md)已在 global 项目端点通过服务账号
完成 Interactions 单图生成，顶层 `response_modalities` 返回 400。该测试未覆盖拆分工作屏或服务端会话。

## 用户决策（2026-12-10）
1. Interactions 作为一个新的 wire，在模型的协议菜单里手动切换；默认仍走 `generateContent`，不做自动迁移。
   - **修订（同日，用户确认）**：聊天面新增 `RouteKind.geminiInteractions`（id `gemini-interactions`），
     复用 gemini 的 host/base，仿 OpenAI `chat`/`responses` 双线路先例。原「不新增 RouteKind」
     决策与架构冲突：聊天模型的协议=线路（`_showProtocolSection => !_usesRoutes`），
     `RoutedChannel.forModel` 与 `RouteSwitching.normalizedForSave` 会丢弃线路面之外的 pin，
     `Platforms.legacyKinds` 静默丢弃无 RouteKind 的 chatMenu 面。图片面
     `geminiInteractionsImage` 仍走协议下拉（媒体面本就不是线路）。
2. 服务端会话（`store` + `previous_interaction_id`）默认关闭，可以开启，暂时只对 Interactions 路由生效（P2，已实现，见下）。
3. Nano Banana 3 新操作按「放大 → 抠图/分割 → 图层拆分 → 蒙版 → SVG」的顺序推进，先把 UI 设计定稿（只出设计稿，不实现）。
4. 本轮完成 P0 和 P1。

## 进度

| 阶段 | 项 | 状态 |
|---|---|---|
| P0 | Gemini 4 thinking：新增 `levelNoMinimal`（Carbon/Argon：`low`/`medium`/`high`）与 `levelXhigh`（Neon/Hydrogen：`max` → `XHIGH`）；不再发 `MINIMAL`；推理阶梯同步更新 | ✅ 完成 |
| P0 | `builtin_model_specs_data.dart` 中 Gemini 4 四个模型：修正 `thinkingSummary`、补 `defaultReasoningEffort`，并按官方页核对价格 | ✅ 完成（Neon/Hydrogen 默认 high+xhigh、Carbon/Argon 默认 medium 封顶 high；Neon 缓存 $0.15 按官方页核实，其余按文档「隐式缓存 95% 折扣」推得 0.075/0.10） |
| P0 | Gemini 4 非流式超时上限提到 15 分钟 | ✅ 完成（`isGemini4` 下限 15min、上限 20min，两条 wire 通用） |
| P0 | AI Studio 的 `generationConfig.responseFormat.image.mimeType`：需要 AI Studio key 实测；手上没有 key 就在文档里标为“未验证” | ⛔ 阻塞（缺 key）——已在 `docs/api/gemini-interactions.md` §8 标未验证 |
| P1 | `WireProtocol.geminiInteractions`（chat）和 `geminiInteractionsImage`（imageGen）两个枚举值，以及所有 exhaustive switch | ✅ 完成 |
| P1 | `protocols/gemini_interactions_payload.dart`、`gemini_interactions_protocol.dart`（无状态 `store:false`、SSE 流式、`Api-Revision` 头） | ✅ 完成（另含 `gemini_interactions_stream.dart` 组装器） |
| P1 | `LLMMessage` / `LLMResponse` / `LLMResponseChunk` 新增 `rawInteractionSteps` 回放载体，所有 `rawResponseItems` 触点同步处理 | ✅ 完成（llm_service、turn_continuation、助手三处改写、子代理、AI 重命名、网页抓取、prompt_optimizer 两处） |
| P1 | vendors：`googleRest` / `officialGoogle` / `googleCloudVertex` 的 `chatMenu` 与 `imageMenu` 加入新 wire；`protocolBases` 推导 base（Vertex 只支持项目端点） | ✅ 完成（AI Studio 复用 `geminiImageBase`；Vertex `geminiInteractionsVertexBase` 全函数推导，Express 请求时拒） |
| P1 | dispatcher：gemini 家族的 `generate` / `generateStream` / `streamSupportsTools` / 推理阶梯 / 描述符 / 生成 profile 都接上新 wire | ✅ 完成（`chatRequestUrl`/`chatConsumesReasoningEffort`/超时同步；图片面复用 `geminiImage` profile 与描述符） |
| P1 | 标签和 l10n（四语）、Windows Store 安全文档行、`docs/api/gemini-interactions.md`、三层架构文档、`AGENTS.md` 项目地图 | ✅ 完成；复审补齐线路及协议的四语标签 |
| P1 | 测试（payload 逐字断言、路由、`chat_menu_wires` 等）；三道门；Vertex 线上冒烟 | ✅ 三道门绿（format / analyze「No issues found!」/ 复审后 3943 通过、11 跳过）；**本阶段线上冒烟未做**，Express 不支持，项目端点鉴权待实测 |
| 设计 | NB3 操作与服务端会话开关的 UI 设计稿（`docs/plans/` 下的 brief） | ✅ 设计稿已出：`docs/plans/2026-12-nb3-operations-ui.md`（设计阶段基线存 `2026-12-nb3-baseline/`；沿用 Seedream 任务控件与拆图层结果先例） |
| P2 | 服务端会话：`server_session` 列（v55）+ RouteParams 停放 + 编辑器开关（仅 Interactions 面）+ 锚点续接 + 改写丢 id + 400/404 一次性全量重试 | ✅ 已合并（PR #439；不变量记入三层架构文档 §③′ 第 1/9 条，协议事实与未实测项记入 api 文档 §3/§8） |
| P3 首片 | NB3 放大：`imageTask` 下拉（generate/upscale）、2K/4K/8K、无提示词、快照兼容、协议编码与 MCP schema | 已合并（PR #438）；线上未实测 |
| P3 余 | 抠图/分割、图层拆分 | 独立工作台已接入；Vertex global `generateContent` 合成图冒烟通过，Interactions 图像线路未实测，详见 [NB3 API](../api/nano-banana-3.md#cutout-segmentation-and-layer-workspace) |
| P4 | 蒙版、SVG、感知/续编辑 | 不在本轮；掩膜来源决策仍待用户定 |

## 落地备注（2026-12-10）

- **线路决策已按修订实现**：`RouteKind.geminiInteractions`（id `gemini-interactions`）+
  google/googleCloud 平台各加一条 `PlatformRoute`；`ChannelRoutes.withRoute` 改为从
  primaryAddress 经 serving vendor 的 `protocolBases` 推导地址（与平台默认不同才存显式
  path）。dashscope/minimax 推导等于平台默认 → 行为不变；仅 Vertex 项目地址存显式 path。
- **存量路由零迁移**：google 三家 `chatMenu` 为 `[geminiChat, geminiInteractions]`，
  generateContent 仍 auto；中继（newApiGemini）不提供 Interactions。图片 auto 仍 `chatImage`。
  `wire_protocol_routing_test` / `route_resolution_test` 钉住未点单模型路由不变。
- **Express 拒发**：`geminiInteractionsVertexBase` 对无 `/projects/` 的端点原样返回（读路径
  全函数不抛），dispatcher 在请求前检查项目路径及 `global` / `us` / `eu` 位置。
  `route_resolution_test` 对 Express 变体的 Interactions 面跳过「必发一请求」断言。
- **受影响的存量测试已修正**：`chat_menu_wires`（加 geminiInteractions）、
  `wire_protocol_routing`（google 改双面 + 中继单面）、`route_resolution`（Express 跳过）、
  `google_cloud_channel_preset`（planned kinds 含 geminiInteractions）。
- **截至 12 月 10 日未实测**（后续结果见页首）：`Api-Revision` 必要性、Vertex 鉴权/model 拼写、
  `response_modalities` 与单图 `response_format` 并存、AI Studio image.mimeType。

## P2 落地备注（2026-12-10，服务端会话）

- **开关即线路参数**：`llm_models.server_session`（v55，默认 0）与
  `RouteParams.serverSession`（JSON `server_session`）随线路停放/加载，
  `RouteSwitching.forRoute` 原样保留（只有 Interactions 读它），preview 增
  `RouteParamField.serverSession` 行。resolver → `LLMModelConfig.serverSession`
  → 协议；`_copy`/`withEndpoint` 携带。
- **编辑器**：聊天面在「行为与扩展」卡尾加 `ModelEditToggleRow`；媒体面没有行为卡，
  图片 pin 为 Interactions 时单独成卡（`_sessionSwitchCard`）。可见性走
  `LLMDispatcher.usesGeminiInteractions`（新增只读静态，与发送时 `_usesGeminiInteractions`
  同一解析）。
- **锚点规则**（payload 纯函数 `_serverAnchor`）：只认最后一条助手消息——带
  `interactionId`、模型匹配、其后非空且全为 tool/user → `previous_interaction_id`
  + 仅增量；否则全量重放仍 `store:true`。`store:false` 的轮不记 id。
  callNames 扫全历史（增量里的工具结果名字来自锚点轮）。
- **载体**：`LLMMessage/LLMResponse/LLMResponseChunk.interactionId`；消息持久化
  （toJson/fromJson）、`withModelDbId`、`mergeTurnParts`、五个代理组装点同步；
  elide/repair 三处改写与 rawInteractionSteps 一样置空。
- **自愈**：带 id 的请求 400/404 → 一次性全量重放（`resumeServerSession:false`），
  同步与流式都在任何输出到达调用方之前重试；流中途失败不重试。
- **测试**：payload 锚点边界 ×9、线级会话（续接请求体/id 记录/重试/中断不记 id）、
  迁移 v55、RouteParams 停放、resolver、改写丢锚点、编辑器开关 widget ×4。
  三道门绿：format / analyze「No issues found!」/ 全套件 **3979 过、11 跳过**；
  模型编辑器截图 harness 28 张无溢出，新增 editorSession 浅/深/手机三张逐图核对。
  本地 controls golden 超差 1.89% 为**存量环境差异**（干净 `main@0d68095` worktree
  复现同一像素差；CI Ubuntu 基线在 P1 已通过），与本轮无关。
- **未实测**：id 跨 key/项目作用域、存储过期、`requires_action` 轮续接（api 文档 §3/§8）。
