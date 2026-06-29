# 生图提示词模板

每张图单独生成。根据正文内容替换变量，不要把多张图拼在一起。

提示词融合两层：

1. **五段式骨架**（来自 OpenAI Cookbook 和 fal.ai 的 gpt-image-2 提示词工程）：场景 / 主体 / 细节 / 用途 / 约束。
2. **Ian 风格约束**（来自 ian-xiaohei-illustrations 1.0）：白底手绘 / 小黑 / 红橙蓝批注 / 不要 PPT。

## 第一 50 词规则

gpt-image-2 对 prompt 的前 50 词权重更高。把以下信息前置：

- 视觉 DNA（白底、手绘、小黑）
- 主体（小黑在做什么）
- 主物件

把以下信息后置：

- 颜色细节
- 标注词列表
- 负面约束

## 主模板（标准 16:9 正文配图）

```text
Generate one standalone 16:9 horizontal Chinese article illustration in
the "ian-xiaohei" hand-drawn style.

Scene/context:
Pure white #FFFFFF background, no gradient, no shadow, no paper texture,
no noise, no warm tint. A loose hand-sketched product diagram on a clean
white sheet. Generous whitespace around the main subject (≥35% empty area).

Subject:
小黑 (xiaohei), a small solid-black absurd creature with white dot eyes,
tiny thin legs, blank serious expression, slightly uneven hand-drawn body
shape. Xiaohei performs the core conceptual action: {小黑的具体物理动作}.
Main object(s): {1 个真实主物件或紧凑主物件组}.

Details:
Black hand-drawn line art with slightly wobbly pen lines, not vector-clean,
not heavy-stroke. Sparse hand-written Chinese annotations in red, orange,
or blue (no more than 3-4 short labels total). Color use: black for line
art and 小黑; orange ONLY for main flow / path / arrows; red ONLY for key
warnings or results; blue ONLY for secondary notes or system state.
Composition follows the "{结构类型: Workflow / 系统局部 / 前后对比 / 角色状态 / 概念隐喻 / 方法分层 / 地图路线 / 小漫画分镜}"
pattern but does NOT copy any prior case composition.

Use case:
A Chinese article body illustration, 16:9 horizontal, intended size
1536×864 PNG (host will resize). Single image, no multi-panel collage
unless the chosen pattern is "小漫画分镜".

Constraints (EXACT TEXT verbatim for any Chinese annotation):
Chinese handwritten labels: "{标注词1}", "{标注词2}", "{标注词3}".
No extra text, no duplicate text, no title in the top-left corner,
no structure-type name written on the image, no "流程图" / "常见坑" /
"Workflow" / "系统架构图" header. No PPT-style boxes, no slide-deck
layout, no commercial vector illustration, no cute mascot, no children's
cartoon, no realistic UI screenshot, no app interface, no gradients,
no shadows, no paper texture, no watermark, no logo. Main subject occupies
about 40%-60% of the canvas; keep at least 35% empty white space.
Do not reuse known compositions (no conveyor-belt-with-two-breakpoints,
no xiaohei-pulling-judgment-lever, no xiaohei-funnel-sorter, no xiaohei-
cutting-material-fish, no xiaohei-chained-paths). Invent a fresh visual
metaphor specific to this article.
```

## 五段式插入要点

- **Scene/context**：固定写白底、留白比例和"loose hand-sketched product diagram"，不要让模型自由发挥背景。
- **Subject**：小黑英文别名固定为 `xiaohei`，并配解释 `a small solid-black absurd creature with white dot eyes...`，避免被翻译成 black mascot / black guy。
- **Details**：颜色规则要按"颜色：用途"对应写，不要只写"少量彩色"。
- **Use case**：明确写"Chinese article body illustration, 16:9 horizontal, intended size 1536×864 PNG"。注意 1536×864 是请求尺寸，host 会用 sips 重采样到目标。
- **Constraints**：中文标注用双引号包起来，并加 `EXACT TEXT verbatim`；负面约束按"绝对不要"列表全列。

## 公众号变体的尺寸替换

对应 `wechat-variants.md`，主模板里的 Use case 段落替换：

- 16:9 正文卡（默认）：`intended size 1536×864 PNG`
- 公众号封面 2.35:1：`intended size 2400×1024 PNG`
- 公众号栏头 16:9：`intended size 1536×864 PNG`
- 公众号横向小卡 4:3：`intended size 1536×1152 PNG`
- 小绿书 / 朋友圈方图 1:1：`intended size 1024×1024 PNG`
- 小绿书横滑 4:5：`intended size 1024×1280 PNG`

视觉 DNA 其他段落不变。

## 编辑模板（去标题 / 改字）

去掉左上角误生成的标题：

```text
Edit the provided image. Remove only the handwritten title "{要删除的文字}"
and its underline from the top-left corner. Fill that area with the same
clean white #FFFFFF background, matching the surrounding blank paper.
Preserve everything else exactly: characters, labels, paths, line style,
composition, aspect ratio, and image quality. Do not add any new text or
objects. No watermark, no extra text, no duplicate text.
```

## 编辑模板（增强怪诞感 / 小黑承担动作）

当 QA 发现小黑装饰化时：

```text
Regenerate this illustration with the same core meaning and simple layout,
but make 小黑 (xiaohei) more central to the conceptual action. Xiaohei
should be doing the strange physical work that explains the idea, not
standing beside the diagram. Keep the white #FFFFFF background, hand-drawn
black line art, ≥35% empty space, and the same Chinese annotations. Deadpan
expression, not cute, not mascot. No extra text, no duplicate text.
```

## 多重 reference 编辑模板

如果用户给了 reference 图（需要保留某些元素，只改某处）：

```text
Edit the provided image attached via -i. Change only: {单一明确的变更项}.
Preserve everything else identically: {显式列出 preserve set，包括
小黑姿态、主物件、标注词、颜色用法、留白、画面比例}. No watermark,
no extra text, no duplicate text. Do not add new objects.
```

参考 `gpt-image-2-quirks.md` §4 编辑模式的踩坑规则。
