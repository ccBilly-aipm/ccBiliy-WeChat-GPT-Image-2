# ccBiliy-WeChat-GPT-Image-2

> 把中文文章里的判断、流程、状态和隐喻，变成一组小黑承担核心动作的白底手绘怪诞配图。
>
> Codex Skill | 固定走 gpt-image-2 | 默认落到下载目录 | 公众号场景变体规格

---

## 这个仓库是什么

`ccBiliy-WeChat-GPT-Image-2` 是一个 Codex Skill，用来指导 Codex 通过 `$imagegen`（gpt-image-2）为中文文章生成 Ian 风格的小黑正文配图，并按文章顺序命名落到用户下载目录。

它不是通用插画 prompt，也不是 PPT 信息图模板。它把三个上游 skill 的好处揉到一起：

- **视觉哲学**继承自 [ian-xiaohei-illustrations 1.0](https://github.com/helloianneo/ian-xiaohei-illustrations) —— 纯白底、黑色手绘线稿、留白、小黑承担核心动作、少量红橙蓝中文手写批注。
- **工程哲学**借鉴 [ian-xiaohei-scenes 2.0](https://github.com/helloianneo/ian-xiaohei-scenes) —— 母版锁定、CRITICAL/STANDARD 双层质量门、Completion States、事实锚定、至少 3 项变异点、候选图必须先 QA 才能交付。
- **出图工具链**借鉴 [claude-skill-codex-imagegen](https://github.com/JunSeo99/claude-skill-codex-imagegen) —— Mode A 安全模式（Codex 只生图、host 负责 cp 和 sips 重采样）、五段式 prompt、gpt-image-2 踩坑修复。

一句话：**让 Codex 给你的中文文章配出一组怪诞但能读懂的小黑图，自动落到下载目录，按文档顺序命名。**

---

## 和上游 skill 的区别

| 维度 | ian-xiaohei 1.0 | ian-xiaohei 2.0 | codex-imagegen | 本仓库 |
| --- | --- | --- | --- | --- |
| 视觉核心 | 纯白手绘 | 真实物件场景 | 通用图像 | 纯白手绘 + 公众号变体 |
| 出图通道 | Codex 内置 | Codex 内置 | Codex `$imagegen` | 固定 `$imagegen` + Mode A |
| 落盘位置 | workspace `assets/` | workspace `assets/` | 用户指定 | **`~/Downloads/<slug>-xiaohei-images/`** |
| 数量决策 | 默认 4-8 张 | 默认 4-8 张 | 单张 | **优先按文章认知锚点判断**，4-8 张兜底 |
| 命名规则 | `01-topic.png` | `01-topic.png` | 用户指定 | **按 shot list 顺序两位补零**，冲突自动 `-v2` |
| 质量门 | QA Checklist | CRITICAL + STANDARD | 失败模式表 | 沿用 2.0 双门 + 候选图必过 QA |
| 公众号变体 | ✗ | ✗ | ✗ | **6 种规格**（正文卡 / 封面 / 栏头 / 横向小卡 / 方图 / 横滑）|

---

## 适合谁用

特别适合：

- 用 Codex 做内容生产、希望稳定复用一套视觉语言的人
- 写公众号、Notion 文档、博客、知识库、方法论的人
- 想把"判断 / 流程 / 状态 / 隐喻"画成有记忆点小图、不要 PPT 信息图味儿的人
- 想要一种比商业插画更轻、更怪、更有个人识别度的配图风格的人
- 想让出图通道固定在 ChatGPT/Codex 订阅、不想为每张图单独付 API 费的人

不适合：

- 想要商业插画 / 品牌 KV / 精致扁平插画的人
- 想要传统流程图 / 复杂架构图 / 课程课件的人
- 想要儿童卡通 / 可爱 IP / 表情包的人
- 想把大段正文塞进一张图的人
- 没装 Codex CLI 也不想装的人

---

## 它会产出什么

默认输出：

- 16:9 横版正文配图（公众号变体可选 2.35:1 / 4:3 / 1:1 / 4:5）
- 一篇文章的 shot list（含母版锁定记录）
- 每张图的主题 / 核心意思 / 结构类型 / 小黑动作 / 中文短标注
- 最终 PNG 落到 `~/Downloads/<article-slug>-xiaohei-images/`
- 按 shot list 顺序两位补零命名：`01-{shot-title-slug}.png`、`02-...`

默认不输出：

- PPTX / PDF / Keynote
- SVG / HTML / Canvas 可编辑图
- 商业海报或精致品牌 KV
- 大段文字型信息图
- 公众号 HTML 排版 / 草稿箱推送（建议配合 [oaker-io/wewrite](https://github.com/oaker-io/wewrite) 或 [xiaohu-wechat-format](https://github.com/xiaohuailabs/xiaohu-wechat-format) 使用）

---

## 视觉风格

继承 Ian 风格 DNA：

- 纯白 `#FFFFFF` 背景，不要纸纹、米色、阴影、渐变
- 黑色手绘线稿，细线，轻微抖动
- 大量留白，主体只占画面约 40%-60%
- 少量红色 / 橙色 / 蓝色中文手写批注
- 一张图只表达一个核心动作、结构、状态或隐喻
- 小黑必须参与核心动作，不能只是装饰
- 怪诞、有创意、清爽，但不幼稚、不卖萌

颜色规则：

- **黑色**：主体线稿、小黑、结构
- **橙色**：主流程、路径、箭头（自动化流向）
- **红色**：重点、问题、提醒、结果
- **蓝色**：补充说明、系统状态、AI/assistant 提示

蓝色不强制，颜色宁少不要多。

---

## 安装

### 前置依赖

- macOS 或 Linux
- [Codex CLI](https://developers.openai.com/codex/cli) ≥ 0.130.0：`npm i -g @openai/codex`
- 已登录的 Codex 会话：`codex login`（用你已有的 ChatGPT Plus / Pro 订阅）
- macOS 自带 `sips`；Linux 需 ImageMagick：`apt install imagemagick`

### 克隆仓库

```bash
git clone https://github.com/<GITHUB_USERNAME>/ccBiliy-WeChat-GPT-Image-2.git
cd ccBiliy-WeChat-GPT-Image-2
```

### 复制到 Codex skills 目录

```bash
mkdir -p "${CODEX_HOME:-$HOME/.codex}/skills"
cp -R . "${CODEX_HOME:-$HOME/.codex}/skills/ccBiliy-WeChat-GPT-Image-2/"
chmod +x "${CODEX_HOME:-$HOME/.codex}/skills/ccBiliy-WeChat-GPT-Image-2/scripts/gen_image.sh"
```

安装后，在 Codex 里使用：

```
Use $ccBiliy-WeChat-GPT-Image-2 为这篇中文文章设计并生成 5 张小黑怪诞正文配图。
```

---

## 怎么用

### 只做配图规划

```
Use $ccBiliy-WeChat-GPT-Image-2 先不要生图。
请分析下面这篇文章哪里值得配图，输出 shot list。
每张图写清楚：放在哪段后、主题、核心意思、结构类型、小黑在做什么、母版锁定字段、建议中文标注词。

<粘贴文章>
```

### 直接生成正文配图

```
Use $ccBiliy-WeChat-GPT-Image-2 把下面这篇文章生成正文配图。
数量按文章认知锚点判断，不要平均配图。
要求：16:9 横版、纯白背景、黑色手绘线稿、少量红橙蓝中文手写批注。
保存到下载目录里以文章 slug 命名的文件夹，按顺序命名。

<粘贴文章>
```

### 为公众号生成封面 / 栏头

```
Use $ccBiliy-WeChat-GPT-Image-2 走公众号变体规格。
为这篇文章生成 1 张大封面（2.35:1）+ 1 张栏头（16:9 极简版）+ 3 张正文卡。

<粘贴文章>
```

### 为单个观点生成一张图

```
Use $ccBiliy-WeChat-GPT-Image-2 为"信任不是喊出来的，而是一块证据一块证据铺过去"生成一张正文配图。
画面要怪诞但清爽，小黑必须承担核心动作。
```

### 去掉图里的标题或错误文字

```
Use $ccBiliy-WeChat-GPT-Image-2 帮我编辑这张图，去掉左上角的"流程图"标题，其他内容保持不变。
```

---

## 工作流程

这个 skill 的流程是：

```text
1. 消化正文（提炼认知锚点）
   ↓
1B. 事实锚定（个人经历/品牌/数字必须可追溯）
   ↓
2. 输出 shot list（按文章锚点决定数量，4-8 张兜底）
   ↓
2B. 母版锁定（8 种结构选一种，写至少 3 项变异点）
   ↓
3. 单张生成（gen_image.sh → codex exec → gpt-image-2 → sips 重采样）
   ↓
4. 候选图 QA（CRITICAL 必过，STANDARD 标注后可继续）
   ↓
5. 保存到 ~/Downloads/<slug>-xiaohei-images/，按顺序命名
```

详细规则见 `SKILL.md` 的 Core Flow 段。

---

## 公众号场景变体

视觉 DNA 不变，仅调整尺寸：

| 变体 | 比例 | 请求尺寸 | 重采样目标 |
| --- | --- | --- | --- |
| 正文卡（默认） | 16:9 | 1536×864 | 1600×900 |
| 公众号大封面 | 2.35:1 | 2400×1024 | 2400×1024 |
| 公众号栏头 | 16:9 | 1536×864 | 1600×900 |
| 公众号横向小卡 | 4:3 | 1536×1152 | 1600×1200 |
| 朋友圈方图 | 1:1 | 1024×1024 | 1080×1080 |
| 小绿书横滑 | 4:5 | 1024×1280 | 1080×1350 |

详见 [`references/wechat-variants.md`](references/wechat-variants.md)。

---

## 目录结构

```text
.
├── README.md                       本文件
├── SKILL.md                        skill 主流程（Codex 加载入口）
├── LICENSE                         MITNC-1.0
├── .gitignore
├── agents/
│   └── openai.yaml                 Codex agent 配置（mode A / 输出策略）
├── scripts/
│   └── gen_image.sh                Mode A 调用脚本（codex exec + sips 重采样 + 下载目录落盘）
├── assets/
│   └── examples/                   风格校准样例（自己放进去，不复刻构图）
└── references/
    ├── style-dna.md                视觉 DNA、颜色、文字、禁忌
    ├── xiaohei-ip.md               小黑形象、动作库、英文别名
    ├── composition-patterns.md     8 种结构类型 + 原创隐喻规则 + 反复刻规则
    ├── master-selection.md         母版锁定（借鉴 2.0）+ 变异硬要求 + 失败信号映射
    ├── prompt-template.md          五段式生图模板 + 编辑模板
    ├── qa-checklist.md             CRITICAL + STANDARD 双层 QA
    ├── wechat-variants.md          6 种公众号场景变体规格
    └── gpt-image-2-quirks.md       gpt-image-2 14 个踩坑清单
```

---

## 注意事项

- 图片里的中文文字越短越稳定（2-8 字最稳，标注总数 ≤4 个）。
- 每张图只讲一个核心结构，不要把文章做成说明书。
- 小黑必须承担核心动作；如果去掉小黑画面仍然完全成立，说明小黑太装饰了。
- 不要默认打开 `assets/examples/`；案例只用于风格密度校准，不能复刻构图。
- gpt-image-2 是非确定性模型，连续两次同 prompt 结果不同是正常的。
- gpt-image-2 不支持透明 PNG，本 skill 天然契合纯白背景。
- gpt-image-2 输出尺寸会漂移，本 skill 用 `sips`（macOS）/ `convert`（Linux）兜底重采样。
- 本 skill 默认走 Mode A（安全模式），Codex 不获得任意 shell 权限。Mode B 需明确启用，详见 [`references/gpt-image-2-quirks.md`](references/gpt-image-2-quirks.md) §10。
- 首次使用前先 `codex --version` 确认 ≥ 0.130.0；版本不匹配请翻 codex changelog 或在本仓库提 issue。

---

## 相关项目

- [ian-xiaohei-illustrations](https://github.com/helloianneo/ian-xiaohei-illustrations) —— 视觉 DNA 上游 1.0
- [ian-xiaohei-scenes](https://github.com/helloianneo/ian-xiaohei-scenes) —— 工程哲学上游 2.0
- [claude-skill-codex-imagegen](https://github.com/JunSeo99/claude-skill-codex-imagegen) —— gpt-image-2 调用与踩坑参考
- [wewrite](https://github.com/oaker-io/wewrite) —— 公众号文章全流程 AI skill（可与本 skill 组合）
- [xiaohu-wechat-format](https://github.com/xiaohuailabs/xiaohu-wechat-format) —— 公众号一键排版 + 草稿箱推送

---

## 致谢

本仓库是一个汇总型 skill，不重新发明视觉风格，也不重新封装 gpt-image-2 调用，只把三个上游 skill 的好处揉到一起，针对"中文文章 → 公众号配图"链路做定制。

- 视觉风格与小黑 IP 致谢 [Ian](https://github.com/helloianneo)
- gpt-image-2 调用与 Mode A 拆分致谢 [JunSeo99](https://github.com/JunSeo99)
- 母版锁定与质量门思路致谢 [ian-xiaohei-scenes 2.0](https://github.com/helloianneo/ian-xiaohei-scenes)

如果你喜欢这套风格，请优先回到上游仓库点赞。

---

## License

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/the-shop/mitnc/blob/main/LICENSE)

MITNC-1.0（MIT + NO CLAUDE）。详见 [LICENSE](LICENSE)。

本仓库为衍生作品，所有上游版权归各自作者。

---

## 本仓库不是 Anthropic / OpenAI / Ian 的官方项目

"Claude"、"Claude Code"、"Codex"、"GPT" 是各自所有者的商标。本仓库与 Anthropic、OpenAI、Ian 没有官方关联，仅是个人对上游 skill 的工程组合。
