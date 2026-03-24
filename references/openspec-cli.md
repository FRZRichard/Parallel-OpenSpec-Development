# OpenSpec CLI 完全参考

> OpenSpec CLI 路径：`node C:\nvm4w\nodejs\node_modules\@fission-ai\openspec\bin\openspec.js`

## 核心命令

### init — 初始化项目 OpenSpec

```bash
# 在当前目录初始化
$OPSX init .

# 在指定目录初始化
$OPSX init /path/to/project

# 初始化并指定工作流schema（默认 builtin）
$OPSX init . --schema <schema-name>
```

**效果**：创建以下目录结构：
```
spec/
├── specs/                    # 主规范目录
├── changes/                  # 活动变更
│   └── (change dirs...)
└── config.yaml              # OpenSpec 配置
```

---

### new change — 创建变更提案

```bash
# 创建一个新变更
$OPSX new change <change-name>

# 示例
$OPSX new change user-auth-feature
```

**效果**：在 `spec/changes/<change-name>/` 创建：
```
spec/changes/user-auth-feature/
├── proposal.md     # 变更提案（为什么做）
├── design.md      # 设计方案（怎么做）
├── tasks.md       # 任务清单
└── specs/         # 增量规范目录
    └── (delta specs)
```

---

### status — 查看变更状态

```bash
# 查看所有活动变更
$OPSX status

# 查看特定变更
$OPSX status --change <change-name>

# 输出格式
# ✓ = 完成, ✗ = 未完成, - = 不适用
```

---

### validate — 验证变更完整性

```bash
# 验证变更
$OPSX validate <change-name>

# 验证所有变更
$OPSX validate --all

# 静默模式（只返回 exit code）
$OPSX validate <change-name> --quiet
```

**检查项**：
- proposal.md 是否完整
- design.md 是否完整
- tasks.md 是否完整
- specs/ 下的 delta specs 是否与设计对应
- 所有任务是否标记为完成

---

### archive — 归档变更

```bash
# 归档一个变更
$OPSX archive <change-name>

# 归档前预览（不实际执行）
$OPSX archive <change-name> --dry-run

# 强制归档（跳过验证）
$OPSX archive <change-name> --force
```

**归档过程**：
1. 合并 delta specs → `spec/specs/` 主规范
2. 移动变更目录 → `spec/archive/<date>-<change-name>/`
3. 保留完整审计历史

**前置条件**：
- 所有任务已完成
- 构建通过
- 用户确认

---

### instructions — 输出工件创建指令

```bash
# 输出 proposal 创建指令
$OPSX instructions proposal --change <change-name>

# 输出 tasks 创建指令
$OPSX instructions tasks --change <change-name>

# 输出 design 创建指令
$OPSX instructions design --change <change-name>

# JSON 格式输出
$OPSX instructions proposal --change <change-name> --json
```

**用途**：为子代理提供创建各 artifact 的详细指导。

---

### list — 列出项目项

```bash
# 列出所有活动变更
$OPSX list

# 列出所有规范
$OPSX list --specs

# 列出所有已归档变更
$OPSX list --archive
```

---

### show — 显示变更详情

```bash
# 显示变更的 JSON 表示
$OPSX show <change-name>

# Markdown 格式
$OPSX show <change-name> --markdown
```

---

### config — 查看/修改配置

```bash
# 查看当前配置
$OPSX config

# 查看特定配置项
$OPSX config get <key>

# 设置配置项
$OPSX config set <key> <value>
```

---

## 工作流模式

### 标准模式（Core）

```
START CHANGE → /opsx:propose → CREATE ARTIFACTS → IMPLEMENT → VERIFY → ARCHIVE
```

### 扩展模式（Expanded）

```
START CHANGE → EXPLORE → CREATE PROPOSAL → CREATE DESIGN → CREATE TASKS → IMPLEMENT → VERIFY → ARCHIVE
```

---

## OpenSpec 目录结构

```
project/
├── CLAUDE.md                    # Claude Code 项目规范
├── SPEC.md                      # 项目总规范
└── spec/
    ├── config.yaml              # OpenSpec 配置
    ├── specs/                   # 主规范（合并后的历史）
    │   └── *.md
    └── changes/
        ├── <change-1>/          # 活动变更
        │   ├── proposal.md
        │   ├── design.md
        │   ├── tasks.md
        │   └── specs/
        │       └── *.md
        └── archive/             # 已归档变更
            ├── 2026-03-24-change-1/
            └── 2026-03-25-change-2/
```

---

## 常用命令速查

| 场景 | 命令 |
|------|------|
| 初始化项目 | `$OPSX init .` |
| 创建新变更 | `$OPSX new change <name>` |
| 查看状态 | `$OPSX status` |
| 验证变更 | `$OPSX validate <name>` |
| 归档变更 | `$OPSX archive <name>` |
| 查看帮助 | `$OPSX help <command>` |
