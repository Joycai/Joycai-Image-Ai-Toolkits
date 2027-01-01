# MiniMax 协议标准

> 一家供应商、一把 key、一个 host（`api.minimaxi.com`），四条 wire：
> 2 种 chat（①/④ 兼容面）+ 1 个私有图像面（同步）+ 1 个私有视频任务面
> （v2，含管理端点）。
> 本文只写协议事实（本目录的规矩）；本项目怎么路由，见
> [三层架构](../architecture/llm-three-layer.md)与[媒体适配说明](../architecture/media-adapters.md#minimax)。
> ①/④ 两面的兼容层砍削样本已收录于 [`landscape.md`](landscape.md) §7
> （第二、四样本），本文不重复；两条 chat 面只补最新差异，图像面（§3）与视频面
> （§4）写全貌。
>
> **来源**：`platform.minimaxi.com` 官方 API reference，2026-08-25 抓取；
> 图像面（§3）与视频面的复核为 2026-08-29 抓取；模型列表端点（§5.1）
> 为 2026-08-29 抓取。云端 H3 四型号与输入限制于 2026-10-27 按最新创建 API 复核。

## 0. 总览：四条 wire 一张表

| # | Surface | 协议 | 路径（相对 host） | 同/异步 | 模型 |
| --- | --- | --- | --- | --- | --- |
| C1 | chat | OpenAI 兼容 | `/v1/chat/completions` | 同步/SSE | M 系全家：`MiniMax-M3`、`MiniMax-M2.7(-highspeed)`、`MiniMax-M2.5(-highspeed)`、`MiniMax-M2.1(-highspeed)`、`MiniMax-M2` |
| C2 | chat | Anthropic 兼容 | `/anthropic/v1/messages` | 同步/SSE | **与 C1 完全相同的 8 个 id** |
| I1 | imageGen | 私有图像面 | `POST /v1/image_generation` | **仅同步** | `image-01`、`image-01-live` |
| V1 | videoJob | 私有 v2 任务面 | `POST /v2/video_generation` + 查询/列表/取消删除（§4） | **仅异步** | `MiniMax-H3` / `MiniMax-H3-Highspeed` / `MiniMax-H3-Lite` / `MiniMax-H3-Max` |

**路径版本不齐**：chat 与图像在 `/v1`，视频独自在 `/v2`，④ 面又多一层
`/anthropic`。四条 wire 由同一个 host + 同一把 key 服务，但**没有一个公共
前缀**——从渠道存的任意一面推导另外三面是接入这家的第一件事。

认证全线 `Authorization: Bearer <API_KEY>`；C2 额外接受 `x-api-key`
（两个同时发时 Bearer 优先），且**不要求 `anthropic-version`**。

**错误信封一家三套**（对接时按端点分开解析）：

- C1：**成功和失败都带 `base_resp`**（`{status_code, status_msg}`，0=成功；
  1002 限流 / 1004 鉴权 / 1008 余额不足 / 1039 token 超限 / 2013 参数错）。
- C2：Anthropic 风格 `{type:"error", request_id, error:{type, message}}`，
  无 base_resp；429 `rate_limit_error`、529 `overloaded_error`（可重试）、
  413 `request_too_large`（body >64 MB）。
- I1：**同 C1**——`base_resp.status_code`，成功也带（0 才是成功）。
  1026 是「内容审核」这条面独有的码。
- V1：HTTP 状态码 + Anthropic 风格 error 对象，但 type 拼写自成一派
  （401 是 `authorized_error` 而非 authentication；402
  `insufficient_balance_error`；422 `unprocessable_entity_error` = 内容审核）。

## 1. C1 — OpenAI 兼容 chat

- `max_tokens` 已弃用 → `max_completion_tokens`（M3 上限 524288，其他 204800）。
- **不支持** `top_k` / `presence_penalty` / `frequency_penalty`；
  `tool_choice` 未见于文档（工具自动触发）。
- 思考控制是 `thinking: {type: "adaptive"|"disabled"}`（不是 OpenAI 的
  `reasoning_effort`），**默认 adaptive = 开**；`reasoning_split: true` 把
  思考拆到 `reasoning_content` / `reasoning_details`，否则混在 content 里。
  **实测（2026-09-19，`api.minimaxi.com`，MiniMax-M3）**：`reasoning_effort:
  "none"` 被接受但**静默无视**（仍有 34 个 reasoning token、照样计费）；
  `thinking:{type:"disabled"}` 真正关掉（reasoning_tokens 0）；`adaptive` 开；
  `thinking:{type:"enabled"}`（DeepSeek 的写法）直接 400
  `invalid thinking.type: "enabled" (allowed: adaptive, disabled)`。所以本面
  声明自己的方言 `ThinkingDialect.openaiAdaptiveObject`，不复用 DeepSeek 的。
- 多模态（仅 M3）：`image_url`（URL / base64 data URI / `mm_file://{file_id}`，
  `detail: low|default|high` 直接影响 token 量 ~600 到 15k+）、`video_url`
  （`fps` [0.2, 5]，URL/base64 ≤50 MB、Files API ≤512 MB）。
- 响应扩展：`input_sensitive` / `output_sensitive` 审查标志；usage 带
  `prompt_tokens_details.cached_tokens`。
- `service_tier: standard|priority`（priority 1.5× 计费），两面都有。

## 2. C2 — Anthropic 兼容 chat

- 与官方 ④ 的文档明列差异：无 `anthropic-version`、无 beta header；
  `tool_choice` 只有 `auto` / `none`（**没有强制档**，landscape §7 第四样本）；
  `max_tokens` 可选而非必填（M3 建议 131072，上限 524288）。
- **thinking 默认 `disabled`，开启用 `{type: "adaptive"}`** —— 与 C1 的默认
  **相反**（C1 默认开、C2 默认关），同一家两面对同一模型的开箱行为不同。
  无 `budget_tokens` 语义；M2.x 系列始终输出 thinking。
- thinking block 带 `signature`，多轮回传义务同官方 ④；SSE 事件词表与官方
  一致（`message_start` → `content_block_*` → `message_delta`，delta 含
  `thinking_delta` / `signature_delta`）。
- prompt caching：`cache_control: {type: "ephemeral"}`，usage 四桶齐全。
- 私有扩展 role：`user_system` / `group` / `sample_message_*`（标准客户端可无视）。
- 多模态（仅 M3）：`image`（`source: {type: url|base64, …}`，JPEG/PNG/GIF/WEBP
  ≤10 MB）、`video`（同 source 结构 + `fps`）。M2.x 仅文本 + 工具。

## 3. I1 — 图像面（`/v1/image_generation`，仅同步）

**这不是 OpenAI Images API**，尽管挂在 `/v1` 下：body 是自己的、结果在
`data.image_urls` 而非 `data[].url`、错误走 `base_resp`。同一个端点服务
文生图与「参考图」两种模式，差别只有 `subject_reference` 一个字段。

### 3.1 请求

| 字段 | 必填 | 默认 | 说明 |
| --- | --- | --- | --- |
| `model` | 是 | — | `image-01` / `image-01-live` |
| `prompt` | 是 | — | ≤1500 字符 |
| `aspect_ratio` | 否 | `1:1` | `1:1` `16:9` `4:3` `3:2` `2:3` `3:4` `9:16` `21:9` |
| `width` / `height` | 否 | — | 512–2048 且为 8 的倍数；**仅 `image-01`**。与 `aspect_ratio` 是同一件事的两种拼法 |
| `n` | 否 | 1 | 1–9 |
| `response_format` | 否 | `url` | `url` / `base64`；**URL 24 小时过期** |
| `seed` | 否 | — | 复现用 |
| `prompt_optimizer` | 否 | false | 服务端改写 prompt |
| `aigc_watermark` | 否 | false | 水印 |
| `style` | 否 | — | **仅 `image-01-live`**：`style_type`（`漫画`/`元气`/`中世纪`/`水彩`）+ `style_weight` (0, 1]，默认 0.8 |
| `subject_reference` | 否 | — | 参考图数组，见下 |

`subject_reference[]`：`{type, image_file}`。`type` **只有 `character` 一个
取值**；`image_file` 是公网 URL 或 base64 data URI，JPG/PNG ≤10 MB，文档建议
正面单人肖像。

### 3.2 这不是图生图

`subject_reference` 是**主体参考**，不是编辑：它把参考图里的**人物**带进一张
新生成的画面，端点没有任何字段表示「改这张图」。喂一张风景图要求调色会
正常返回，返回的东西与输入无关——这条 wire 上不存在「编辑」这个操作。

### 3.3 响应

```json
{
  "id": "...",
  "data": { "image_urls": ["..."] },      // 或 image_base64，取决于 response_format
  "metadata": { "success_count": 1, "failed_count": 0 },
  "base_resp": { "status_code": 0, "status_msg": "success" }
}
```

**两层失败**：`base_resp.status_code != 0` 是请求级失败；
`status_code == 0` 但 `success_count == 0` 是**逐图**失败（通常是审核）。
只看前者，后者的症状就只是「结果为空」。

**`success_count` / `failed_count` 实际是字符串**（样例里是 `"0"` / `"3"`），
尽管字段描述写的是整数。按数字类型判会静默永不命中 —— 两种拼法都要认。

## 4. V1 — 视频任务面（v2，仅异步）

### 4.1 创建：`POST /v2/video_generation`

2026-10-27 重新核对：[使用指南](https://platform.minimax.cn/docs/guides/video-generation.md)、
[创建 API](https://platform.minimaxi.com/docs/api-reference/video-generation-v2-create.md)。
指南当前只列 H3 / Max，详细 API 另列 Highspeed / Lite；按详细 API 区分型号：

| 模型 | 分辨率 | 整数秒数 |
| --- | --- | --- |
| `MiniMax-H3` | `768P` / `2K` | 4–15 |
| `MiniMax-H3-Highspeed` | `768P` | 4–15 |
| `MiniMax-H3-Lite` | `480P` / `768P` | 4–15 |
| `MiniMax-H3-Max` | `480P` / `768P` | 5–15 |

`model`、`content`、`resolution`、`duration` 必填。所有场景必须有一个**非空**
text 项，最多 7000 Unicode 字符。

`ratio`：`adaptive` / `21:9` / `16:9` / `4:3` / `1:1` / `3:4` / `9:16`。
纯文本必须指定固定比例，首尾帧模式恒为 adaptive。参考模式可选自适应，
**Lite 参考模式必须固定比例**。API 的 content
组合说明与指南均允许单独尾帧；同页 role 字段仍写“成对”，存在文档内部不一致，
此处按明确列举的输入组合支持单独尾帧，尚未付费实测。

媒体 URL 嵌套于同名对象，role 与 type 平级：

```json
{"type":"image_url","image_url":{"url":"..."},"role":"reference_image"}
{"type":"video_url","video_url":{"url":"..."},"role":"reference_video"}
{"type":"audio_url","audio_url":{"url":"..."},"role":"reference_audio"}
```

`first_frame` / `last_frame` 属于帧模式，各最多一张，与三种 reference role 互斥。
参考图片最多 9 张、视频最多 3 段、音频最多 3 段，混合总计最多 12 个文件。
图片单个 ≤30 MB，视频 ≤50 MB，音频 ≤15 MB；图片/视频宽高 256–5760，宽高比
0.4–2.5。视频/音频每段 2–15 秒，分别累计 ≤15 秒；视频帧率 23.976–60。
图片 JPG/JPEG/PNG/WEBP/HEIC/HEIF；视频 MP4/MOV、H.264/H.265（内嵌音频 AAC/MP3）；
音频 WAV/MP3。请求体最终 JSON ≤64 MB，Base64 膨胀也计入；官方支持公网 URL、
`mm_file://` 与 data URI。

Max 可选 `extra.prompt_expansion_mode`：`disabled` / `balanced` / `quality`，
默认 `balanced`，不是 `balance`。其他可选项：`callback_url`（3 秒 challenge 回显）、
`aigc_watermark`（默认 false）。

成功响应：`{"task_id":"424010985738629"}`。

### 4.2 查询：`GET /v2/query/video_generation/{task_id}`

task_id 在**路径**里。响应包一层 `task`：

```
task: {
  id, model, status: queued|running|succeeded|failed|cancelled,
  error: {code, message},          // 仅 failed
  created_at / updated_at,         // Unix 秒
  content: { url,                  // 视频下载直链，仅 succeeded
             prompt },             // 仅 h3_context_ir 任务（modality=text）
  resolution, duration, ratio,
  usage: { total/input/output_seconds, input_image_count,
           input_audio_seconds, total/prompt/completion_tokens },
  task_type: generation|h3_context_ir|regeneration,
  modality: video|text
}
```

- **结果是直链** `task.content.url` —— v1 时代「file_id → files/retrieve
  换 URL」的二段式已废除。链接有时效（未给具体时长），及时下载转存。
- **任务记录仅保留 7 天**（单查与列表都受限）。
- 指南示例建议 10 秒轮询。

### 4.3 列表：`GET /v2/query/video_generation`

分页 `page_num`（1 起）/ `page_size`；过滤 `filter.status` /
`filter.task_ids`（可多值）/ `filter.model` / `filter.task_type`。
响应 `{items: [task…], total}`，total 也只数最近 7 天。

### 4.4 取消/删除：`DELETE /v2/video_generation/{task_id}`

一个端点按状态自动分派，响应 `{task_id, action, status}`
（action = `cancelled` | `deleted`）：

| 任务状态 | 行为 |
| --- | --- |
| `queued` | 取消（**不扣费**） |
| `succeeded` / `failed` | 删除记录 |
| `running` | **不可操作**（报错）—— 跑起来就停不下 |
| `cancelled` | 不可操作 |

## 5. 模型 × 协议矩阵

| 模型 | C1 | C2 | I1 | V1 |
| --- | --- | --- | --- | --- |
| `MiniMax-M3`（1M 上下文，唯一多模态输入） | ✅ | ✅ | — | — |
| `MiniMax-M2.x` 全家（纯文本+工具） | ✅ | ✅ | — | — |
| `image-01` / `image-01-live` | — | — | ✅ 唯一 | — |
| `MiniMax-H3` / `-Highspeed` / `-Lite` / `-Max` | — | — | — | ✅ 原生 |

chat 两面模型 id **完全一致** —— 选面不改变可用模型，只改变路径、
thinking 默认值、错误信封和参数细节。

### 5.1 模型列表端点只覆盖 chat

两个 chat 面各自带一个列表端点，**没有第三个**：

| 端点 | 协议 | 返回 |
| --- | --- | --- |
| `GET /v1/models` | OpenAI 兼容 | M 系 chat 模型（官方示例：`MiniMax-M3`、`MiniMax-M2.7`、`MiniMax-M2.5`） |
| `GET /anthropic/v1/models` | Anthropic 兼容（带 `limit` / `after_id` / `before_id` 分页） | 同上 |

`image-01` / `image-01-live` / H3 四型号不由这两个 chat 列表完整覆盖：
兼容层枚举的是兼容层，而这些媒体模型存在于私有的 `/v1/image_generation`
与 `/v2/video_generation` 上，那两条 wire 在 OpenAI/Anthropic 的模型对象里
没有对应词汇。

`/v2` 上没有 `models`，也不提供 chat 接口。

## 6. 对接注意事项（实现 checklist）

1. 错误解析按端点分三套（§0）：C1/I1 看 `base_resp.status_code`（成功也有，
   0 才是成功）；C2/V1 看 HTTP 状态码 + error 对象，且两者的 type 词表不同。
   I1 还多一层 `metadata.success_count`（§3.3）。
2. **thinking 默认值两面相反**：C1 不发 `thinking` = 开（adaptive），
   C2 不发 = 关。跨面迁移一个模型，思考行为会静默翻转。
3. V1 的 `resolution` 与 `duration` 是**必填**，没有服务端默认 ——
   客户端必须有自己的缺省值。
4. 首帧/尾帧/参考素材不是独立字段，是 `content[]` 项上的 `role` 标注。
5. 视频结果直链有时效且任务记录 7 天即清 —— 下载要当场做；轮询超过 7 天的
   task_id 得到的不是 FAILED 而是查无此任务。
6. 取消只对 `queued` 有效，`running` 停不下来 —— 「取消任务」的 UI 语义
   要按这个降级（本地放弃 ≠ 上游停止计费）。
7. `MiniMax-M3` 与 `MiniMax-H3` 只差一个字母，一个是 chat 一个是视频 ——
   按前缀分类模型 id 时要精确到 `-H` / `-M`。
8. C1 面 `stream_options.include_usage` 是拿到流式 usage 的前提（同 OpenAI
   官方语义，这家实现了它）。
9. I1 的 `subject_reference` 是主体参考不是编辑（§3.2）；把它接到「图生图」
   按钮上，用户会得到一张与输入无关的图而没有任何报错。
10. V1 的 `resolution` / `duration` 必填、`ratio` 在纯文本时必须显式，
    客户端显式提供必填项与场景适用的比例；不能把有素材时的 adaptive 默认套给纯文本。
11. 四条 wire 没有公共前缀（§0）：`/v1`、`/anthropic/v1`、`/v2`。
    渠道只存一个地址，另外三条得推导出来。**chat 面自己也要推导**：用户照
    视频文档填 `…/v2` 是常见操作，这时只有不推导 base 的通用协议会 404。
12. 模型列表端点只枚举 chat（§5.1）——图像和视频的模型必须由客户端自带
    目录补进去，否则用户只能背 id 手输。

## 7. 云端视频实测与限制

**实测**（2026-08-29，用户账号，`api.minimaxi.com`）：V1 视频面的
**创建 → 轮询 → 取结果**整条链路跑通（`MiniMax-H3`，**首帧 + 尾帧**模式）。
被这一次确认的：

1. **§4.1 的媒体项嵌套形状** ——
   `{"type":"image_url","image_url":{"url":…},"role":"first_frame"}`。
   这是 2026-08-29 复核时改对的那处，改之前写的是平铺的 `url`。
   **它的失败模式是静默的**：平铺形状照样被解析器接受、任务照样成功、
   照样计费，只是生成时当没附图——所以"跑通了"这句话在这条上的判据不是
   HTTP 200，而是**出片确实遵守了首尾帧**。
2. `role` 与 `type` 平级、`first_frame` / `last_frame` 两个拼写，以及同一个
   `content[]` 里放两个媒体项。
3. 媒体项旁边那个**必须存在**的 text 项（纯图生视频也要给）。
4. `ratio: adaptive` 在带媒体时不被替换的那条分支。
5. `resolution: 2K` 被接受，结果直链可下载。未记录输出的实际像素数。

**这次未覆盖**：

- 纯文生视频的固定比例、首尾帧与参考素材混用。
- `reference_image` 这个 role 本身。
- **§4.4 的取消（DELETE）**。要在 `queued` 窗口内点中才走得到，且只对 `queued`
  有效（§6.6）。
- `768P` 档和 `mm_file://` 引用。
- I1 图像面，包括 `subject_reference` 能否给多于 1 张（文档只说
  `type: character`，没给数量上限）。

## 8. V2 — 本地自托管视频面（SGLang H3-Base API）

> 来源：SGLang cookbook（`docs/cookbook/diffusion/MiniMax/MiniMax-H3.mdx`）
> 与 MiniMax 官方 local-deploy-h3 指南（2026-08-29 摘录）。**未实测** ——
> 本节全部是纸面接法，样例逐字来自 cookbook。

MiniMax H3 的开源权重（H3-Base，只放出 FL2VA 与 Ref2VA 两个 checkpoint
变体，768p；2K 与 Context-IR 是云端专有组件）经 SGLang 自托管后暴露的
API。**与 §4 的云端 V1 面不是同一条 wire**：路径形状是 Sora 式的
`/v1/videos`，但请求体和状态词表都是它自己的。LM Studio / Ollama 这类文本
LLM 运行时跑不了它——官方本地路线只有 SGLang 和 ComfyUI（后者是 workflow
不是 REST）。

许可注意：开源权重的社区许可证**排除美国/欧盟/英国/韩国**的本地部署。

### 8.1 端点

quickstart 默认 `http://127.0.0.1:30010`，无鉴权（官方建议公网暴露前加
认证反代）：

```
POST /v1/videos               → {id}（异步任务）
GET  /v1/videos/{id}          → {status: pending|…|completed|failed}
GET  /v1/videos/{id}/content  → 成品 MP4（多输出时 ?variant=N，0 起）
GET  /health                  → 预热完成前 503
```

### 8.2 提交体（JSON，不是 ① 的 multipart）

cookbook 的 t2va 样例（逐字）：

```json
{
  "model": "MiniMaxAI/MiniMax-H3",
  "prompt": "…",
  "seconds": 5,
  "task": "t2va",
  "conditions": [],
  "target": { "short_edge": 768, "aspect_ratio": "16:9", "duration_seconds": 5.0 },
  "num_outputs_per_prompt": 1,
  "num_inference_steps": 50,
  "flow_shift": 12.0,
  "audio_flow_shift": 3.0,
  "seed": 1101
}
```

- `model` 是 **HuggingFace 仓库路径**（`MiniMaxAI/MiniMax-H3`），不是云端的
  `MiniMax-H3`。
- `task`：`t2va` / `fl2va`（首尾帧）/ `ref2va`（参考素材，V2V 也走它，
  没有独立的 v2v 值）。
- `conditions[]` 项：`{type, uri, role, frame_index?}`。首尾帧
  `role: "keyframe"` + `frame_index` 0 / -1（只允许 `[0]`、`[-1]`、
  `[0,-1]` 三种组合）；参考素材 `role: "reference"`，无 frame_index。
  `type` 可为 `image` / `video`（无声或不确定有声）/ `video_audio`
  （必须有声）/ `audio`；视频参考另有 `start_time_seconds`。
- **`uri` 只有 `file:///path` 一种形式**——服务器本地路径，没有 URL、没有
  base64。这决定了客户端与服务同机（或共享文件系统）才能带参考素材。
- `duration_seconds` 4–15；`short_edge` 只有 768 被验证（放出的质量配方）；
  `aspect_ratio` `"auto"`（跟随输入）或显式比例。
- `num_inference_steps: 50` / `flow_shift: 12.0` / `audio_flow_shift: 3.0`
  是放出配方的常量，cookbook 每个样例都带。

### 8.3 轮询与结果

轮询体只有 `{id, status}` 级别的信息，**没有视频 URL**——成品固定在
`/content` 子端点。终态是 **`completed` / `failed`**（进行中的拼写 cookbook
没给全，poll 按"非终态即继续"处理）。注意 `completed` ≠ §4 的
`succeeded`：认错词表的轮询器不报错，永远显示"处理中"。

**未实测**。仍需核对任务 ID 是否带 `video_` 前缀、进行中状态的拼写、
H3-Base 服务是否提供 `GET /v1/models`，以及能否省略 `seed`。
