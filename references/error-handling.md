# 错误处理指南

## 错误分类与处理策略

### 类型 1：子代理 Claude Code 执行失败

**识别**：进程 exit code ≠ 0，或 `process action=poll` 返回非正常状态

**处理流程**：
```
Strike 1：重试（相同 prompt，相同 workdir）
    ↓ 失败
Strike 2：优化 prompt，换新 workdir 重试
    ↓ 失败
Strike 3：标记 failed，通知用户，决定是否跳过该模块
```

**可能原因**：
- Claude Code API 超时
- 网络不稳定
- prompt 中的路径不存在
- 权限问题

---

### 类型 2：构建失败（npm run build 失败）

**识别**：`npm run build` 返回 exit code ≠ 0

**处理流程**：
```
Step 1：分析错误类型
    ├── 语法错误（SyntaxError）
    ├── ESLint 错误
    ├── TypeScript 类型错误
    ├── 依赖缺失（Module not found）
    ├── 运行时错误（RuntimeError）
    └── 链接错误（LinkError）

Step 2：针对性修复
    ├── 语法/类型错误 → 修复代码
    ├── ESLint 错误 → 分析规则，修复代码
    ├── 依赖缺失 → npm install
    └── 链接错误 → 检查 imports/exports

Step 3：重新验证
    npm install
    npx eslint src/ --max-warnings=0
    npm run build

Step 4：2 次循环仍失败 → 通知用户
```

**常见 ESLint 错误修复**：
```
错误：no-unused-vars
修复：删除未使用的变量或加 _ 前缀

错误：no-console
修复：删除 console.log 或配置允许

错误：import/order
修复：按字母顺序排列 imports

错误：no-var
修复：改用 const/let
```

---

### 类型 3：OpenSpec 状态异常

**识别**：`$OPSX validate <change-name>` 返回验证失败

**处理流程**：
```
检查哪种 artifact 失败：
├── proposal.md 缺失/不完整 → 补充 proposal 内容
├── design.md 缺失/不完整 → 补充 design 内容
├── tasks.md 缺失/不完整 → 补充 tasks 内容
└── specs/*.md 不一致 → 对照 design.md 修复 specs

重新验证：
$OPSX validate <change-name>
```

---

### 类型 4：文件冲突

**识别**：两个子代理写入了同一个文件

**预防**（最佳）：
- 任务拆分时确保模块边界清晰
- 各子代理 workdir 完全隔离

**处理**：
```
检测到冲突：
1. 标记冲突文件
2. 对比两个版本的内容
3. 主代理判断保留哪个版本（或手动合并）
4. 通知用户冲突及处理结果
```

---

### 类型 5：依赖安装失败

**识别**：`npm install` 返回 exit code ≠ 0

**常见原因**：
- npm registry 访问问题
- 版本冲突
- 磁盘空间不足

**处理**：
```
Step 1：检查网络
npm config get registry

Step 2：清理缓存重试
npm cache clean --force
npm install

Step 3：检查 package.json
- 是否有语法错误
- 依赖版本是否合理

Step 4：使用镜像（如果需要）
npm install --registry=https://registry.npmmirror.com
```

---

## 错误日志记录

每次错误必须记录到 `progress.md`：

```markdown
| 错误类型 | 模块 | 尝试次数 | 错误信息 | 处理结果 |
|----------|------|---------|---------|---------|
| 构建失败 | module-A | 2 | ESLint: no-unused-vars | 已修复 |
| 子代理失败 | module-B | 3 | API timeout | 已跳过，通知用户 |
```

---

## 3-Strike 协议速查

| Strike | 动作 | 条件 |
|--------|------|------|
| 1 | 相同 prompt，相同 workdir 重试 | 首次失败 |
| 2 | 优化 prompt，新 workdir 重试 | Strike 1 失败 |
| 3 | 标记 failed，人工介入 | Strike 2 失败 |

---

## 错误处理检查清单

- [ ] 每个错误都记录在 progress.md
- [ ] 同一错误不重复 3 次以上
- [ ] 用户及时收到失败通知
- [ ] 失败模块不影响其他并行模块
- [ ] 错误解决后重新验证
