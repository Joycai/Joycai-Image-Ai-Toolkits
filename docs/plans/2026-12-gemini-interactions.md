# Gemini Interactions API 接入（进行中）

状态：P0 + P1 实现已落地，三道门绿（全套件 3939 过 / 0 败）；NB3 设计稿已出；线上冒烟待办。基线 `main@74b4bd5`（v4.32.0）。
审查报告：会话 artifact `interactions_api_report.md`（见 handoff）。

## 用户决策（2026-12-10）
1. Interactions 作为一个新的 wire，在模型的协议菜单里手动切换；默认仍走 `generateContent`，不做自动迁移。
   - **修订（同日，用户确认）**：聊天面新增 `RouteKind.geminiInteractions`（id `gemini-interactions`），
     复用 gemini 的 host/base，仿 OpenAI `chat`/`responses` 双线路先例。原「不新增 RouteKind」
     决策与架构冲突：聊天模型的协议=线路（`_showProtocolSection => !_usesRoutes`），
     `RoutedChannel.forModel` 与 `RouteSwitching.normalizedForSave` 会丢弃线路面之外的 pin，
     `Platforms.legacyKinds` 静默丢弃无 RouteKind 的 chatMenu 面。图片面
     `geminiInteractionsImage` 仍走协议下拉（媒体面本就不是线路）。
2. 服务端会话（`store` + `previous_interaction_id`）默认关闭，可以开启，暂时只对 Interactions 路由生效（属于 P2，本轮不做）。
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
| P1 | 测试（payload 逐字断言、路由、`chat_menu_wires` 等）；三道门；Vertex 线上冒烟 | ✅ 三道门绿（format / analyze「No issues found!」/ 复审后 3943 通过、11 跳过）；**线上冒烟未做**，Express 不支持，项目端点鉴权待实测 |
| 设计 | NB3 操作与服务端会话开关的 UI 设计稿（`docs/plans/` 下的 brief） | ✅ 设计稿已出：`docs/plans/2026-12-nb3-operations-ui.md`（仅设计，不实现；基线存 `2026-12-nb3-baseline/`；沿用 Seedream 任务控件与拆图层结果先例） |
| P2 | 服务端会话 | 独立分支 `codex/gemini-interactions-sessions` |
| P3 首片 | NB3 放大：`imageTask` 下拉（generate/upscale）、2K/4K/8K、无提示词、快照兼容、协议编码与 MCP schema | 实现于 `codex/nb3-upscale`；线上未实测 |
| P3 余–P4 | 抠图/分割、图层拆分、蒙版、SVG、感知/续编辑 | 不在本轮；掩膜来源决策仍待用户定；任务主控件已按推荐下拉实现待确认 |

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
- **未实测条**（缺 key，记于 api 文档 §8）：`Api-Revision` 必要性、Vertex 鉴权/model 拼写、
  `response_modalities` 与单图 `response_format` 并存、AI Studio image.mimeType。
