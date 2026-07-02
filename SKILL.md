---
name: feishu-annotate
description: 飞书文档访谈自动标注系统。当用户需要对飞书文档中的访谈内容进行编码标注时使用。支持按维度（IR/PE/UI/自定义）分轮标注，自动创建飞书评论并同步写入 XML 标注数据库。触发条件：用户提到"标注访谈"、"飞书标注"、"编码标注"、"interview annotation"、"feishu annotate"。
---

# 飞书访谈自动标注

通过飞书 MCP / API 对访谈文档进行结构化编码标注：创建精确定位的评论 + 同步写入 XML 数据库。

## 必要输入

每次执行标注任务前，**必须**向用户确认以下参数：

| 参数 | 说明 | 示例 | 如何获取 |
|------|------|------|----------|
| `doc_token` | 飞书文档 token | `UIaQdFQTRoM1pkxYIgncqynNnFd` | 飞书文档 URL 中 `/docx/` 后的字符串 |
| `interviewee` | 被采访者姓名 | `苍` | 用户告知 |
| `dimension` | 标注维度 | `IR` / `PE` / `UI` / `all` / 自定义 | 用户告知；`all` 时按顺序逐维度执行 |
| `coding_standard` | 编码标准文件路径 | `./coding-standard.md` | 用户提供的本地文件路径 |
| `output_dir` | 输出目录（XML 数据库存放位置） | `./feishu-mcp-docs` | 用户告知，默认当前工作目录 |

如果用户未提供任一参数，**必须主动询问**，不可使用默认值猜测。

---

## 工作流程

### Phase 1：初始化

1. **验证输入**：确认所有必要参数已提供，检查 `coding_standard` 文件可读
2. **生成批次密码**：随机 8 位字母数字组合（如 `a3f8k2m9`）
3. **创建 XML 数据库**：
   - 读取 `references/annotation-db-template.xml`
   - 复制为 `{output_dir}/annotation-db-{interviewee}-{dimension}-{YYYY-MM-DD}.xml`
   - 填入 `<meta>` 中的批次密码、被采访者、维度、日期
4. **记录到操作日志**：在 `{output_dir}/03-operation-log.md` 追加任务启动记录

### Phase 2：获取文档内容

1. 通过飞书 API 获取文档所有文本块：
   ```
   GET /open-apis/docx/v1/documents/{doc_token}/blocks?page_size=500
   ```
2. 若超过 500 块，使用 `page_token` 分页获取直到取完
3. 解析文本块，提取纯文本内容
4. **建立说话人状态跟踪**：
   - 扫描文本中的 `说话人姓名（HH:MM:SS）：` 模式
   - 维护当前说话人和时间戳的变量，跨块持续更新
   - 遇到新的说话人模式时更新状态

### Phase 3：语义分析与标注

对当前维度（从 `coding_standard` 文件读取标签定义）：

1. 逐段阅读文本，判断是否命中任一标签
2. 对命中的文本：
   - 确定标签代码（如 `IR3`）
   - 撰写标注理由（≤200 字）
   - 若同时命中多个标签，分别记录

**标注粒度原则**：
- 以完整语义单元为单位（通常是一个完整句子或从句）
- 选中文本不超过 50 字；超长时拆分为多条
- 只标注被采访者（`interviewee`）的发言，采访者提问跳过

### Phase 4：创建评论 + 入库

对每条标注**逐条执行**（禁止批量）：

#### 4a. 精确定位

1. 在文档块中查找目标文本 → 得到 `block_id`
2. 计算块内 `start`（起始字符索引，含）和 `end`（结束字符索引，不含）
3. 验证：`end - start == 选中文本长度`，且 `start` 和 `end` 在同一 `block_id` 内
4. 从选中文本**向前**查找最近一次出现的 `说话人（HH:MM:SS）：` 模式 → 填入 `speaker` 和 `ts`

#### 4b. 格式校验（创建前必须通过）

- [ ] `block_id` 以 `doxcn` 开头
- [ ] `start` 和 `end` 为非负整数，`end > start`
- [ ] `end - start` 等于选中文本实际长度
- [ ] 选中文本 ≤ 50 字
- [ ] 理由 ≤ 200 字
- [ ] 该文本位置尚无已有评论

#### 4c. 创建飞书评论

评论格式（铁律，不可省略任何字段）：
```
{block_id,start,end,speaker,ts}+原文+标签
```

多标签用分号分隔：`{...}+原文+PE3;PE4`

通过飞书 API 创建：
```
POST /open-apis/drive/v1/files/{doc_token}/comments?file_type=docx
```

#### 4d. 写入 XML 数据库

获取评论 ID 后，立即向 XML 文件追加 `<annotation>` 节点：

```xml
<annotation id="序号">
  <batch_password>本批密码</batch_password>
  <speaker>说话人</speaker>
  <timestamp>HH:MM:SS</timestamp>
  <index>
    <block_id>doxcn...</block_id>
    <start>0</start>
    <end>35</end>
  </index>
  <original_text>选中的原文</original_text>
  <tags>
    <tag>
      <label>标签代码</label>
      <reason>标注理由</reason>
    </tag>
  </tags>
  <comment_id>飞书评论ID</comment_id>
</annotation>
```

**每条标注必须飞书评论 + XML 双写，缺一不可。**

### Phase 5：收尾

1. 更新 XML `<meta><status>` 为 `已完成`
2. 在 `{output_dir}/03-operation-log.md` 追加完成记录，包含：
   - 批次密码
   - 标注总数
   - 标签分布统计（如 `IR1(10), IR2(25), IR3(15)`）
3. 向用户汇报结果摘要

---

## 编码标准文件格式

用户提供的 `coding_standard` 文件应包含标签定义。参考 `references/coding-standard-template.md`。

典型格式：

```markdown
## IR1 - 标签名称
定义描述...

## IR2 - 标签名称
定义描述...
```

如果用户未提供编码标准文件，**引导用户创建**，不可自行编造标签。

---

## 红线约束

详细规则见 `references/constraints.md`。核心红线：

| 绝对禁止 | 原因 |
|----------|------|
| 编造 `block_id` 或索引值 | 必须从文档 API 实际提取 |
| 批量创建评论 | 必须逐条创建、逐条确认 |
| DELETE 评论 | API 不支持，返回 404 |
| 修改已有评论 | PATCH 不可用 |
| 自行编造标签值 | 必须来自用户提供的编码标准 |
| 操作非目标文档 | 仅操作用户指定的 `doc_token` |
| 同一文本创建多条相同评论 | 创建前检查唯一性 |

---

## API 注意事项

详见 `references/api-notes.md`。关键提醒：

1. **认证**：通过飞书 MCP 获取 tenant_access_token，或直接用 curl 调用飞书 API
2. **feishu-mcp 包权限 bug**：包内部权限验证有误，若 MCP 工具报错可改用 curl 直接调用
3. **评论不可删除**：只能 PATCH 标记已解决，PATCH 需 `docs:document.comment:write_only` 权限
4. **频率限制**：批量操作时每条间隔 1-2 秒

---

## 参考文件

| 文件 | 用途 |
|------|------|
| `references/coding-standard-template.md` | 编码标准模板（引导用户创建） |
| `references/annotation-db-template.xml` | XML 数据库模板 |
| `references/annotation-db-guide.md` | XML 数据库使用指南 |
| `references/constraints.md` | 完整约束规则 |
| `references/api-notes.md` | 飞书 API 注意事项与踩坑记录 |
