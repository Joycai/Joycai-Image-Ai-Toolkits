# Nano Banana 3 操作 UI 设计与落地记录

状态：**放大和独立抠图 / 拆分工作屏已实现**。放大首片（分支
`codex/nb3-upscale`）按 §2.1 推荐落地为全行 `AppDropdown`，输入收敛、结果约束和 CTA
已进真实工作台（`build/ui-screenshots/workbench_*_nb3Upscale*.png`）。蒙版和 SVG 仍仅设计。

### 2026-12-10 · 独立「抠图 / 拆分」工作屏（Flutter 已实现，Vertex 线上冒烟通过）

[交互原型](2026-12-nb3-image-processing-preview.html)覆盖本稿中抠图/分割和拆图层的入口与结果流程，
不改已落地的放大入口。工作台模式为「图像 → 抠图 / 拆分 → 视频」，独立屏内分三种处理方式：

- **抠图**：选一张原图，描述要保留的对象，输出一张透明 PNG。
- **分割**：同一张原图填写多个对象，逐项检查并导出透明 PNG；不假定上游必须一次返回全部对象。
- **拆图层**：第 0 层为补全背景，前景层可命名；支持单层检查、合成预览与逐层导出。
- **模型**：右侧处理配置提供模型下拉，按当前处理方式筛选已配置模型，同名模型附渠道名。
  各模式记住自己的选择；没有可用模型时提示并禁用提交与重跑。
- **重跑与确认**：局部重跑以当前对象或图层为范围，先比对当前版本与候选，显式采用后才替换；
  不动原图或其他结果。整图重跑同样先产生候选。切换来源与模式保留各自的结果。
- 桌面为左来源、中预览和结果、右配置；窄屏折叠为来源、预览/结果、配置顺序。
- HTML 原型只使用内置素材。Flutter 实现走模型逐项编辑，使用图片内容验证透明度与画布比例。
  Vertex global `generateContent` 合成图冒烟通过；其他线路和真实素材的对齐质量未验证，见 [NB3 API](../api/nano-banana-3.md#cutout-segmentation-and-layer-workspace)。

下文 §2–§8 保留初稿范围；抠图、分割和拆图层的入口和交互以上方独立工作屏为准。

依据 `joycai-ui-design` skill 与 `docs/architecture/ui-design-workflow.md`。视觉权威是仓库维护的
design-tokens 规范与真实 Flutter 渲染（`docs/plans/2026-12-nb3-baseline/`），**无**历史 Claude Design
原帧（不可用，未声称原帧对齐）。

协议事实见 [`../api/nano-banana-3.md`](../api/nano-banana-3.md) 与
[`../api/gemini-interactions.md`](../api/gemini-interactions.md)。操作顺序按用户决策：
**放大 → 抠图/分割 → 图层拆分 → 蒙版 → SVG**。

## 0. 基线与先例

基线渲染（已保存在 `docs/plans/2026-12-nb3-baseline/`，本轮未改 UI，故仍代表现状）：

- `generation_1440_light_zh.png` / `generation_1440_dark_zh.png` — 图像参数面板画廊。
  **关键先例**：`doubao-seedream-5-0-pro` 卡已有「任务」分段控件（生成 / 拆图层 / 透明编辑），
  并按任务显隐字段（透明编辑要求带透明通道的原图、拆图层不用宽高比）。NB3 操作沿用这一形态。
- `generation_390_light_zh.png` / `generation_834_light_zh.png` — 手机/平板单列堆叠，分段控件在窄宽完整可见。
- `workbench_desktop_light_sizePicker.png` — 尺寸选择 sheet（放大目标分辨率复用其档位形态）。
- `workbench_desktop_light_multiOutputs.png` — 多输出配置卡（每个输出独立选模型/参数/任务）。

复用既有结果 UI：Seedream 拆图层的 `ImageLayer` 堆叠结果（z-order、逐层保存）已存在，NB3 图层拆分直接复用。

## 1. 用户任务与摩擦

艺术家/设计师拿到一张图后想继续加工：放大到更高分辨率、把主体抠成透明 PNG、拆成可单独编辑/做视差的
图层、用蒙版限定编辑区域、或产出可编辑的分层 SVG。今天这些只能靠手写 prompt 碰运气，且结果形态
（多层、SVG、蒙版叠加）没有专门的呈现。摩擦：① 没有显式「操作」入口，用户不知道模型能做什么；
② 不同操作的输入要求不同（放大要原图不要 prompt、蒙版要二值掩膜），混在一个通用表单里容易填错；
③ 多层/SVG 结果被当成普通单图，丢失结构。

改进：给 NB3 一个显式「任务」选择，按任务收敛输入与结果呈现，复用 Seedream 任务控件与拆图层结果 UI。

## 2. 信息 hierarchy 与动作

### 2.1 任务选择（主控件）

NB3 图像卡顶部加「任务」选择，六个值：`生成`（默认，现状）、`放大`、`抠图`、`拆图层`、`蒙版`、`SVG`。

- **控件形态（推荐）**：`AppDropdown` 单控件列六项，全宽度一致。理由：六项超出 `AppSegmentedControl`
  的舒适宽度（Seedream 三项才用分段），下拉保持一个控件、一个无障碍名、窄宽不溢出。这是对 Seedream
  三分段的**有据偏离**，记入 design-tokens 备注。备选：桌面分段（生成/放大/抠图/拆图层）+ 溢出
  `AppGlassMenu`（蒙版/SVG），手机下拉——若用户偏好分段观感可切换，但需两套渲染与降级测量。
- 位置：参数卡内「任务」行，与 Seedream 任务行同位；多输出配置里每个输出独立选任务。
- 选中态用 `AppAccent`（`accentTint`/`onAccentTint`），未选 neutral；不新增 glass。
- 仅 NB3（`geminiImageV3` 且支持操作的模型）显示任务行；其它模型隐藏（现状不变）。不支持的模型
  通过 dispatcher schema 判定，控件不出现而非禁用一堆项。

### 2.2 按任务的输入收敛

| 任务 | 必需输入 | 显示/隐藏 | 输出约束 |
|---|---|---|---|
| 生成 | prompt（+可选参考图） | 现状全部字段 | 现状 |
| 放大 | 参考图 1–14 | 目标分辨率段（2K/4K/8K）；宽高比**锁定随原图**+说明；prompt 隐藏；思考隐藏 | 保持构图/比例 |
| 抠图 | 参考图 + prompt（描述要隔离的对象） | 拥挤场景「视觉标记」开关（可选） | 强制 PNG + 透明背景（说明文案） |
| 拆图层 | 参考图 + prompt（逐层命名） | 层数控制（3–6） | 强制 PNG；layer 0 = 补全背景，1–N 前景 |
| 蒙版 | 参考图 + 二值掩膜 PNG + 编辑 prompt | 掩膜预览叠加开关；掩膜草稿未保存标记 | 白像素内编辑，其余保留 |
| SVG | prompt（+可选参考图） | 无尺寸/比例（SVG 自适应） | 分层 SVG + 扁平 PNG 预览 |

- 必填缺失 → 主提交按钮禁用 + 行内提示（如「放大需要至少一张原图」），不靠颜色单独表意。
- 互斥约束本地先拒：`透明 + JPEG`（沿用 `transparentJpeg`）；蒙版非二值/尺寸不符 → 行内错误。
- 宽高比锁定、强制 PNG 等用既有「说明 caption」形态（参考 Wan 参考比例的固定比例说明）。

### 2.3 结果呈现

- 放大/抠图：标准图像结果（抠图为透明 RGBA，棋盘底纹沿用现有透明预览）。
- 拆图层：复用 Seedream `ImageLayer` 堆叠结果卡（z-order、逐层保存、视差预览入口）。
- 蒙版：结果 + 掩膜叠加切换（叠加用现有 media overlay 语义色，不随 accent）。
- SVG：结果卡提供「下载 SVG」+「下载 PNG 预览」两个次级 `AppButton.secondary`；SVG 作为新文件类型
  进入文件浏览/下载（图标沿用现有矢量/文件词汇）。

## 3. 状态

- **空**：操作需原图而未选 → 提交禁用 + 提示；SVG/生成无 prompt 同理。
- **运行**：任务队列现有状态；拆图层/4K/8K 走 `longRunning` 抬超时（现状 5min，NB3 复杂多层可数分钟，
  文案提示「可能数分钟」）；运行中可取消。
- **错误/重试**：本地互斥先拒（不发请求）；上游 400 行内显示；重试沿用队列。
- **选择/禁用**：任务选中态键盘可达；不支持模型不显示任务行。
- **未保存**：蒙版草稿离开前提示（沿用现有未保存编辑形态）。

## 4. 组件/token/无障碍/四语

- 复用 `widgets/ui`：`AppDropdown`/`AppSegmentedControl`/`AppSwitch`/`AppButton`/`AppTextField`；
  `AppRadius`/`AppSpace`/`AppSize`/`AppType`/`AppMotion`；不新增本地样式常量、不新增 glass。
- 内容/表单不透明；glass 仅控制层，预算不变（全宽 ≤1、可见 ≤3）。
- 键盘：任务下拉/分段为命名按钮，选中项 Tab 可达，激活不重复 `onChanged`；蒙版叠加开关单一 Switch 语义。
- 触控目标 ≥ 现有标准；窄宽单列堆叠、主提交保持可达（沿用 workbench 滚动列/drawer/sheet）。
- 四语（en/zh/zh_Hant/ja）：任务名、提示、caption、结果按钮、错误文案；检查长标签（ja/zh_Hant）不溢出。

## 5. 服务端会话开关（P2 预览，仅设计）

Interactions 线路的模型编辑器「行为与扩展」卡加「服务端会话」`AppSwitch`，默认**关**，仅
`geminiInteractions`/`geminiInteractionsImage` 线路可见。hint 说明：开启后历史由服务端保存
（`store:true` + `previous_interaction_id`），关闭则应用自存历史（现状 `store:false`）。属 P2，本轮不实现。

## 6. 验收标准（实现轮用）

1. 390/834/1024/1440 × light/dark 渲染任务行与六个任务的输入收敛，无溢出；zh/ja/zh_Hant 长标签检查。
2. 任务切换正确显隐字段；必填缺失禁用提交；互斥本地先拒。
3. 拆图层结果复用 `ImageLayer` 堆叠；SVG 双下载；蒙版叠加切换。
4. 任务控件键盘可达、单一语义名；触控目标达标；reduced motion/effects 不回归。
5. 四语文案齐备；`component_gallery_test` 八主题 × 双亮度（若动 accent/共享控件）。
6. 三道门（format/analyze/`flutter test -x screenshots`）+ 行为 widget 测试。

## 7. 影响文件（实现轮，本轮不动）

参数注册表与 `generation_params` 面板、`geminiImageV3`/新 NB3 任务 profile、task executors、
`ImageLayer` 结果复用、SVG 文件类型处理、l10n 四语、design-tokens 备注（任务控件偏离）、
`docs/api/nano-banana-3.md` 操作落地。

## 8. 待用户决策

- 任务主控件：下拉（推荐）vs 桌面分段+溢出。**首片已按推荐下拉实现**（放大），
  原型渲染待用户确认；若改分段+溢出，需两套渲染与降级测量。
- 蒙版编辑的掩膜来源：仅上传二值 PNG，还是内置画笔绘制（后者工作量显著更大，建议 P3+）。
