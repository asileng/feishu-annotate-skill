# feishu-annotate

飞书文档访谈自动标注 Claude Code Skill。

对飞书文档中的访谈内容进行结构化编码标注：按维度分轮分析 → 创建精确定位的飞书评论 → 同步写入 XML 标注数据库。

## 安装

### 一键安装（推荐）

```bash
bash <(curl -sL https://raw.githubusercontent.com/asileng/feishu-annotate-skill/main/install.sh)
```

### 手动安装

```bash
git clone https://github.com/asileng/feishu-annotate-skill.git /tmp/feishu-annotate-skill
cp -r /tmp/feishu-annotate-skill ~/.claude/skills/feishu-annotate
```

然后在 `~/.claude/CLAUDE.md` 中添加：

```markdown
- `/feishu-annotate` — 飞书文档访谈自动标注。Skill at `~/.claude/skills/feishu-annotate/SKILL.md`
```

## 前置要求

1. **Claude Code** — 已安装并可用
2. **飞书 MCP** — 在 `~/.claude/.mcp.json` 中配置 `feishu-mcp` 包
3. **飞书应用权限** — 需要 `docs:document.comment:write_only` 权限

## 使用

安装后，在 Claude Code 中输入：

```
/feishu-annotate
```

或直接描述任务：

> "对飞书文档中的访谈进行 IR 维度标注"

Skill 会要求你提供：

| 参数 | 说明 | 示例 |
|------|------|------|
| `doc_token` | 飞书文档 token | `UIaQdFQTRoM1pkxYIgncqynNnFd` |
| `interviewee` | 被采访者姓名 | `苍` |
| `dimension` | 标注维度 | `IR` / `PE` / `UI` / `all` |
| `coding_standard` | 编码标准文件路径 | `./coding-standard.md` |
| `output_dir` | 输出目录 | `./feishu-mcp-docs` |

## 编码标准

标注前需准备编码标准文件，定义各维度标签的判定规则。参考模板：

```
references/coding-standard-template.md
```

典型格式：

```markdown
## IR1 - 标签名称
**判定标准**：什么样的文本应该被打上这个标签
**典型示例**："示例文本"
```

## 输出

- **飞书评论** — 在文档对应文本上创建评论，格式：`{block_id,start,end,speaker,ts}+原文+标签`
- **XML 数据库** — 每条评论同步写入 `annotation-db-{被采访者}-{维度}-{日期}.xml`

## 文件结构

```
feishu-annotate-skill/
├── SKILL.md                          # Skill 主文件（参数 + 工作流）
├── install.sh                        # 自动部署脚本
└── references/
    ├── annotation-db-guide.md        # XML 数据库使用指南
    ├── annotation-db-template.xml    # XML 数据库模板
    ├── api-notes.md                  # 飞书 API 注意事项
    ├── coding-standard-template.md   # 编码标准模板
    └── constraints.md                # 约束规则（红线）
```

## 卸载

```bash
rm -rf ~/.claude/skills/feishu-annotate
# 并手动从 ~/.claude/CLAUDE.md 中删除对应行
```

## License

MIT
