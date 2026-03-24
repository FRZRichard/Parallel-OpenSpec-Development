#Requires -Version 5.1
<#
.SYNOPSIS
  构建验证脚本
.DESCRIPTION
  执行 npm install + eslint + build 验证
  用于 parallel-openspec-dev 技能的第 5 阶段
.PARAMETER ProjectPath
  项目根目录路径
.PARAMETER ModulePath
  可选，指定模块路径（相对于 ProjectPath）
.PARAMETER Strict
  严格模式：ESLint 警告也视为失败
.EXAMPLE
  .\verify-build.ps1 -ProjectPath "C:\proj"
  .\verify-build.ps1 -ProjectPath "C:\proj" -ModulePath "module-A" -Strict
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectPath,

    [Parameter(Mandatory=$false)]
    [string]$ModulePath = "",

    [Parameter(Mandatory=$false)]
    [switch]$Strict
)

$ErrorActionPreference = "Continue"

# 颜色输出
function Write-Step { param([string]$msg) Write-Host "[VERIFY] $msg" -ForegroundColor Cyan }
function Write-Success { param([string]$msg) Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Warn { param([string]$msg) Write-Host "[WARN] $msg" -ForegroundColor Yellow }
function Write-Fail { param([string]$msg) Write-Host "[FAIL] $msg" -ForegroundColor Red }

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  构建验证" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta
Write-Host ""

$targetPath = if ($ModulePath) {
    Join-Path $ProjectPath $ModulePath
} else {
    $ProjectPath
}

Write-Info "目标路径: $targetPath"
Write-Host ""

# 切换到目标目录
Push-Location $targetPath

$results = @{
    npmInstall = @{ success = $false; output = ""; exitCode = -1 }
    eslint = @{ success = $false; output = ""; exitCode = -1; warnings = 0 }
    build = @{ success = $false; output = ""; exitCode = -1 }
}

$overallSuccess = $true

# 1. npm install
Write-Step "Step 1: npm install..."
if (Test-Path "package.json") {
    try {
        $installOutput = npm install 2>&1
        $installExit = $LASTEXITCODE
        $results.npmInstall.exitCode = $installExit
        $results.npmInstall.output = $installOutput

        if ($installExit -eq 0) {
            Write-Success "npm install 成功"
            $results.npmInstall.success = $true
        } else {
            Write-Fail "npm install 失败 (exit code: $installExit)"
            $overallSuccess = $false
        }
    } catch {
        Write-Fail "npm install 异常: $_"
        $results.npmInstall.output = $_.Exception.Message
        $overallSuccess = $false
    }
} else {
    Write-Warn "未找到 package.json，跳过 npm install"
    $results.npmInstall.success = $true  # 跳过不算失败
}
Write-Host ""

# 2. ESLint
Write-Step "Step 2: ESLint 检查..."
if (Test-Path "package.json") {
    $hasEslint = (Get-Content "package.json" -Raw | ConvertFrom-Json).devDependencies.eslint `
        -or (Get-Content "package.json" -Raw | ConvertFrom-Json).dependencies.eslint

    if ($hasEslint) {
        try {
            $eslintOutput = npx eslint src/ --format json 2>&1
            $eslintExit = $LASTEXITCODE
            $results.eslint.exitCode = $eslintExit
            $results.eslint.output = $eslintOutput

            # 解析 ESLint JSON 输出
            $eslintJson = $eslintOutput | ConvertFrom-Json -ErrorAction SilentlyContinue
            $errorCount = 0
            $warningCount = 0
            if ($eslintJson -is [Array] -and $eslintJson.Count -gt 0) {
                foreach ($file in $eslintJson) {
                    $errorCount += $file.errorCount
                    $warningCount += $file.warningCount
                }
            }
            $results.eslint.warnings = $warningCount

            if ($eslintExit -eq 0 -and (!$Strict -or $warningCount -eq 0)) {
                if ($warningCount -gt 0) {
                    Write-Warn "ESLint 通过，但有 $warningCount 个警告"
                } else {
                    Write-Success "ESLint 通过 (0 错误, 0 警告)"
                }
                $results.eslint.success = $true
            } elseif ($eslintExit -ne 0) {
                Write-Fail "ESLint 失败: $errorCount 错误, $warningCount 警告"
                $overallSuccess = $false
            } elseif ($Strict -and $warningCount -gt 0) {
                Write-Fail "ESLint 失败（严格模式）: $warningCount 个警告"
                $overallSuccess = $false
            }
        } catch {
            Write-Warn "ESLint 检查异常: $_"
            $results.eslint.output = $_.Exception.Message
        }
    } else {
        Write-Warn "未配置 ESLint，跳过"
        $results.eslint.success = $true  # 跳过不算失败
    }
} else {
    Write-Warn "未找到 package.json，跳过 ESLint"
}
Write-Host ""

# 3. Build
Write-Step "Step 3: npm run build..."
if (Test-Path "package.json") {
    $hasBuild = (Get-Content "package.json" -Raw | ConvertFrom-Json).scripts.build

    if ($hasBuild) {
        try {
            $buildOutput = npm run build 2>&1
            $buildExit = $LASTEXITCODE
            $results.build.exitCode = $buildExit
            $results.build.output = $buildOutput

            if ($buildExit -eq 0) {
                Write-Success "npm run build 成功"
                $results.build.success = $true
            } else {
                Write-Fail "npm run build 失败 (exit code: $buildExit)"
                $overallSuccess = $false
            }
        } catch {
            Write-Fail "npm run build 异常: $_"
            $results.build.output = $_.Exception.Message
            $overallSuccess = $false
        }
    } else {
        Write-Warn "package.json 中未定义 build 脚本，跳过"
        $results.build.success = $true  # 跳过不算失败
    }
} else {
    Write-Warn "未找到 package.json，跳过 build"
}
Write-Host ""

# 恢复目录
Pop-Location

# 汇总
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  验证结果汇总" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

$summary = @(
    @{ step = "npm install"; pass = $results.npmInstall.success; detail = if ($results.npmInstall.exitCode -ge 0) { "exit=$($results.npmInstall.exitCode)" } else { "skipped" } }
    @{ step = "ESLint"; pass = $results.eslint.success; detail = "warnings=$($results.eslint.warnings)" }
    @{ step = "npm run build"; pass = $results.build.success; detail = if ($results.build.exitCode -ge 0) { "exit=$($results.build.exitCode)" } else { "skipped" } }
)

foreach ($item in $summary) {
    $status = if ($item.pass) { "✓" } else { "✗" }
    $color = if ($item.pass) { "Green" } else { "Red" }
    Write-Host "  [$status] $($item.step.padRight(15)) $($item.detail)" -ForegroundColor $color
}

Write-Host ""
if ($overallSuccess) {
    Write-Success "构建验证全部通过！"
} else {
    Write-Fail "构建验证存在失败项"
}

Write-Host ""

# 返回结果对象
return @{
    success = $overallSuccess
    results = $results
    verifiedAt = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    projectPath = $ProjectPath
    modulePath = $ModulePath
}
