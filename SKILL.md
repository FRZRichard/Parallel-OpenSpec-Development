---
name: parallel-openspec-dev
description: 并行多子代理 Claude Code + OpenSpec 驱动开发工作流。当用户要求使用多个 Claude Code 子代理并行开发、结合 OpenSpec 规范驱动流程，或提到"并行开发"、"多代理协作"、"openspec"、"spec-driven"时触发此技能。适用于新项目初始化、模块级并行开发、spec-first 开发流程。触发词：并行开发、多子代理、openspec 开发、spec-driven、双线开发。
---

# Parallel OpenSpec Development

驱动多个 Claude Code 子代理并行执行，结合 OpenSpec 规范驱动开发的完整工作流。

## 核心原则

1. **规范先行**：每个子代理必须遵循 OpenSpec 流程，不允许"直觉编程"
2. **目录隔离**：每个子代理独占工作目录，不相互覆盖文件
3. **环境前置**：依赖安装先于构建，错误修复用 eslint + build 验证
4. **主代理统筹**：任务分解、全局 SPEC、结果聚合由主代理负责
5. **CLAUDE.md 管控**：项目级工作流程、代码规范由 Claude Code 的 CLAUDE.md 约束
6. **OpenSpec 执行**：具体开发任务的拆解、规格、验证由 OpenSpec 体系负责
7. **一次性通知**：子代理完成时主动通知主代理，无需轮询

---

## 两层架构

```
┌──────────────────────────────────────────────────────┐
│              CLAUDE.md（Claude Code 层）               │
│  管控内容：                                            │
│  - 工作流程约定（如何提交、如何CodeReview）             │
│  - 代码规范（风格、命名、PR 规范）                    │
│  - 工具限制（允许/禁止哪些工具）                      │
│  - 项目上下文（背景、技术栈简介）                       │
└──────────────────────┬───────────────────────────────┘
                       │ 传递内容给子代理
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

**关系**：CLAUDE.md 告诉 Claude Code "怎么做"，SPEC.md 告诉 Claude Code "做什么"。

---

## OpenSpec CLI

```bash
# 全局路径（Windows）
OPSX="node C:\\nvm4w\\nodejs\\node_modules\\@fission-ai\\openspec\\bin\\openspec.js"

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

# 输出工件指令
$OPSX instructions <artifact> --change <change-name>
```

---

## 完整工作流（6 阶段）

```
┌─────────────────────────────────────────────────────────────┐
│ 阶段 1：项目初始化                                            │
│ git init → openspec init → 创建 CLAUDE.md → npm install     │
└──────────────────────────┬──────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 阶段 2：探索（Explore）                                       │
│ 主代理研究代码库，理解技术栈、架构、依赖关系                     │
└──────────────────────────┬──────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 阶段 3：创建提案（Create Proposal）                            │
│ openspec new change → 全局 SPEC.md → 模块 SPEC.md             │
└──────────────────────────┬──────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 阶段 4：并行实现（Parallel Implement）                         │
│ 多个 Claude Code 子代理同时执行 openspec apply 流程            │
│ 子代理完成时主动通知主代理                                      │
└──────────────────────────┬──────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 阶段 5：验证（Verify）                                        │
│ eslint + npm run build / 测试 → 分析错误 → 尝试修复           │
└──────────────────────────┬──────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 阶段 6：归档（Archive）                                       │
│ openspec archive → 合并 delta spec → 归档变更                  │
└─────────────────────────────────────────────────────────────┘
```

---

## 完整开发流程示例

以下以「用户认证模块」为例，演示从需求到归档的完整流程。

### 示例背景

**项目**：Node.js + Express REST API
**需求**：实现用户注册、登录、JWT 认证
**并行度**：2 个子代理（auth 注册登录 / profile 用户资料）

---

### 阶段 1：项目初始化

主代理执行初始化：

```bash
# 1. 创建项目目录
mkdir -p dev_works/user-auth-api

# 2. 使用脚本初始化
powershell -File scripts/init-project.ps1 `
  -ProjectPath "dev_works/user-auth-api" `
  -ProjectName "user-auth-api" `
  -TechStack "Node.js + Express + TypeScript + PostgreSQL + Prisma"

# 3. 验证结果
# ├── CLAUDE.md       ✓
# ├── spec/          ✓
# └── package.json   ✓
```

---

### 阶段 2：探索

主代理研究项目结构，理解技术栈：

```bash
cd dev_works/user-auth-api
# 阅读 README.md、package.json、现有代码结构
# 输出探索报告：tech-stack=Node.js, framework=Express, db=PostgreSQL
# 确定构建命令：npm run build, 测试命令：npm test
```

**探索输出**：`findings.md` 记录：
- 技术栈：Express + TypeScript + Prisma + JWT
- 目录结构：src/controllers / src/services / src/models
- 并行度建议：2（auth + profile 天然解耦）
- 潜在冲突：两模块都会修改 src/middleware/auth.ts（需要先在 SPEC.md 中定义清楚接口）

---

### 阶段 3：创建提案

主代理创建 OpenSpec 变更，定义全局规格：

```bash
cd dev_works/user-auth-api
$OPSX new change user-auth-feature
# 创建 spec/changes/user-auth-feature/
```

主代理编写全局 `SPEC.md`（项目总规范）：

```markdown
# 用户认证 API 规范

## 技术栈
- Node.js + Express + TypeScript
- Prisma ORM + PostgreSQL
- JWT 认证

## 模块划分
- auth-module：注册、登录、JWT 颁发
- profile-module：用户资料查询、修改

## 接口约定
- POST /api/auth/register：注册
- POST /api/auth/login：登录
- GET /api/profile/me：获取当前用户资料
- PUT /api/profile/me：修改当前用户资料

## 共享模型
- User { id, email, passwordHash, createdAt }
```

主代理编写 `spec/changes/user-auth-feature/proposal.md`（变更背景）和 `design.md`（技术方案）。

---

### 阶段 4：并行实现

主代理拆分任务，同时启动 2 个子代理：

```bash
# 任务拆分
tasks = [
  { id="auth-module", workdir="auth-module", prompt="实现用户注册登录..." },
  { id="profile-module", workdir="profile-module", prompt="实现用户资料..." }
]

# 并行启动（子代理各自执行 OpenSpec 流程）
powershell -File scripts/spawn-subagents.ps1 `
  -ProjectPath "dev_works/user-auth-api" `
  -TasksJson ($tasks | ConvertTo-Json) `
  -MaxParallel 2
```

**子代理 auth-module 执行 OpenSpec 流程**：
```
① 读 CLAUDE.md（项目规范）
② 读 SPEC.md + proposal.md + design.md（全局规格）
③ 写 auth-module/SPEC.md（模块规格）
④ 实现 src/controllers/auth.ts / src/services/auth.ts
⑤ 自验证：逐条对照 SPEC.md
⑥ 环境验证：npm install → npx eslint src/ → npm run build
⑦ 完成 → openclaw system event "Done: auth-module"
```

**子代理 profile-module 并行执行**（同上流程）。

**主代理等待通知**：收到 "Done: auth-module" + "Done: profile-module" 后，进入验证阶段。

---

### 阶段 5：验证

主代理执行整体验证：

```bash
powershell -File scripts/verify-build.ps1 `
  -ProjectPath "dev_works/user-auth-api"

# 输出：
# npm install ✓
# ESLint: 0 errors, 0 warnings ✓
# npm run build ✓
```

验证 `$OPSX status`：
```bash
$OPSX status --change user-auth-feature
# ✓ proposal.md
# ✓ design.md
# ✓ tasks.md（任务已全部 check-off）
# ✓ specs/auth-module.md
# ✓ specs/profile-module.md
```

如有问题 → 错误分析与修复循环。

---

### 阶段 6：归档

用户确认后，主代理归档变更：

```bash
$OPSX archive user-auth-feature
# → delta specs 合并到 spec/specs/
# → 变更目录移到 spec/archive/2026-03-24-user-auth-feature/
```

**最终目录结构**：
```
dev_works/user-auth-api/
├── CLAUDE.md
├── SPEC.md
├── spec/
│   ├── specs/user-auth.md    ← 已合并的规范
│   └── archive/
│       └── 2026-03-24-user-auth-feature/  ← 完整变更历史
├── auth-module/
│   ├── SPEC.md
│   └── src/controllers/auth.ts  ← 子代理产出
└── profile-module/
    ├── SPEC.md
    └── src/controllers/profile.ts
```

---

## 阶段详解

### 阶段 1：项目初始化

> 💡 **使用脚本**：推荐使用 `scripts/init-project.ps1` 自动执行
>
> ```bash
> powershell -File <skill-path>/scripts/init-project.ps1 `
>   -ProjectPath "dev_works/<project>" `
>   -ProjectName "<project>" `
>   -TechStack "<tech stack>"
> ```

**执行顺序（不可跳过）**：

```bash
# 1. 进入项目目录
cd dev_works/<project-name>

# 2. Git 初始化
git init

# 3. OpenSpec 初始化
$OPSX init .

# 4. 创建 CLAUDE.md（Claude Code 项目级规范）
#    由主代理根据项目特点手动编写（见下方模板）

# 5. 安装依赖（如果是前端/Node 项目）
npm install

# 6. 验证初始化成功
git status && $OPSX status
```

**CLAUDE.md 模板**（主代理创建）：

```markdown
# 项目名称

## 技术栈
- 语言/框架：...
- 主要依赖：...
- 构建工具：...

## 工作流程
- 提交规范：...
- CodeReview 要求：...
- 分支策略：...

## 代码规范
- 风格：...
- 命名约定：...
- 禁止事项：...

## 工具限制
- 允许使用：...
- 禁止使用：...

## 项目上下文
[项目背景、目标、约束等]
```

**初始化检查清单**：
- [ ] `.git/` 存在
- [ ] `spec/` 目录存在（OpenSpec）
- [ ] `CLAUDE.md` 存在（Claude Code 规范）
- [ ] `package.json` 存在（如果适用）
- [ ] `node_modules/` 已安装（如果适用）

---

### 阶段 2：探索（Explore）

主代理研究项目，为任务拆分做准备：

**必做事项**：
- 阅读项目 README.md
- 了解技术栈（语言、框架、主要依赖）
- 了解项目结构（目录布局、入口文件）
- 确认构建命令（`npm run build` / `go build` / 等）
- 确认测试命令（`npm test` / `pytest` / 等）
- 识别模块边界和共享依赖

**输出**：`findings.md`（探索文档），包含：
- 技术栈摘要
- 目录结构
- 模块划分建议
- 并行度建议（2-4 个子代理）
- 潜在冲突点预测

---

### 阶段 3：创建提案（Create Proposal）

**3.1 创建 OpenSpec 变更**：

```bash
cd dev_works/<project-name>
$OPSX new change <change-name>
```

这会在 `spec/changes/<change-name>/` 下创建目录结构：
```
spec/changes/<change-name>/
├── proposal.md    # 提案：为什么做这个变更
├── specs/         # 规范增量（delta specs）
│   └── *.md
├── design.md      # 设计方案
└── tasks.md       # 任务清单
```

**3.2 主代理编写全局 SPEC.md**（关键步骤）：

在 `spec/` 根目录创建 `SPEC.md`（或更新），定义：
- 项目概述
- 模块边界
- API 接口约定
- 共享数据模型
- 技术约束

**3.3 各子代理的模块 SPEC.md**：

在 `spec/changes/<change-name>/specs/` 下，各子代理后续会创建自己的模块规范。

---

### 阶段 4：并行实现（Parallel Implement）

#### 4.1 任务拆分

主代理将变更拆分为独立模块，每个子代理负责一个模块。

**拆分原则**：
| 原则 | 说明 |
|------|------|
| 模块边界清晰 | 文件重叠率 < 5% |
| 独立可运行 | 不依赖其他模块的中间产物 |
| 粒度适中 | 单模块 10-30 分钟 |

**输出**：子任务列表，包含：
```json
{
  "id": "module-A",
  "description": "实现用户认证模块",
  "workingDir": "dev_works/<project>/module-A",
  "changeName": "<change-name>",
  "estimatedMinutes": 20
}
```

#### 4.2 并行启动子代理

> 💡 **使用脚本**：可使用 `scripts/spawn-subagents.ps1` 自动启动
>
> ```bash
> $tasks = @(
>     @{ id="module-A"; prompt="..."; workdir="module-A" },
>     @{ id="module-B"; prompt="..."; workdir="module-B" }
> )
> powershell -File <skill-path>/scripts/spawn-subagents.ps1 `
>   -ProjectPath "dev_works/<project>" `
>   -TasksJson ($tasks | ConvertTo-Json) `
>   -MaxParallel 4
> ```

**子代理启动命令模板（带一次性通知）**：

```bash
claude --permission-mode bypassPermissions --print '<prompt>' \
  && openclaw system event --text "Done: <module-name>" --mode now \
  || openclaw system event --text "Failed: <module-name>" --mode now
```

**说明**：
- `&&` 前置条件：Claude Code 成功退出（exit code = 0）→ 发 "Done" 通知
- `||` 前置条件：Claude Code 失败退出（exit code ≠ 0）→ 发 "Failed" 通知
- 只发一次通知，主代理收到后自动激活处理

**子代理 Prompt 模板（OpenSpec 强制流程）**：

```
# 模块开发任务 — OpenSpec 流程（强制执行）

## 项目信息
- 项目路径：<project-path>
- OpenSpec 变更名：<change-name>
- 技术栈：<tech-stack>

## 第一步：阅读项目规范（两层都要读）
请按顺序阅读以下文件：
1. <project-path>/CLAUDE.md（Claude Code 项目级规范，约束工作流程和代码规范）
2. <project-path>/SPEC.md（OpenSpec 项目全局规范，理解整体架构）
3. <project-path>/spec/changes/<change-name>/proposal.md（变更提案）
4. <project-path>/spec/changes/<change-name>/design.md（设计方案）

## 第二步：初始化本模块规范
在 <module-path>/SPEC.md 中创建本模块的详细规格：
- 模块概述与职责
- 功能列表（逐条编号）
- 数据结构/函数签名
- 错误处理策略
- 与其他模块的接口调用关系

## 第三步：实现代码
严格按照 <module-path>/SPEC.md 实现代码，并遵循 CLAUDE.md 中的所有规范。

## 第四步：自验证
逐条对照 SPEC.md，验证每一条功能都已正确实现。如有不符，立即修复。

## 第五步：环境验证
前端/Node 项目必须执行：
1. npm install（如有新依赖）
2. npx eslint src/（检查代码质量）
3. npm run build（验证构建通过）

如有任何错误：
- 分析 eslint 错误信息，修复代码问题
- 如是依赖问题，执行 npm install 解决
- 修复后重新验证 build

## 第六步：输出报告
完成后输出：
- 完成的功能清单（对照 SPEC.md 逐条打勾）
- 创建/修改的关键文件列表
- eslint + build 验证结果
```

#### 4.3 通知机制（一次性）

子代理完成后主动通知主代理，无需轮询。

**通知格式**：
```
# 成功时
Done: <module-name>

# 失败时
Failed: <module-name>
```

**主代理收到通知后的处理**：
1. 收到 "Done" → 记录该模块完成
2. 收到 "Failed" → 按 3-Strike 协议处理
3. 所有子代理完成 → 进入阶段 5 验证

**监控（可选）**：

如果需要手动检查子代理状态：

```bash
# 查看所有运行中的进程
process action=list

# 查看特定进程
process action=poll sessionId:<id>
process action=log sessionId:<id>

# 终止卡住的进程
process action=kill sessionId:<id>
```

> ⚠️ 主动通知已足够，无需持续轮询。只有在子代理长时间无响应时才手动检查。

---

### 阶段 5：验证（Verify）

所有子代理完成后，主代理执行整体验证：

#### 5.1 构建验证

> 💡 **使用脚本**：可使用 `scripts/verify-build.ps1` 自动验证
>
> ```bash
> powershell -File <skill-path>/scripts/verify-build.ps1 `
>   -ProjectPath "dev_works/<project>" `
>   [-ModulePath "<module>"] `
>   [-Strict]
> ```

**手动验证**：
```bash
# 前端项目
npm install
npx eslint src/ --max-warnings=0
npm run build

# 或其他项目
<对应的 lint 命令>
<对应的 build 命令>
```

#### 5.2 错误分析与修复

**分析优先级**：
1. **语法错误** → 直接修复
2. **ESLint 错误** → 分析规则违规，修复代码
3. **依赖缺失** → `npm install` 安装后重试
4. **类型错误** → 更新类型定义或修复代码
5. **接口不一致** → 对照 SPEC.md 确认接口契约，以 SPEC.md 为准

**修复循环**：
```
发现错误 → 分析原因 → 修复代码 → eslint + build 验证 → 仍有问题？→ 重新分析
```

如果同一错误经过 2 次修复循环仍失败，启动人工介入（告知用户具体问题）。

#### 5.3 OpenSpec 验证

```bash
$OPSX validate <change-name>
$OPSX status --change <change-name>
```

确保所有 artifact（proposal.md、specs、design.md、tasks.md）都已完成。

---

### 阶段 6：归档（Archive）

```bash
$OPSX archive <change-name>
```

**归档效果**：
1. 将 delta specs 合并到 `spec/specs/` 主规范
2. 将变更目录移到 `spec/archive/<date>-<change-name>/`
3. 保持完整的审计历史

**归档前置条件**：
- 所有任务已完成（`$OPSX status` 全绿）
- 构建通过
- 用户确认可以归档

---

## 目录结构规范

```
dev_works/
└── <project-name>/
    ├── CLAUDE.md                    ← Claude Code 项目级规范（主代理创建）
    ├── SPEC.md                      ← OpenSpec 项目全局规范（主代理创建）
    ├── spec/                        ← OpenSpec 目录
    │   ├── specs/                   ← 主规范
    │   │   └── *.md
    │   └── changes/
    │       ├── <change-name>/       ← 当前变更
    │       │   ├── proposal.md
    │       │   ├── design.md
    │       │   ├── tasks.md
    │       │   └── specs/
    │       └── archive/             ← 已归档变更
    ├── module-A/                   ← 子代理 A 工作区
    │   ├── SPEC.md                  ← 模块 A 规范
    │   └── (实现文件...)
    ├── module-B/                   ← 子代理 B 工作区
    │   ├── SPEC.md
    │   └── (实现文件...)
    └── (其他模块...)
```

**文件职责分工**：
| 文件 | 制定者 | 用途 |
|------|--------|------|
| `CLAUDE.md` | 主代理（初始化时） | Claude Code 的工作流程约束、代码规范 |
| `SPEC.md` | 主代理（初始化时） | OpenSpec 的项目全局规格 |
| `spec/changes/*/proposal.md` | 主代理（创建变更时） | 变更背景与目标 |
| `spec/changes/*/design.md` | 主代理（创建变更时） | 技术设计方案 |
| `spec/changes/*/tasks.md` | 主代理（创建变更时） | 任务清单 |
| `<module>/SPEC.md` | 子代理（实现时） | 模块级功能规格 |

---

## 并行度指南

| 项目规模 | 推荐并行度 | 说明 |
|----------|-----------|------|
| 小（单模块） | 1 | 无需并行 |
| 中（2-3 模块） | 2 | 2 个子代理 |
| 大（4+ 模块） | 3-4 | 最多 4 个，避免资源竞争 |

**超过 4 个模块**：分批执行，先跑 4 个，等待完成后启动下一批。

---

## 错误处理协议

### 子代理失败（3-Strike）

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

### OpenSpec 状态异常

- 有未完成的 artifact → 检查子代理日志，决定重试或跳过
- 验证失败 → 检查 spec 格式，修复后重新 validate

---

## 参考资源

| 资源 | 路径 | 用途 |
|------|------|------|
| OpenSpec CLI 参考 | `references/openspec-cli.md` | OpenSpec 所有命令详解 |
| CLAUDE.md 编写指南 | `references/claude-md-guide.md` | CLAUDE.md 模板与编写原则 |
| 错误处理指南 | `references/error-handling.md` | 5 类错误处理流程 |
| 通信机制参考 | `references/communication.md` | 子代理与主代理通信设计 |

## 脚本工具

| 脚本 | 用途 | 用法 |
|------|------|------|
| `scripts/init-project.ps1` | 项目初始化 | `powershell -File scripts/init-project.ps1 -ProjectPath <path> -ProjectName <name> -TechStack <stack>` |
| `scripts/spawn-subagents.ps1` | 并行启动子代理 | `powershell -File scripts/spawn-subagents.ps1 -ProjectPath <path> -TasksJson <json>` |
| `scripts/verify-build.ps1` | 构建验证 | `powershell -File scripts/verify-build.ps1 -ProjectPath <path> [-ModulePath <module>]` |

---

## 使用时机

**使用此技能**：
- 用户要求"并行开发"、"多代理"、"双线开发"
- 用户提到 "openspec"、"spec-driven"
- 新项目需要初始化 + 并行模块开发
- 现有项目需要拆分为多个子代理并行工作

**不使用此技能**：
- 单个子代理任务（直接用 Claude Code exec）
- 简单文件编辑（直接用 edit 工具）
- 非开发任务（调研、文档等用其他技能）

---

## 使用指南

### 如何触发技能

直接告诉我你的需求即可，无需特定命令。触发示例：
- "我要做一个电商后台，分三个模块并行开发"
- "用 openspec + Claude Code 开发一个 REST API"
- "帮我用多子代理方式开发用户认证模块"
- "我要开发新项目，使用 spec-driven 流程"

---

### 你需要提供的信息

| 信息 | 必填 | 说明 | 示例 |
|------|------|------|------|
| 项目名称 | ✅ | 英文名，用于目录命名 | `user-auth-api` |
| 技术栈 | ✅ | 语言、框架、数据库等 | `Java Spring Boot + PostgreSQL` |
| 功能需求 | ✅ | 要开发的具体功能 | "用户注册登录、商品增删改查、订单管理" |
| 工作目录 | 可选 | 不填则默认 `dev_works/<project-name>` | `dev_works/myproject` |
| 并行模块 | 可选 | 不填则我来决定 | "3 个模块并行" |
| 特殊约束 | 可选 | 代码规范、禁用技术等 | "禁止使用 Lombok、不允许 any 类型" |

---

### 标准交互流程

```
┌─────────────────────────────────────────────────────────────┐
│ 你：描述需求（项目名 + 技术栈 + 功能需求）                      │
└──────────────────────────┬────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 我：确认信息，分析模块边界，提出并行方案                        │
│     询问你：并行度、模块划分是否合适                          │
└──────────────────────────┬────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 你：确认 / 补充 / 修改                                       │
└──────────────────────────┬────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 我：启动完整流程                                            │
│                                                              │
│  阶段 1：初始化 → 阶段 2：探索 → 阶段 3：提案              │
│  → 阶段 4：并行实现 → 阶段 5：验证 → 阶段 6：归档           │
└──────────────────────────┬────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 并行开发进行中：我主动汇报每个里程碑                          │
│   - 子代理启动完成 → 通知你                                 │
│   - 子代理完成 → 通知你 + 结果摘要                          │
│   - 验证通过 → 通知你                                       │
└──────────────────────────┬────────────────────────────────┘
                           ▼
┌─────────────────────────────────────────────────────────────┐
│ 你：确认归档 or 提出修改意见                                  │
└─────────────────────────────────────────────────────────────┘
```

---

### 交互示例

**你（触发）**：
```
我要做一个电商后台 API，使用 Java Spring Boot + MySQL。
分三个模块：用户模块（注册登录）、商品模块（CRUD）、订单模块（下单查单）。
用并行开发。
```

**我（确认）**：
```
了解。方案如下：

并行度：3 个子代理（用户 / 商品 / 订单）
工作目录：dev_works/ecommerce-api

模块划分：
├─ user-module：用户注册、登录、JWT
├─ product-module：商品增删改查、分类
└─ order-module：下单、订单查询、状态管理

技术栈：Java 17 + Spring Boot 3 + MyBatis-Plus + JWT
构建命令：mvn clean package
规范约束：禁止 Lombok、使用 MyBatis-Plus 注解

确认无误？我开始执行。
```

**你（确认）**：
```
可以，开始吧。
```

**我启动完整流程，后续主动汇报进度。**

---

### 沟通原则

1. **需求一次说清楚**：技术栈、功能需求、并行模块数尽量一次性提供，减少来回
2. **我的里程碑汇报**：并行开发过程中，我会在关键节点主动通知你（启动、完成、验证）
3. **你的决策点**：只在关键节点需要你确认（方案确认、归档确认）
4. **随时可干预**：开发过程中你可以随时介入，提出修改意见或终止任务

---

### 常见问题

**Q：我不确定模块怎么拆分，怎么办？**
A：告诉我你的功能需求，我来分析和提议模块划分方案。

**Q：能中途变更需求吗？**
A：可以。在子代理完成前告诉我变更内容，我会重新评估是否需要重启。

**Q：子代理失败了怎么办？**
A：我会按 3-Strike 协议处理，重试后仍失败会通知你决定是跳过还是修复。

---

## 两层架构说明

| 层级 | 文件 | 约束对象 | 生命周期 |
|------|------|---------|---------|
| **Claude Code 层** | `CLAUDE.md` | 所有子代理的工作方式（流程、规范、限制） | 项目级，跨变更 |
| **OpenSpec 层** | `spec/` | 具体开发任务（做什么、功能规格） | 随变更创建和归档 |

**简单理解**：
- **CLAUDE.md** = 告诉子代理"怎么做"（代码风格、提交流程、禁止事项）
- **SPEC.md / spec/** = 告诉子代理"做什么"（功能、接口、验收标准）

两者配合，构成完整的项目治理体系。
