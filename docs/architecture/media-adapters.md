# 媒体模型接入与验证边界

路由规则见[三层架构](llm-three-layer.md)，参数和别名见[生成参数](generation-parameters.md)，
结算规则见[媒体计费](media-accounting.md)。以下记录工作台与协议之间的转换和限制。
供应商文档、实测请求和响应保留在各自的 API 参考中。

## MiniMax

[MiniMax 协议](../api/minimax.md)区分云端四个接口与本地 SGLang。
`Vendors.minimax` 和 `Vendors.minimaxAnthropic` 分别使用 OpenAI 与 Anthropic
兼容对话，两者都提供 `MiniMaxImagesProtocol` 和 `MiniMaxVideoProtocol`。
[`minimax_payload.dart`](../../lib/services/llm/protocols/minimax_payload.dart)
从渠道路径推导各接口地址。模型发现用 `unlistedModels` 补入两款图片模型和四款云端 H3，
保留上游顺序，按 ID 忽略大小写去重。图片接口只发一张主体参考图。

### 云端 H3

- 四个型号使用各自的[能力表](../../lib/services/llm/generation/profiles/minimax_profiles.dart)。
  默认 768P、5 秒。纯文本和 Lite 参考模式默认 16:9，首尾帧用 adaptive。
  分辨率按供应商档位显示，不承诺具体像素。明确给出的无效参数和帧与参考素材混用均拒绝提交。
- 工作台使用本地文件。视频、音频按角色持久化，兼容旧的路径列表，绕过图片压缩和图片计数。
  发送前检查格式、尺寸、时长、帧率、数量和最终 UTF-8 JSON 大小。MP4/MOV、WAV、MP3 使用本地解析器，
  HEIC/HEIF 依赖引擎解码。无法读取时拒绝提交，不自动上传或删减素材。
  远程 URL、`mm_file://` 选择器、回调、水印、Context-IR 和 regeneration 未在工作台开放。
- [视频执行器](../../lib/services/tasks/execution/video_generate_executor.dart)使用有截止时间的
  7–20 秒退避轮询。[取消](../../lib/services/llm/protocols/minimax_video_protocol.dart)
  先查状态，仅对 `queued` 发 DELETE，避免删除已结束任务的记录。查询与删除之间仍可能发生状态变化。
- 2026-08-29 实测确认渠道地址推导、提交、轮询结果映射和下载。2026-10-27 的
  [H3 合约测试](../../test/services/llm/minimax_h3_contract_test.dart)使用本地 HTTP 服务和合成媒体，
  未重新调用付费接口。

### 本地 H3-Base

[`MiniMaxH3BaseVideoProtocol`](../../lib/services/llm/protocols/minimax_h3_base_video_protocol.dart)
使用独立的 `minimax-h3-base` 预设，默认 `http://127.0.0.1:30010/v1`，密钥可选。
本地目录使用 `MiniMaxAI/MiniMax-H3`，不混入云端型号。时长 4–15 秒，无分辨率选择器，
不发 seed。该接入限于 SGLang，不包含 ComfyUI。

本地协议遇到混合素材时保留帧并警告丢弃参考图。附件经 `Uri.file` 转成服务端可读路径，
只有字节时先写临时文件，服务端必须共享文件系统。轮询需识别 `completed`。
[请求体测试](../../test/services/llm/minimax_h3_base_payload_test.dart)仅验证本地构造，
尚未对真实服务验证模型列表、任务 ID、状态与 seed 缺省行为。

## DashScope

[百炼协议](../api/qianwen-bailian.md)的六个接口在 `dashscope-api` 和 `dashscope-native`
下均可使用。对话可选 OpenAI、DashScope 原生或 Anthropic 兼容接口。
前两者用 `StreamingToolCallAccumulator` 合并增量与累积工具调用，按块重置超时。
原生路径推导保留工作空间域名。

### Qwen 和 Wan 生图

- Qwen 使用原生同步接口，Wan 另有异步提交与轮询。两者都显式发 `n: 1`。
  没有接入 Qwen 的 OpenAI 兼容生图接口、组图、调色板、框选编辑、图片 seed 或 Qwen 负向提示词。
- 现代 Qwen 选「自动」省略 `size`，不预估固定计费档。1K、2K 控件换算为具体像素，
  自定义值保留面积和比例校验，无强制 16 像素步长。旧版 edit-plus/max 和未知别名保留计算默认值，
  基础版 edit 不发尺寸。计费优先使用返回的 `output_width` 和 `output_height`。
- Qwen 3.0 / Pro 支持提示词改写、增强、思考与水印。编辑禁用 agent 模式，关闭改写时省略增强与思考。
  Wan 默认 1K，预设见[尺寸规则](../../lib/services/llm/image_size_rules.dart)。
  Pro 编辑同步和异步都拒绝 4K 或总像素超过 2048² 的尺寸。仅文生图发思考选项。
  旧队列中未指定的 Wan 改写选项可兼容，显式开关需修正后提交。
- 2026-10-18 的图像适配复核使用本地测试与渲染。后续尺寸和参考图校验见[计划台账](../plans/README.md)。

### Wan 3.0 视频

首尾帧和参考素材互斥。支持图片、视频和音频参考，工作台未开放 file/link。
提示词上限 20,000 个 Unicode 码点，有首帧或参考图时允许留空。普通生成默认 5 秒，
可选智能时长 -1。未指定 seed、水印时省略对应字段。关闭音频不降低估价。

编辑和延长把源视频放在第一个 `reference_video`，内部 `videoTask` 不上行。
默认智能时长和 adaptive 比例，允许修改比例。提示词必须非空。
[`composeDashScopeIntentPrompt`](../../lib/services/llm/protocols/dashscope_payload.dart)
只在缺少中英文意图词时附加编辑或延长方向，允许预览和插入，不覆盖历史，拼接后复验长度。
结算分别记录输入和输出秒数，只有缺少 `output_video_duration` 时才用 `duration`，以 `SR` 归一输出规格。

### 素材上传与复用

[上传前](../../lib/services/llm/protocols/dashscope_upload.dart)先验证整批素材并保存私有临时副本。
纯图片走内联，有音视频时图片一起上传。上传遵守授权、代理和取消设置。
只有最终 synthesis 请求触发 body-sent 回调，已接单任务恢复只轮询。提交后清理本地副本，
临时 URL 和 policy 不落盘，重试重新获取。

- 普通渠道使用北京或新加坡临时 OSS，只有出现 `oss://` 素材才加解析头。
  保留工作空间或自定义网关地址，不跨区域或计费渠道回退。
- Token Plan 走 [files](../../lib/services/llm/protocols/dashscope_files.dart)。渠道
  `routes.mediaUpload` 单独保存上传端点（默认 `https://dashscope.aliyuncs.com/api/v1`）和普通 Key。
  缺少配置或配置官方新加坡上传域名时先拒绝。自定义网关须支持 files。
  普通 Key 只用于列举、上传和查询，套餐 Key 只用于生成和轮询。上传凭据不写入任务参数或日志。
- 每页 100 条，至多 100 页。按大小与 MD5（十六进制或 Base64）匹配，再按 ID 复查并刷新下载地址。
  跳过已删除或内容变化的候选，未命中才上传并复核。查询失败不触发上传。
  按端点和凭据摘要在进程内串行处理，跨进程或设备无法保证去重。
  GET 遇 429 最多重试两次，可取消等待，Retry-After 超过 30 秒时报错。上传助手不自动重试 POST。
  远端文件保留供在途和后续任务使用，不缓存签名 URL。

2026-11-19 的本地测试覆盖上传、取消、凭据隔离、旧任务、延长方向与输入输出独立计费。
同日的[真实请求记录](../api/qianwen-bailian.md#6-v1--视频异步任务仅异步)区分 OSS 失败与 files 成功样本。
另以禁止 POST 的只读测试连续复用两次，含一次 GET 429 恢复。首帧固定比例、延长拼接与短时长边界、
英文方向、智能时长用量、MOV PCM/ALAC 和其他区域账号仍需单独验证。

## Seedream

[方舟与 BytePlus](../api/volcengine-ark.md)共用 Ark 渠道，按平台配置地址和密钥。
BytePlus ID 需手动添加。无法识别的端点 ID 可选 `seedream50Pro`，中转别名 `Seedream5.0pro`
按 Pro 识别，实际发送原始 ID。2026-10-18 的[能力](../../test/services/llm/seedream_capabilities_test.dart)
与[路由](../../test/services/llm/seedream_routing_test.dart)复核涵盖别名、档位映射和输出参数，
未增加 Flash 支持或付费调用。

- 工作台提供档位和比例映射，不提供任意像素或坐标编辑器。Pro 透明编辑要求一张带透明通道的参考图，
  输出 PNG。拆分选「自动」时省略 `size`，选档位时重采样。底图与图层按顺序保存，
  `image_layers` 记录层号、名称、描述和绝对边框，画布据此还原并导出合成图。
- 仅方舟直连的 5.0 lite、4.5、4.0 启用流式逐张落盘，中转和 5.0 Pro 同步。
  首块按单图期限等待。2026-09-18 套餐实测经任务队列和 `LLMService.requestStream` 生成两张
  5.0 lite 2K 图片，分别在 27.9 秒和 48.4 秒保存，48.5 秒完成，均为 2848×1600 JPEG。
- `billed_image_count` 优先于下载张数，`input_image_count` 优先取上游原始张数，
  免费额度由 `fee_groups.input_free_units` 扣除。逐层按像素结算仍需另行验证。
  方舟对话沿用默认 `reasoning_effort` 写法，关闭发 `none`，不回传 `encrypted_content`。
