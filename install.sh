#!/bin/bash
# feishu-annotate skill 安装脚本
# 用法: bash <(curl -sL https://raw.githubusercontent.com/asileng/feishu-annotate-skill/main/install.sh)

set -e

REPO="asileng/feishu-annotate-skill"
SKILL_DIR="$HOME/.claude/skills/feishu-annotate"
CLAUDE_MD="$HOME/.claude/CLAUDE.md"
TMPDIR=$(mktemp -d)

echo "📦 正在安装 feishu-annotate skill..."
echo ""

# 1. 下载仓库
echo "⬇️  从 GitHub 下载..."
if command -v gh &>/dev/null && gh auth status &>/dev/null 2>&1; then
  gh repo clone "$REPO" "$TMPDIR/repo" -- --depth 1 2>/dev/null || \
    git clone "https://github.com/$REPO.git" "$TMPDIR/repo" --depth 1
else
  git clone "https://github.com/$REPO.git" "$TMPDIR/repo" --depth 1
fi
echo "   ✅ 下载完成"

# 2. 安装 skill 文件
echo "📁 安装到 $SKILL_DIR ..."
mkdir -p "$SKILL_DIR/references"
cp "$TMPDIR/repo/SKILL.md" "$SKILL_DIR/"
cp "$TMPDIR/repo/references/"* "$SKILL_DIR/references/"
echo "   ✅ 文件复制完成"

# 3. 注册到 CLAUDE.md
mkdir -p "$HOME/.claude"
REGISTRATION="- \`/feishu-annotate\` — 飞书文档访谈自动标注（按维度分轮编码，创建评论+XML数据库双写）。Skill at \`~/.claude/skills/feishu-annotate/SKILL.md\`"

if [ ! -f "$CLAUDE_MD" ]; then
  echo "# CLAUDE.md" > "$CLAUDE_MD"
  echo "" >> "$CLAUDE_MD"
  echo "## Custom Skills" >> "$CLAUDE_MD"
  echo "" >> "$CLAUDE_MD"
  echo "$REGISTRATION" >> "$CLAUDE_MD"
  echo "   ✅ 已创建 $CLAUDE_MD 并注册 skill"
elif grep -q "feishu-annotate" "$CLAUDE_MD"; then
  echo "   ℹ️  Skill 已存在于 $CLAUDE_MD，跳过注册"
else
  if grep -q "### Custom Skills" "$CLAUDE_MD"; then
    sed -i "/### Custom Skills/a\$REGISTRATION" "$CLAUDE_MD"
  else
    echo "" >> "$CLAUDE_MD"
    echo "### Custom Skills" >> "$CLAUDE_MD"
    echo "" >> "$CLAUDE_MD"
    echo "$REGISTRATION" >> "$CLAUDE_MD"
  fi
  echo "   ✅ 已注册到 $CLAUDE_MD"
fi

# 4. 清理
rm -rf "$TMPDIR"

echo ""
echo "✅ 安装完成！"
echo ""
echo "使用方式："
echo "  在 Claude Code 中输入 /feishu-annotate"
echo ""
echo "前置要求："
echo "  1. 在 ~/.claude/.mcp.json 中配置 feishu-mcp 包"
echo "  2. 飞书应用需要 docs:document.comment:write_only 权限"
echo "  3. 准备一份编码标准文件（参考 ~/.claude/skills/feishu-annotate/references/coding-standard-template.md）"
