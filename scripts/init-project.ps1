#Requires -Version 5.1
<#
.SYNOPSIS
  并行开发项目初始化脚本
.DESCRIPTION
  初始化 git + OpenSpec + CLAUDE.md + npm 依赖
  用于 parallel-openspec-dev 技能的第 1 阶段
.PARAMETER ProjectPath
  项目根目录路径
.PARAMETER ProjectName
  项目名称（用于生成 CLAUDE.md）
.PARAMETER TechStack
  技术栈描述（用于 CLAUDE.md）
.PARAMETER SkipNpm
  跳过 npm install（如非 Node 项目）
.EXAMPLE
  .\init-project.ps1 -ProjectPath "C:\Users\Richard\dev_works\myproject" -ProjectName "myproject" -TechStack "Node.js + Express + TypeScript"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectPath,

    [Parameter(Mandatory=$true)]
    [string]$ProjectName,

    [Parameter(Mandatory=$false)]
    [string]$TechStack = "未指定",

    [Parameter(Mandatory=$false)]
    [switch]$SkipNpm
)

$ErrorActionPreference = "Stop"
$OPSX = "node C:\nvm4w\nodejs\node_modules\@fission-ai\openspec\bin\openspec.js"

# 颜色输出
function Write-Step { param([string]$msg) Write-Host "[初始化] $msg" -ForegroundColor Cyan }
function Write-Success { param([string]$msg) Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Warn { param([string]$msg) Write-Host "[WARN] $msg" -ForegroundColor Yellow }
function Write-Fail { param([string]$msg) Write-Host "[FAIL] $msg" -ForegroundColor Red }

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  并行开发项目初始化" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta
Write-Host ""

# 1. 创建项目目录
Write-Step "创建项目目录..."
if (!(Test-Path $ProjectPath)) {
    New-Item -ItemType Directory -Path $ProjectPath -Force | Out-Null
    Write-Success "目录已创建: $ProjectPath"
} else {
    Write-Warn "目录已存在: $ProjectPath"
}

# 2. Git 初始化
Write-Step "Git 初始化..."
Set-Location $ProjectPath
if (!(Test-Path ".git")) {
    git init
    Write-Success "Git 已初始化"
} else {
    Write-Warn "Git 已初始化，跳过"
}

# 3. OpenSpec 初始化
Write-Step "OpenSpec 初始化..."
try {
    & node C:\nvm4w\nodejs\node_modules\@fission-ai\openspec\bin\openspec.js init . 2>&1 | Out-Null
    if (Test-Path "spec") {
        Write-Success "OpenSpec 已初始化"
    } else {
        throw "OpenSpec init 未生成 spec 目录"
    }
} catch {
    Write-Fail "OpenSpec 初始化失败: $_"
    exit 1
}

# 4. 创建 CLAUDE.md
Write-Step "创建 CLAUDE.md..."
$claudeMd = @"
# $ProjectName

## 项目简介
[在此添加项目描述]

## 技术栈
- $TechStack

## 工作流程

### 分支策略
- main：生产环境代码
- develop：开发主分支
- feature/*：功能分支

### 提交规范
- feat：新功能
- fix：错误修复
- docs：文档更新
- refactor：重构
- test：测试

### CodeReview 要求
- 所有 PR 必须有至少 1 个 reviewer 批准
- 必须通过 ESLint 检查
- 必须通过构建测试

## 代码规范

### 风格
- 使用 ESLint + Prettier
- TypeScript strict 模式
- 禁止 any 类型

### 命名约定
- 组件：PascalCase
- 工具函数：camelCase
- 常量：UPPER_SNAKE_CASE

### 禁止事项
- 禁止在代码中硬编码 secrets
- 禁止 console.log（生产代码）
- 禁止 any 类型

## 工具限制

### 允许使用
- Read, Edit, Write, Bash, Glob, Grep

### 禁止使用
- WebFetch（禁止访问外部 URL）
- Browser（禁止自动化浏览器）

## 验收标准
- 构建通过：npm run build 成功
- ESLint 通过：npx eslint src/ 无警告
"@

Set-Content -Path "$ProjectPath\CLAUDE.md" -Value $claudeMd -Encoding UTF8
Write-Success "CLAUDE.md 已创建"

# 5. npm 初始化（如果存在 package.json）
if (!$SkipNpm -and (Test-Path "package.json")) {
    Write-Step "安装 npm 依赖..."
    try {
        npm install 2>&1 | Out-Null
        if (Test-Path "node_modules") {
            Write-Success "npm 依赖已安装"
        }
    } catch {
        Write-Warn "npm install 失败: $_"
    }
} elseif (!$SkipNpm) {
    Write-Warn "未找到 package.json，跳过 npm install"
}

# 6. 验证
Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  初始化检查清单" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

$checks = @(
    @{ name = ".git/ 目录"; pass = (Test-Path ".git") },
    @{ name = "spec/ 目录"; pass = (Test-Path "spec") },
    @{ name = "CLAUDE.md"; pass = (Test-Path "CLAUDE.md") },
    @{ name = "package.json"; pass = (Test-Path "package.json") }
)

$allPass = $true
foreach ($check in $checks) {
    $status = if ($check.pass) { "✓" } else { "✗" }
    $color = if ($check.pass) { "Green" } else { "Red" }
    Write-Host "  [$status] $($check.name)" -ForegroundColor $color
    if (!$check.pass) { $allPass = $false }
}

if (!$SkipNpm -and (Test-Path "package.json")) {
    $npmCheck = (Test-Path "node_modules")
    $status = if ($npmCheck) { "✓" } else { "✗" }
    $color = if ($npmCheck) { "Green" } else { "Yellow" }
    Write-Host "  [$status] node_modules/"; -ForegroundColor $color
    if (!$npmCheck) { $allPass = $false }
}

Write-Host ""
if ($allPass) {
    Write-Success "项目初始化完成！"
} else {
    Write-Warn "部分检查未通过，请检查上述失败项"
}

Write-Host ""
Write-Host "项目路径: $ProjectPath" -ForegroundColor White
Write-Host ""
