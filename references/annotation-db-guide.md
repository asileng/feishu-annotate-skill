# 标注数据库使用指南

## 概述

每次启动标注任务时，从 `annotation-db-template.xml` 复制并创建新的 XML 数据库文件。
每创建一条飞书评论，同步向数据库追加一条记录。

---

## 文件命名规范

```
annotation-db-{被采访者}-{维度}-{YYYY-MM-DD}.xml
```

示例：`annotation-db-苍-IR-2026-06-25.xml`

---

## 批次密码机制

每次启动标注任务时，生成一个**随机密码**作为批次记号：
- 该密码记录在 XML 的 `<batch_password>` 中
- 每条标注记录中也包含此密码
- 与操作日志文件同步记录
- 最终入库时可用于筛选：按密码过滤掉无效批次

**生成规则**：8 位随机字母数字组合（如 `a3f8k2m9`）

---

## 数据结构

```xml
<annotation id="唯一序号">
  <batch_password>批次密码</batch_password>
  <speaker>说话人姓名</speaker>
  <timestamp>HH:MM:SS</timestamp>
  <index>
    <block_id>飞书文档块ID</block_id>
    <start>起始索引</start>
    <end>结束索引</end>
  </index>
  <original_text>选中的原文</original_text>
  <tags>
    <tag>
      <label>标签代码</label>
      <reason>标注理由概括</reason>
    </tag>
  </tags>
  <comment_id>飞书评论ID</comment_id>
</annotation>
```

### 字段说明

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `id` | int | ✅ | 自增序号，从 1 开始 |
| `batch_password` | string | ✅ | 批次随机密码 |
| `speaker` | string | ✅ | 说话人姓名 |
| `timestamp` | string | ✅ | 时间戳 `HH:MM:SS` |
| `block_id` | string | ✅ | 飞书文档块 ID（以 `doxcn` 开头） |
| `start` | int | ✅ | 块内起始字符索引（含） |
| `end` | int | ✅ | 块内结束字符索引（不含） |
| `original_text` | string | ✅ | 选中文本原文（≤50字） |
| `tags[].label` | string | ✅ | 标签代码（如 `PE3`） |
| `tags[].reason` | string | ✅ | 标注理由概括（≤200字） |
| `comment_id` | string | ✅ | 飞书评论 ID |

---

## 多标签处理

当一条文本命中多个标签时：

**飞书评论**：标签用分号分隔 → `PE3;PE4`

**XML 数据**：追加多个 `<tag>` 节点：
```xml
<tags>
  <tag>
    <label>PE3</label>
    <reason>理由1</reason>
  </tag>
  <tag>
    <label>PE4</label>
    <reason>理由2</reason>
  </tag>
</tags>
```

---

## 检索方式

### 按说话人
```bash
grep -A 20 "<speaker>姓名</speaker>" annotation-db-*.xml
```

### 按标签
```bash
grep -B 5 -A 5 "<label>PE3</label>" annotation-db-*.xml
```

### 按批次密码
```bash
grep -l "a3f8k2m9" annotation-db-*.xml
```

### 按原文
```bash
grep -B 10 "<original_text>关键词</original_text>" annotation-db-*.xml
```
