# gpt-image-2 踩坑清单

汇总自 [JunSeo99/claude-skill-codex-imagegen](https://github.com/JunSeo99/claude-skill-codex-imagegen) 的 prompting-guide.md 和 cli-reference.md，去重并按本 skill 的使用场景重新组织。

## 1. 尺寸不准（最常踩）

**症状**：请求 256×256，模型给 1254×1254。

**原因**：gpt-image-2 的尺寸约束是软的，模型自由发挥。

**应对**：

- prompt 里加 `at exactly WxH pixels` 帮助但不保证。
- host 用 `sips`（macOS）或 `convert`（Linux）重采样兜底。
- `sips` 的参数顺序是 `height width`（不是 width height），容易写反。
- `convert input.png -resize WxH! output.png` 的 `!` 才会强制精确尺寸。

本 skill 的 `gen_image.sh` 已经封装好这一层。

## 2. 不支持透明 PNG

**症状**：请求 `background: transparent`，模型仍输出白底或暖底。

**原因**：gpt-image-2 官方不支持透明背景（gpt-image-1.5 才支持）。

**应对**：

- 本 skill 天然契合（视觉 DNA 就是纯白底）。
- 如果用户明确要透明，告知限制并建议走 gpt-image-1.5 Image API 或后处理抠图。

## 3. 输出路径不在你以为的位置

**症状**：调用完没有图，工作目录里啥都没有。

**原因**：raw PNG 落在 `~/.codex/generated_images/<session-uuid>/ig_<hash>.png`，不在工作目录。

**应对**：

- Mode A：让 Codex 在响应末尾打印绝对路径，host 解析 stdout。
- Mode A 解析失败兜底：

```bash
find ~/.codex/generated_images -name 'ig_*.png' -mmin -3 -type f -print0 \
  | xargs -0 ls -t | head -1
```

- 找到最新一张（mtime 最近 3 分钟内的）即可。

## 4. 文字渲染（中文标注 / 标题）

**症状**：标注词出现错字、复制、位置漂移；左上角莫名出现"流程图"标题。

**原因**：模型对短文本和明确指令稳定，对长文本和模糊指令容易幻觉。

**应对（中文短标注）**：

- 每个标注词用双引号包起来：`"标注词1", "标注词2"`。
- 前面加 `EXACT TEXT verbatim` 标记。
- 长度控制在 2-8 字最稳。
- 总数 ≤4 个最稳，>5 个错字率上升。
- 加 `no extra text, no duplicate text, no captions, no labels unless specified`。

**应对（防止幻觉标题）**：

- 显式写 `no title in the top-left corner, no structure-type name written on the image, no "流程图" / "常见坑" / "Workflow" header`。
- 如果还是出现，用编辑模板局部去除（见 `prompt-template.md`）。

**应对（CJK 字符）**：

- 短中文比长中文稳。
- 字号过小（<5% 图像高度）容易破。
- 加 `rendered as properly shaped CJK glyphs, no decomposed characters`。

## 5. "AI Slop" 视觉

**症状**：画面像通用 AI 图，"stunning, cinematic, 8K" 味太重，没有 ian 风格。

**原因**：prompt 用了空形容词（stunning / masterpiece / 8K / ultra-realistic / beautiful）。

**应对**：

- 删掉所有空形容词。
- 替换为具体细节：`overcast daylight, brushed aluminum, 50mm feel, visible surface wear, slightly wobbly pen lines`。
- 本 skill 的主模板已经按这个原则写。

## 6. 关键词汤（Keyword Soup）

**症状**：列了很多形容词，画面元素之间关系丢失。

**原因**：逗号分隔的关键词列表丢失了语法关系。

**应对**：

- 用自然句而不是关键词列表。
- 反例：`a cat, cute, soft, fluffy, big eyes, pink ribbon`
- 正例：`A fluffy gray kitten with big eyes wearing a pink ribbon, sitting on a wooden table in soft window light`

## 7. 编辑模式（change-X / preserve-Y）

**症状**：用 `-i` 给了 reference 图后，模型把无关元素也改了。

**原因**：编辑指令太宽泛，preserve set 没显式列。

**应对**：

- 一次只改一个目标：`change only the background color`。
- 显式列 preserve set：`preserve: face, pose, lighting, framing, all text, geometry, background objects`。
- 每次迭代都重抄一遍 preserve list（对抗 drift）。
- 拒绝一次提 10 个修改，分成 10 次 pass。
- 反例：`make this better and more professional`
- 正例：`Change only the sky from overcast to clear blue with soft cumulus clouds. Preserve everything else identically: ...`

## 8. 负面指令弱

**症状**：写了 `not blue`、`no cats`，结果还是出现。

**原因**：gpt-image-2 对纯否定指令理解弱。

**应对**：

- 否定改成正向描述：`not blue` → `warm orange tones`。
- 否定改成排除范围：`no cats` → `dogs only`。
- 但"no watermark, no extra text"这类已知模式仍要写。

## 9. 延迟可以到 2 分钟

**症状**：bash 工具默认 60s 超时，复杂 prompt 没等出来就报错。

**应对**：

- Bash tool 超时设到 ≥300000ms（5 分钟）。
- 本 skill 的 `gen_image.sh` 已经设置。

## 10. Mode A vs Mode B 的取舍

**Mode A（默认，安全）**：

- `codex exec --sandbox workspace-write '$imagegen ... print ONLY the absolute path...'`
- Codex 只生图，不做 cp / sips。
- host 解析 stdout，host 做 cp / sips / 落盘。
- 安全：Codex sub-agent 没有任意 shell 权限。

**Mode B（自动，需信任）**：

- 加 `--dangerously-bypass-approvals-and-sandbox`。
- Codex sub-agent 可以执行任意 shell 命令（cp / sips / find / 任何东西）。
- 适合批量（10+ 张）。
- 风险：Codex 在你的工作目录有真实写权限，prompt 注入或恶意素材有放大风险。

**本 skill 默认 Mode A**。仅当：

- 用户明确要求批量并自担风险
- 且工作目录是用户信任的
- 且 prompt 来自用户自己

才临时切换 Mode B，并在交付说明里标注"已启用 `--dangerously-bypass-approvals-and-sandbox`"。

## 11. 同样的 prompt 出不同图

**症状**：连续两次同样 prompt，结果差异很大。

**原因**：gpt-image-2 非确定性。codex-cli 0.130 暂不支持 seed。

**应对**：

- 当成正常情况，不要追求逐像素重现。
- 出图后人工挑选最稳的版本。
- 如果未来 codex-cli 支持 `--seed`，立即采用。

## 12. 单张图成本（仅供参考）

- ChatGPT/Codex 订阅：1 张图 ≈ 3-5 次文本轮次的配额。
- API key 模式（`OPENAI_API_KEY=sk-...`）：
  - Image output: $30.00 / 1M output tokens
  - Image input: $8.00 / 1M input tokens（cached $2.00）
  - 单张约 $0.04 – $0.35，看 quality 和 size。
- 批量 ≥10 张通常 API 模式更便宜。

## 13. 版本敏感

本 skill 验证基于 `codex-cli 0.130.0`。`~/.codex/generated_images/` 的目录结构、`$imagegen` 的调用语义不属于 Codex 公开契约。如果 codex-cli 升级到 0.131+，先用 `codex --version` 查版本，再翻 codex changelog 里有没有 `$imagegen` / `imagegen` / `generated_images` 字眼。出问题在本 skill 仓库提 issue。

## 14. 不要在 prompt 里反复强调尺寸

**症状**：prompt 写了 5 次 "1600×900"，模型还是给别的尺寸。

**应对**：

- prompt 里只写一次 `intended size <WxH> PNG`。
- 不要反复强调；模型不会因为你说三遍就照做。
- 依赖 host 的 `sips` 重采样兜底。
