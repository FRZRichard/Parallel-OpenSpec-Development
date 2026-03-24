# 通信机制参考

> 子代理与主代理之间的通信机制设计

---

## 核心设计：一次性主动通知

子代理完成后**主动通知**主代理，主代理收到通知后自动激活处理。无需轮询、无状态文件、最小化 token 消耗。

---

## 通信流程

```
主代理（发起者）                          子代理（执行者）
     │                                         │
     │  ──── 启动子代理（prompt + workdir） ──→│
     │                                         │
     │                                    Claude Code 执行中
     │                                         │
     │                                    Claude Code 完成
     │                                         │
     │  ←────── openclaw system event ──────── │
     │         "Done: module-A"                   │
     │                                           │
     ▼                                           ▼
主代理被唤醒，                              进程结束
处理下一阶段
```

---

## 通知机制详解

### 命令格式

```bash
# 成功通知
claude --permission-mode bypassPermissions --print '<prompt>' \
  && openclaw system event --text "Done: <module-name>" --mode now \
  || openclaw system event --text "Failed: <module-name>" --mode now
```

### 语义

| 前置条件 | 执行的操作 | 含义 |
|---------|-----------|------|
| Claude Code exit code = 0 | `&&` 触发 "Done" 通知 | 任务成功完成 |
| Claude Code exit code ≠ 0 | `||` 触发 "Failed" 通知 | 任务执行失败 |

### 为什么用 `&&` 和 `||`

```bash
# 等价于：
if claude --print '<prompt>'; then
    openclaw system event --text "Done: module-A" --mode now
else
    openclaw system event --text "Failed: module-A" --mode now
fi
```

- **保证只发一次**：无论成功还是失败，都恰好发一条通知
- **保证正确性**：只有 Claude Code 真正完成才发 "Done"，不是开始时
- **保证可靠性**：`&&` 和 `||` 是 bash 内置，不依赖外部脚本

---

## 主代理接收通知

主代理通过 `systemEvent` 类型的 cron job 或直接响应接收通知：

```javascript
// 主代理配置（示例）
{
  "sessionTarget": "main",
  "payload": {
    "kind": "systemEvent",
    "text": "Done: *"
  }
}
```

当主代理收到 "Done: module-A" 通知时：
1. 记录 module-A 已完成
2. 检查是否所有子代理都已完成
3. 如果全部完成 → 进入阶段 5 验证
4. 如果有失败的 → 按 3-Strike 协议处理

---

## 状态追踪

主代理维护一个简单的状态表：

```json
{
  "project": "myproject",
  "change": "user-auth",
  "agents": {
    "module-A": { "status": "done", "notifiedAt": "2026-03-24T12:30:00" },
    "module-B": { "status": "running", "startedAt": "2026-03-24T12:25:00" },
    "module-C": { "status": "failed", "notifiedAt": "2026-03-24T12:35:00", "error": "npm install failed" }
  },
  "allComplete": false
}
```

主代理收到通知后更新状态。

---

## 通知消息格式

| 状态 | 消息格式 | 示例 |
|------|---------|------|
| 成功 | `Done: <module-name>` | `Done: auth-module` |
| 失败 | `Failed: <module-name>` | `Failed: auth-module` |

**注意**：消息要简洁，主代理根据模块名查询详细状态。

---

## 为什么不使用轮询

| 方案 | 优点 | 缺点 |
|------|------|------|
| **轮询（cron）** | 实时 | token 消耗大、需要独立 session |
| **一次性通知** ✅ | 最小化 token、无需独立 session | 晚一点才知道完成 |

对于开发任务（10-30 分钟），晚 1 秒或晚 5 秒知道完成没有本质区别。一次性通知的简单性和 token 效率远优于轮询。

---

## 异常情况处理

### 子代理长时间无响应

如果子代理启动后长时间没有完成通知（超过预期时间 3 倍）：

```bash
# 手动检查状态
process action=list
process action=poll sessionId:<id>
```

如果进程已消失但没有收到通知 → 可能崩溃，按 Failed 处理。

### 通知丢失

如果主代理没有收到通知（极罕见）：

- 下次 heartbeat 时主代理主动检查 `process action=list`
- 发现所有相关进程都已结束 → 手动查询各模块输出

### 并行度控制

超过 4 个模块时分批执行：

```
批次 1: module-A, module-B, module-C, module-D → 等待全部完成
批次 2: module-E, module-F → 等待全部完成
...
```

每批次完成后才启动下一批，确保主代理能正确追踪。

---

## 快速参考

| 场景 | 命令 |
|------|------|
| 启动带通知的子代理 | `claude --print '<prompt>' && openclaw system event --text "Done: X" --mode now \|\| openclaw system event --text "Failed: X" --mode now` |
| 手动检查子代理状态 | `process action=list` |
| 终止卡住的子代理 | `process action=kill sessionId:<id>` |
