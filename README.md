# Parallel OpenSpec Development

并行多子代理 Claude Code + OpenSpec 驱动开发工作流。

## 概述

本项目实现了一个基于 Claude Code 和 OpenSpec 规范驱动开发的并行工作流系统。通过将复杂项目拆分为多个独立模块，使用多个 Claude Code 子代理并行执行，结合 OpenSpec 的规范驱动流程，实现高效、可控的软件开发。

## 核心特性

- **规范先行**：每个子代理必须遵循 OpenSpec 流程，不允许"直觉编程"
- **目录隔离**：每个子代理独占工作目录，不相互覆盖文件
- **环境前置**：依赖安装先于构建，错误修复用 eslint + build 验证
- **主代理统筹**：任务分解、全局 SPEC、结果聚合由主代理负责
- **一次性通知**：子代理完成时主动通知主代理，无需轮询

## 技术架构

### 两层架构

```
┌──────────────────────────────────────────────────────┐
│              CLAUDE.md（Claude Code 层）               │
│  管控内容：                                            │
│  - 工作流程约定（如何提交、如何CodeReview）             │
│  - 代码规范（风格、命名、PR 规范）                    │
│  - 工具限制（允许/禁止哪些工具）                      │
│  - 项目上下文（背景、技术栈简介）                       │
└──────────────────────┬───────────────────────────────┘
                       │
        ┌─────────────┴─────────────┐
        ▼                           ▼
┌──────────────────────────────────────────────────────┐
│              SPEC.md / spec/（OpenSpec 层）            │
│  管控内容：                                            │
│  - 具体要开发什么功能                                  │
│  - 模块边界与接口契约                                  │
│  - 任务清单与验收标准                                  │
│  - 变更历史与归档记录                                  │
└──────────────────────────────────────────────────────┘
```

- **CLAUDE.md** = 告诉 Claude Code "怎么做"（代码风格、提交流程、禁止事项）
- **SPEC.md / spec/** = 告诉 Claude Code "做什么"（功能、接口、验收标准）

## 项目结构

```
parallel-openspec-dev/
├── README.md                    # 项目说明文档
├── SKILL.md                     # 技能定义文件
├── scripts/                     # 自动化脚本
│   ├── init-project.ps1        # 项目初始化脚本
│   ├── spawn-subagents.ps1      # 并行启动子代理脚本
│   └── verify-build.ps1         # 构建验证脚本
└── references/                 # 参考文档
    ├── openspec-cli.md         # OpenSpec CLI 完整参考
    ├── error-handling.md       # 错误处理指南
    ├── communication.md        # 通信机制参考
    └── claude-md-guide.md      # CLAUDE.md 编写指南
```

## 开发流程（6 阶段）

```
阶段 1：项目初始化
  git init → openspec init → 创建 CLAUDE.md → npm install

阶段 2：探索（Explore）
  主代理研究代码库，理解技术栈、架构、依赖关系

阶段 3：创建提案（Create Proposal）
  openspec new change → 全局 SPEC.md → 模块 SPEC.md

阶段 4：并行实现（Parallel Implement）
  多个 Claude Code 子代理同时执行 openspec apply 流程

阶段 5：验证（Verify）
  eslint + npm run build / 测试 → 分析错误 → 尝试修复

阶段 6：归档（Archive）
  openspec archive → 合并 delta spec → 归档变更
```

## 快速开始

### 1. 安装依赖

确保已安装以下工具：
- Node.js 18+
- Git
- OpenSpec CLI：`npm install -g @fission-ai/openspec`

### 2. 初始化新项目

```powershell
powershell -File scripts/init-project.ps1 `
  -ProjectPath "dev_works/myproject" `
  -ProjectName "myproject" `
  -TechStack "Node.js + Express + TypeScript"
```

### 3. 并行启动子代理

```powershell
$tasks = @(
    @{ id="auth"; prompt="实现用户认证模块"; workdir="auth-module" },
    @{ id="order"; prompt="实现订单管理模块"; workdir="order-module" }
)
powershell -File scripts/spawn-subagents.ps1 `
  -ProjectPath "dev_works/myproject" `
  -TasksJson ($tasks | ConvertTo-Json) `
  -MaxParallel 2
```

### 4. 验证构建

```powershell
powershell -File scripts/verify-build.ps1 `
  -ProjectPath "dev_works/myproject"
```

## OpenSpec CLI 命令

```bash
# 设置 OpenSpec 命令别名
$OPSX = "node C:\nvm4w\nodejs\node_modules\@fission-ai\openspec\bin\openspec.js"

# 初始化项目 OpenSpec
$OPSX init [path]

# 创建新变更提案
$OPSX new change <change-name>

# 查看变更状态
$OPSX status --change <change-name>

# 验证变更
$OPSX validate <change-name>

# 归档变更（合并到主规范）
$OPSX archive <change-name>
```

## 脚本工具

| 脚本 | 用途 | 用法 |
|------|------|------|
| `init-project.ps1` | 项目初始化 | `powershell -File scripts/init-project.ps1 -ProjectPath <path> -ProjectName <name> -TechStack <stack>` |
| `spawn-subagents.ps1` | 并行启动子代理 | `powershell -File scripts/spawn-subagents.ps1 -ProjectPath <path> -TasksJson <json>` |
| `verify-build.ps1` | 构建验证 | `powershell -File scripts/verify-build.ps1 -ProjectPath <path>` |

## 错误处理

### 子代理失败（3-Strike 协议）

```
Strike 1：重新执行相同 prompt
Strike 2：换工作目录重试（排除环境污染）
Strike 3：标记 failed，人工介入
```

### 构建失败

```
Step 1：分析错误类型（语法/lint/类型/依赖）
Step 2：针对性修复
Step 3：重新 eslint + build
Step 4：2 次循环仍失败 → 通知用户
```

## 并行度指南

| 项目规模 | 推荐并行度 | 说明 |
|----------|-----------|------|
| 小（单模块） | 1 | 无需并行 |
| 中（2-3 模块） | 2 | 2 个子代理 |
| 大（4+ 模块） | 3-4 | 最多 4 个，避免资源竞争 |

## 使用场景

**适合使用此技能**：
- 用户要求"并行开发"、"多代理"、"双线开发"
- 用户提到 "openspec"、"spec-driven"
- 新项目需要初始化 + 并行模块开发
- 现有项目需要拆分为多个子代理并行工作

**不适合使用此技能**：
- 单个子代理任务（直接用 Claude Code exec）
- 简单文件编辑（直接用 edit 工具）
- 非开发任务（调研、文档等用其他技能）

## 参考资源

| 资源 | 路径 | 用途 |
|------|------|------|
| OpenSpec CLI 参考 | `references/openspec-cli.md` | OpenSpec 所有命令详解 |
| CLAUDE.md 编写指南 | `references/claude-md-guide.md` | CLAUDE.md 模板与编写原则 |
| 错误处理指南 | `references/error-handling.md` | 5 类错误处理流程 |
| 通信机制参考 | `references/communication.md` | 子代理与主代理通信设计 |

## 许可证

本项目仅供内部使用。
