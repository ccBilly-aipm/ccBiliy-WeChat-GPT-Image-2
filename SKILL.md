---
name: ccBiliy-WeChat-GPT-Image-2
description: |
  通过 Codex CLI 的 $imagegen（gpt-image-2）为中文文章生成 Ian 风格的小黑正文配图。融合 ian-xiaohei-illustrations 1.0 的纯白手绘视觉 DNA、ian-xiaohei-scenes 2.0 的母版锁定 / 质量门 / 候选图迭代机制，以及 gpt-image-2 的五段式提示词工程和踩坑修复。默认按文章认知锚点数量决定出图数（非平均配图），自动写入用户下载目录的 article-slug 文件夹，按文档顺序排序命名。允许在公众号场景下做封面、栏头、正文卡的变体。
when-to-use: |
  用户需要为中文文章、公众号推文、Notion 文档、博客或方法论内容生成"小黑怪诞正文配图"时触发。
  触发词：小黑、怪诞配图、正文配图、文章插图、shot list、配图建议、配图方案、公众号配图、公众号封面、栏头图、去标题改图、改图、Ian 风格、xiaohei、白底手绘、gpt-image-2、$imagegen、Codex 配图。
  输入状态：可以是一段正文、一篇 Markdown、一个主题、一段链接摘要、或仅一个观点句。
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
context: fork
---

# ccBiliy WeChat × GPT Image 2

## 核心定位

把中文文章里的判断、流程、状态、隐喻和处境，转译成一组小黑参与核心动作的 16:9 白底手绘怪诞配图。本 skill 是 Codex Skill，固定使用 Codex CLI 的 `$imagegen`（gpt-image-2）出图，默认走 Mode A 安全模式，再由 host 负责重采样和落盘。

视觉哲学继承自 [ian-xiaohei-illustrations 1.0](https://github.com/helloianneo/ian-xiaohei-illustrations)：

```text
纯白背景 + 黑色手绘线稿 + 留白 + 小黑承担核心动作 + 少量红橙蓝中文手写批注
```

工程哲学借鉴 [ian-xiaohei-scenes 2.0](https://github.com/helloianneo/ian-xiaohei-scenes) 的迭代思路：母版锁定、CRITICAL/STANDARD 双层质量门、Completion States、事实锚定、3 项变异下限、候选图必须先 QA 才能交付。

出图工具链借鉴 [claude-skill-codex-imagegen](https://github.com/JunSeo99/claude-skill-codex-imagegen) 的 Mode A 拆分、五段式 prompt、`sips` 重采样修复 gpt-image-2 的尺寸漂移。

## 与 1.0 / 2.0 的关系

本 skill 不是 1.0 或 2.0 的镜像，而是为"中文文章 → 公众号配图"链路定制的融合版：

| 维度 | 1.0 Illustrations | 2.0 Scenes | 本 skill |
| --- | --- | --- | --- |
| 视觉核心 | 纯白手绘解释图 | 真实物件场景 | 纯白手绘解释图（公众号场景可变体） |
| 适合内容 | 方法论、流程、结构 | 处境、情绪、长卷叙事 | 公众号正文配图 |
| 出图通道 | Codex 内置 image_gen | Codex 内置 image_gen | 固定 `$imagegen`（gpt-image-2），Mode A |
| 落盘位置 | workspace assets/ | workspace assets/ | **用户下载目录** `~/Downloads/<slug>-xiaohei-images/` |
| 数量决策 | 默认 4-8 张 | 默认 4-8 张 | **优先按文章认知锚点判断**，4-8 张为兜底 |
| 质量门 | QA Checklist | CRITICAL + STANDARD + Completion States | 沿用 2.0 双门机制 |

## Before Starting

按任务需要读取 references，不要一次塞满上下文：

- `references/style-dna.md`：视觉 DNA、颜色、文字、禁忌。
- `references/xiaohei-ip.md`：小黑形象、动作库和禁忌。
- `references/composition-patterns.md`：8 种结构类型 + 原创隐喻规则 + 反复刻规则。
- `references/master-selection.md`：母版锁定机制（借鉴 2.0），不变量 / 变异点 / 失败信号字段。
- `references/prompt-template.md`：单张生图提示词模板（融合 ian 风格约束 + 五段式 prompt）。
- `references/qa-checklist.md`：候选图 QA 检查清单。
- `references/wechat-variants.md`：公众号场景变体规格（正文卡、栏头、封面、小绿书横滑）。
- `references/gpt-image-2-quirks.md`：gpt-image-2 踩坑清单（尺寸、透明、文字、CJK、Mode A/B、延迟）。
- `scripts/gen_image.sh`：Mode A 调用脚本，封装 `codex exec` + `sips` 重采样 + 下载目录落盘。

## 开始前必须确认

- 用户提供的是一篇完整正文、一个主题，还是只是一段观点？
- 是否需要先出 shot list，还是直接生图？（"分析 / 思考 / 怎么配图" → shot list；"生成 / 输出 / 做图" → 直接生图）
- 是否要走公众号变体规格（封面 / 栏头 / 小绿书）？默认是 16:9 正文图。
- Codex 是否已经 `codex login` 且 `codex-cli ≥ 0.130.0`？没有就停下，给用户安装提示，不要走到生图。

## Core Flow

### 1. 消化正文与数量决策

先读完用户给的全部正文，**不要边读边切段配图**。提炼：

- 这篇文章在讨论什么核心判断？
- 哪几处是认知锚点（核心判断 / 两个断点 / 输入输出闭环 / 前后对比 / 常见坑 / 状态变化 / 概念隐喻 / 方法分层）？
- 哪些段落只适合文字，不需要图？

**数量决策规则（优先按文档内容，默认作为兜底）**：

| 文章实际认知锚点数 | 出图数量 |
| --- | --- |
| 1 个核心判断 | 1 张 |
| 2-3 个锚点 | 2-3 张 |
| 4-5 个锚点 | 4-5 张 |
| 方法论 / 工作流长文 | 5-8 张 |
| 极长复盘 / 系统设计 | 不超过 9 张 |

**兜底**：当无法明确判断锚点数时（例如观点散文、抒情类），默认 4-8 张。

绝不平均配图，绝不超过 9 张，绝不为了凑数硬画。

完成标记：数量已根据文章内容定下，每张图都对应一个具体认知锚点。

### 1B. 事实锚定（借鉴 2.0）

涉及个人经历、品牌名、公司名、项目名、粉丝数、时间跨度、数字、引用时：

- 只能使用用户输入、用户提供素材或用户明确确认过的事实。
- 用户没有提供的事实，不要从过往案例继承，不要补完。
- 无法确认的内容，用概括性标签替代（"某内容平台"、"某项目节点"）。
- 如果用户要求保留但信息不完整，在 shot list 里标注"待确认"，不要画成确定事实。

完成标记：所有具体事实都能回到用户输入；不能回溯的事实已删除或抽象化。

### 2. 输出 shot list

如果用户说"分析 / 思考 / 怎么配图 / shot list"，先给配图方案。每张写清：

- 序号（用于命名）
- 放在文章哪一段后
- 主题
- 核心意思（一句话）
- 结构类型（来自 `composition-patterns.md` 的 8 种）
- 小黑在做什么
- 真实物件 / 主体物件
- 中文短标注词（2-4 个）
- 母版锚点（来自 `master-selection.md`）
- 为什么这张值得画

如果用户明确说"生成 / 输出 / 做图 / 帮我生成"，不要停下来等确认；但仍必须先在内部完成 2B 母版锁定后再调用脚本。

完成标记：每张候选图都有完整字段，且总数符合 §1 的数量决策。

### 2B. 母版锁定（强制，借鉴 2.0）

每张图在调用 `gen_image.sh` 前必须先填写母版锁定记录。读取 `references/master-selection.md`，从 8 种结构类型里锁定一个作为质量锚点：

必填字段：

```text
母版结构：{Workflow / 系统局部 / 前后对比 / 角色状态 / 概念隐喻 / 方法分层 / 地图路线 / 小漫画分镜}
抽取的不变量：{留白比例 / 主体占比 / 颜色密度 / 小黑动作类型}
当前内容的变异点：{至少 3 项：主物件、空间方向、小黑动作、配件、标签位置、视角}
画面 3 秒读懂句：{一句话能讲清这张图在干嘛}
当前内容适配点：{为什么选这个结构}
要避免的失败信号：{从 qa-checklist.md 里挑 2-3 条最容易踩的}
```

**变异硬要求**：至少 3 项和母版不同。如果主物件和母版相同，空间和小黑动作必须明显不同；如果空间相近，主物件和动作必须明显不同。第一眼像旧案例换字，即失败。

**硬性预算**：

- 只能有一个核心物理动作。
- 最多 1-2 个小配件。
- 最多 4 个短标注，优先 3 个。
- 禁止把主题里的所有名词都画出来（元素清单化）。

完成标记：每张图都有母版锁定记录，已 ≥3 个变异点，已写出 3 秒读懂句。

### 3. 调用 gpt-image-2（Mode A 安全模式）

每张图单独调用，不要拼图。

读取 `references/prompt-template.md` 组装提示词，必须是五段式（场景 / 主体 / 细节 / 用途 / 约束），并嵌入 Ian 风格约束（白底手绘 / 小黑 / 红橙蓝批注 / 不要 PPT）。

调用方式：

```bash
bash scripts/gen_image.sh \
  --prompt "<五段式提示词>" \
  --slug "<article-slug>" \
  --index 01 \
  --shot-title "<short-name>" \
  --aspect 16:9
```

脚本默认走 Mode A：

1. 用 `codex exec --skip-git-repo-check --sandbox workspace-write '$imagegen ...'` 让 Codex 只生图、只打印绝对路径，不做 cp/sips。
2. host 解析 stdout 拿到 `~/.codex/generated_images/<uuid>/ig_*.png` 路径。
3. host 自己用 `sips`（macOS）或 `convert`（Linux）重采样到目标尺寸。
4. host 拷贝到 `~/Downloads/<article-slug>-xiaohei-images/<index>-<shot-title>.png`。

脚本细节见 `scripts/gen_image.sh`，踩坑点见 `references/gpt-image-2-quirks.md`。

**严禁在本 skill 里使用 Mode B（`--dangerously-bypass-approvals-and-sandbox`）**，除非用户明确要求批量并已读过 SECURITY 说明。

完成标记：候选图已经落到下载目录，命名格式正确。

### 4. 候选图 QA（强制）

第一张生成图永远只是候选图，不是交付图。

按 `references/qa-checklist.md` 逐项检查。CRITICAL 项不过则不交付，先重写 prompt 或重生成；STANDARD 项不过可以标注后继续。

重点看：

- 是 16:9 横版且背景接近 `#FFFFFF`。
- 小黑承担核心动作，不是装饰。
- 没有左上角"流程图 / 系统架构图 / 常见坑"等类型标题。
- 元素没有清单化（主题名词全堆进去）。
- 没有机械复刻已有案例。
- 中文标注少、短、可读。
- 3 秒读懂。

失败处理：

- 元素清单化 → 删节点，只保留 1 个核心动作 + 3-4 个短标注，重生成。
- 母版复刻化 → 换主物件 / 空间 / 小黑动作，重生成。
- 文字错字严重 → 减少标注数，重生成。
- 小黑装饰化 → 强调 "小黑承担核心动作"，重生成。
- 左上角标题污染 → 用 `references/prompt-template.md` 里的"去标题编辑提示"局部编辑。

完成标记：CRITICAL 全过；STANDARD 有未过的项已在交付说明里标注。

### 5. 保存交付

**默认落盘位置**（不是 workspace assets/）：

```text
~/Downloads/<article-slug>-xiaohei-images/
```

`<article-slug>` 由文章标题转 kebab-case 得到。如果文章没有明确标题，用主题首句或用户给定的 slug。

**命名规则**：按 shot list 顺序排序，前缀两位数补零：

```text
~/Downloads/<article-slug>-xiaohei-images/
├── 01-{shot-title-slug}.png
├── 02-{shot-title-slug}.png
├── 03-{shot-title-slug}.png
└── ...
```

`<shot-title-slug>` 由 shot list 里的"主题"字段转 kebab-case 得到。所有 ASCII，不要用中文（避免不同操作系统编码问题）。

**冲突处理**：

- 文件夹已存在 → 不覆盖，追加新文件；如果序号也撞了，追加 `-v2`、`-v3`。
- 用户明确要求"覆盖"或"重做" → 才覆盖。

完成标记：所有图已落到下载目录，命名有序，未误覆盖旧资产，交付说明里列出绝对路径和用途。

## 输出口径

生成前：短而准。给数量决策、shot list 摘要、母版锁定。

生成后：

- 一共生成了几张
- 每张图的用途（对应文章哪一段）
- 下载目录的完整绝对路径
- 哪些图最稳、哪些图可能需要再收一轮
- 如果 STANDARD 项未过，列出未过项和迭代方向

不要长篇解释理论，让图先说话。

## Completion States

| 状态 | 含义 |
| --- | --- |
| DONE | 所有图已生成并通过 CRITICAL + STANDARD 全部项 |
| DONE_WITH_CONCERNS | 已交付，CRITICAL 全过，但部分 STANDARD 未过，已标注迭代方向 |
| BLOCKED | 缺少正文 / 主题 / 节点，或 Codex 未登录、版本不匹配，或用户要求的事实无法确认 |

## Quality Gates

### Gate 1：CRITICAL（不过 = 不交付为最终图）

- 每张图都有母版锁定记录和至少 3 个变异点。
- 小黑出现，且承担核心动作；去掉小黑画面不能完全成立。
- 背景接近 `#FFFFFF`，不是米色、纸纹、渐变。
- 16:9 横版（公众号变体另算，见 `wechat-variants.md`）。
- 没有左上角"Workflow / 常见坑 / 系统架构图 / 流程图"等类型标题。
- 中文标注少、短、可读，没有大段解释。
- 不得元素清单化（主题名词全堆）。
- 不得母版复刻化（旧案例换字版）。
- 3 秒读懂；不靠交付说明能讲清的不交付。
- 未授权人名 / 联系方式 / 公司 Logo / 隐私信息不得出现。

### Gate 2：STANDARD（不过 = 标注后可继续迭代）

- 留白比例对齐 ian 风格（≥35% 空白）。
- 主体占画面 40%-60%。
- 颜色克制：橙=主路径、红=重点/问题、蓝=补充/系统状态。
- 小黑形体稳定，不像吉祥物 / 表情包 / 儿童卡通。
- 真实物件不压画面。
- 输出能说明"哪张最稳、哪张需要再收一轮"。

## 公众号场景变体

当用户明确要求"公众号封面 / 栏头 / 小绿书 / 朋友圈卡片"时，切换到对应变体规格。详见 `references/wechat-variants.md`。变体只改尺寸、占比、文字密度，**视觉 DNA 不变**（白底手绘、小黑承担动作、红橙蓝批注）。

## Good vs Bad

**好的：**

> 一个真实物理动作 + 小黑承担动作 + 3-4 个短标注。读者先看到一张白纸上的怪诞草图，1 秒内读懂结构。

**差的：**

> 把观点做成 PPT 流程图，堆很多箭头、模块框、大标题和解释文字，小黑只是站在旁边看。

**差在哪：** 前者靠物理动作和小黑承担动作讲故事；后者靠信息堆叠解释概念。

## Suppressions

- 用户明确提供的个人经历 / 品牌 / 项目名，不算未授权信息，但不要额外补完。
- 母版的"结构类型"可以复用，机械复刻指的是不看当前内容直接照搬旧物件 / 旧布局 / 旧小黑动作。
- gpt-image-2 偶发的轻微中文文字不稳不等于 skill 失败，但必须在交付说明里标注并建议迭代。
- 用户明确要求 Mode B 批量并自担风险时，可临时启用，但必须在交付说明里指出已开启 `--dangerously-bypass-approvals-and-sandbox`。
