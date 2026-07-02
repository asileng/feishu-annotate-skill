# 飞书 API 注意事项与踩坑记录

## 认证

### 获取 tenant_access_token

通过飞书 MCP 配置的应用凭证获取 token：
```bash
curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
  -H "Content-Type: application/json" \
  -d '{"app_id": "你的APP_ID", "app_secret": "你的APP_SECRET"}'
```

### feishu-mcp 包权限 bug

`feishu-mcp` 包内部有权限验证逻辑的 bug，有时会误报权限不足。
**解决方案**：直接用 `curl` 调用飞书 Open API，绕过 MCP 包的权限检查。

---

## 文档操作

### 获取文档块

```bash
curl -s -X GET "https://open.feishu.cn/open-apis/docx/v1/documents/{doc_id}/blocks?page_size=500" \
  -H "Authorization: Bearer $TOKEN"
```

**分页**：如果文档超过 500 块，响应中会包含 `page_token`，继续请求：
```bash
curl -s -X GET "https://open.feishu.cn/open-apis/docx/v1/documents/{doc_id}/blocks?page_size=500&page_token={page_token}" \
  -H "Authorization: Bearer $TOKEN"
```

---

## 评论操作

### 创建评论

```bash
curl -s -X POST "https://open.feishu.cn/open-apis/drive/v1/files/{file_token}/comments?file_type=docx" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "content": "{\"elements\":[{\"type\":\"text_run\",\"text_run\":{\"content\":\"评论内容\"}}]}"
  }'
```

**注意**：评论内容中的 `{block_id,start,end,...}` 格式需要作为纯文本写入 `content`。

### 获取评论列表

```bash
curl -s -X GET "https://open.feishu.cn/open-apis/drive/v1/files/{file_token}/comments?file_type=docx" \
  -H "Authorization: Bearer $TOKEN"
```

### 标记评论已解决（不可删除）

```bash
curl -s -X PATCH "https://open.feishu.cn/open-apis/drive/v1/files/{file_token}/comments/{comment_id}?file_type=docx" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"is_solved": true}'
```

所需权限：`docs:document.comment:write_only` 或 `docs:document.comment:update`

---

## 已知限制

| 限制 | 说明 | 应对 |
|------|------|------|
| 评论不可删除 | DELETE 返回 404，API 不存在 | 只能 PATCH 标记已解决 |
| 评论不可修改 | PATCH 只能标记解决状态 | 如需更正，标记旧评论已解决 + 创建新评论 |
| 频率限制 | 飞书 Open API 有调用频率限制 | 批量操作每条间隔 1-2 秒 |
| 块长度限制 | 单个文档块有长度上限 | 超长文本会被自动分割为多个块 |

---

## speaker/ts 匹配规则

访谈文档中说话人格式为：
```
说话人姓名（HH:MM:SS）：发言内容...
```

**匹配策略**：
1. 在选中文本所在块中**向前**搜索
2. 查找最近一次出现的 `姓名（时间戳）：` 模式
3. 如果当前块没有，继续向前面的块搜索
4. 提取姓名填入 `speaker`，提取时间戳填入 `ts`

**特殊情况**：
- 如果找不到说话人模式 → `speaker` 填 `NA`
- 如果找不到时间戳 → `ts` 填 `NA`
- 非访谈类数据 → 都填 `NA`
