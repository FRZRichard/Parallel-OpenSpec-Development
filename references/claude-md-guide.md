# CLAUDE.md 编写指南

## 什么是 CLAUDE.md

`CLAUDE.md` 是 Claude Code 在项目目录中自动发现的指令文件。当 Claude Code 在一个目录下启动时，它会自动读取该目录及所有父目录中的 `CLAUDE.md` 并将其作为系统上下文的一部分。

**注意**：`claude init` 在 `--print` 非交互模式下不会自动创建 `CLAUDE.md`，需要主代理手动创建。

---

## CLAUDE.md vs SPEC.md

| 维度 | CLAUDE.md | SPEC.md / spec/ |
|------|-----------|-----------------|
| **目的** | 项目工作规范 | 功能开发规格 |
| **制定者** | 主代理（初始化时） | 主代理（规划时）+ 子代理（模块级） |
| **内容** | 流程约束、代码规范、工具限制 | 功能定义、接口契约、任务清单 |
| **生命周期** | 跨变更，持久 | 随变更创建和归档 |
| **约束对象** | Claude Code 行为 | 具体代码实现 |
| **格式** | 自由格式（Markdown） | OpenSpec 结构化格式 |

**关系**：CLAUDE.md 告诉 Claude Code "怎么做"，SPEC.md 告诉它"做什么"。

---

## CLAUDE.md 核心章节

### 1. 项目概述

```markdown
# <项目名称>

## 项目简介
[一句话描述项目是什么]

## 技术栈
- 运行时：Node.js 20+
- 框架：Next.js 14 (App Router)
- 语言：TypeScript 5+
- 数据库：PostgreSQL 16
- ORM：Prisma
```

### 2. 工作流程

```markdown
## 工作流程

### 分支策略
- main：生产环境代码
- develop：开发主分支
- feature/*：功能分支
- hotfix/*：紧急修复分支

### 提交规范
- feat：新功能
- fix：错误修复
- docs：文档更新
- style：代码格式（不影响功能）
- refactor：重构
- test：测试
- chore：构建/工具

### CodeReview 要求
- 所有 PR 必须有至少 1 个 reviewer 批准
- 必须通过 ESLint + TypeScript 检查
- 必须通过单元测试
```

### 3. 代码规范

```markdown
## 代码规范

### 风格
- 使用 ESLint + Prettier
- TypeScript strict 模式
- 禁止 any 类型

### 命名约定
- 组件：PascalCase（如 UserProfile.tsx）
- 工具函数：camelCase（如 formatDate.ts）
- 常量：UPPER_SNAKE_CASE
- 文件夹：kebab-case

### 禁止事项
- 禁止直接操作 DOM（使用框架 API）
- 禁止在组件中直接使用 API（通过 hooks 封装）
- 禁止魔法数字（使用常量）
```

### 4. 工具限制

```markdown
## 工具限制

### 允许使用
- Read, Edit, Write：文件操作
- Bash：执行脚本和命令
- Glob：文件查找
- Grep：代码搜索

### 禁止使用
- WebFetch：禁止访问外部 URL
- Browser：禁止自动化浏览器
-麦克风/相机：禁止访问硬件设备
```

### 5. 环境配置

```markdown
## 环境配置

### 环境变量
- NODE_ENV：development / production / test
- DATABASE_URL：PostgreSQL 连接字符串
- API_SECRET：API 密钥

### 依赖安装
- 生产依赖：npm install --save
- 开发依赖：npm install --save-dev
- 新增依赖后必须运行 npm run build 验证
```

---

## CLAUDE.md 模板

```markdown
# <项目名称>

## 项目简介
[一句话描述]

## 技术栈
- 语言/运行时：
- 框架：
- 数据库：
- 其他关键依赖：

## 工作流程
- 分支策略：
- 提交规范：
- CodeReview 要求：

## 代码规范
- 风格检查：
- 命名约定：
- 禁止事项：

## 工具限制
- 允许：
- 禁止：

## 项目上下文
[背景、目标、约束]

## 验收标准
- 构建通过：npm run build 成功
- ESLint 通过：npx eslint src/ 无警告
- 测试通过：npm test 全部通过
```

---

## 编写原则

1. **简洁优先**：不要复制粘贴整篇规范，只写 Claude Code 需要知道的核心约束
2. **可执行**：规范必须是可验证的（"构建必须通过"而非"代码要好"）
3. **分层**：通用规范放顶/父级 CLAUDE.md，特定规范放子目录
4. **覆盖常见场景**：提交规范、错误处理、依赖管理

---

## 常见反模式

❌ **太长**：把 README 内容全复制进去
❌ **模糊**："代码要写得好"（Claude Code 不知道什么是好）
❌ **冲突**：与 SPEC.md 规定矛盾
❌ **过时**：规范不更新，代码变了但规范没变

✅ **简洁**：只写 Claude Code 需要遵守的核心规则
✅ **具体**："ESLint 必须通过"而非"代码质量要好"
✅ **同步**：规范与 SPEC.md 各司其职，不重叠
✅ **更新**：每次变更后检查是否需要更新 CLAUDE.md
