#Requires -Version 5.1
<#
.SYNOPSIS
  并行启动多个 Claude Code 子代理
.DESCRIPTION
  根据任务列表并行启动多个 Claude Code 子代理
  子代理完成后通过 && openclaw system event 通知主代理
  用于 parallel-openspec-dev 技能的第 4 阶段
.PARAMETER ProjectPath
  项目根目录路径
.PARAMETER TasksJson
  任务列表 JSON（格式：@("id":"module-A","prompt":"...","workdir":"...")）
.PARAMETER MaxParallel
  最大并行数（默认 4）
.EXAMPLE
  $tasks = @(
      @{ id="auth"; prompt="实现用户认证"; workdir="module-A" },
      @{ id="order"; prompt="实现订单管理"; workdir="module-B" }
  )
  .\spawn-subagents.ps1 -ProjectPath "C:\proj" -TasksJson ($tasks | ConvertTo-Json)
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectPath,

    [Parameter(Mandatory=$true)]
    [string]$TasksJson,

    [Parameter(Mandatory=$false)]
    [int]$MaxParallel = 4
)

$ErrorActionPreference = "Stop"

# 颜色输出
function Write-Step { param([string]$msg) Write-Host "[SPAWN] $msg" -ForegroundColor Cyan }
function Write-Success { param([string]$msg) Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Fail { param([string]$msg) Write-Host "[FAIL] $msg" -ForegroundColor Red }
function Write-Info { param([string]$msg) Write-Host "[INFO] $msg" -ForegroundColor Gray }

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  并行启动 Claude Code 子代理" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta
Write-Host ""

# 解析任务列表
$tasks = $TasksJson | ConvertFrom-Json
$taskCount = @($tasks).Count

Write-Info "项目路径: $ProjectPath"
Write-Info "任务数量: $taskCount"
Write-Info "最大并行数: $MaxParallel"
Write-Host ""

# 限制并行度
if ($taskCount -gt $MaxParallel) {
    Write-Warn "任务数量($taskCount) > 最大并行度($MaxParallel)，将分批执行"
}

$parallelCount = [Math]::Min($taskCount, $MaxParallel)
Write-Info "本次启动 $parallelCount 个子代理"
Write-Host ""

# 构建带通知的 Claude Code 命令
function Build-SubAgentCommand {
    param(
        [string]$Prompt,
        [string]$ModuleName
    )

    # 构建通知命令
    $doneNotify = "openclaw system event --text `"Done: $ModuleName`" --mode now"
    $failNotify = "openclaw system event --text `"Failed: $ModuleName`" --mode now"

    # Claude Code 命令 + 通知（&& 成功发 Done，|| 失败发 Failed）
    $fullPrompt = $Prompt -replace '"', '\"'
    $cmd = "claude --permission-mode bypassPermissions --print `"$fullPrompt`" && $doneNotify || $failNotify"

    return $cmd
}

# 启动单个子代理
function Start-SubAgent {
    param(
        [string]$TaskId,
        [string]$Prompt,
        [string]$WorkDir,
        [string]$ProjectPath,
        [int]$Index
    )

    $fullWorkDir = Join-Path $ProjectPath $WorkDir
    $sessionLabel = "$TaskId-$(Get-Date -Format 'HHmmss')"

    Write-Step "启动子代理 #$Index`: $TaskId (session: $sessionLabel)"

    # 构建带通知的命令
    $cmd = Build-SubAgentCommand -Prompt $Prompt -ModuleName $TaskId

    # 创建启动信息对象
    $agentInfo = @{
        TaskId = $TaskId
        SessionLabel = $sessionLabel
        WorkDir = $WorkDir
        Status = "running"
        StartedAt = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    }

    return @{
        AgentInfo = $agentInfo
        Command = $cmd
        WorkDir = $fullWorkDir
    }
}

# 分批执行
$runningAgents = @()
$batches = @()
$batch = @()

foreach ($task in $tasks) {
    $batch += $task
    if ($batch.Count -eq $MaxParallel) {
        $batches += ,($batch.Clone())
        $batch = @()
    }
}
if ($batch.Count -gt 0) {
    $batches += ,($batch.Clone())
}

$totalBatches = $batches.Count
$batchNum = 0

foreach ($batch in $batches) {
    $batchNum++
    Write-Info "执行批次 $batchNum / $totalBatches..."
    Write-Host ""

    # 启动本批次所有任务
    $jobNum = 0
    foreach ($task in $batch) {
        $jobNum++
        $agentData = Start-SubAgent `
            -TaskId $task.id `
            -Prompt $task.prompt `
            -WorkDir $task.workdir `
            -ProjectPath $ProjectPath `
            -Index $jobNum

        # 实际启动进程（后台运行）
        # 注意：由于使用了 && || 语法，需要通过 bash -c 执行
        $proc = Start-Process -FilePath "bash" -ArgumentList "-c", $agentData.Command `
            -WorkingDirectory $agentData.WorkDir `
            -PassThru `
            -WindowStyle Hidden

        $agentData.AgentInfo.ProcessId = $proc.Id
        $runningAgents += $agentData.AgentInfo

        Write-Success "  → 已启动: $($agentData.AgentInfo.TaskId) (PID: $($proc.Id))"
        Write-Info "     命令: $($agentData.Command.Substring(0, [Math]::Min(80, $agentData.Command.Length)))..."
    }

    # 如果不是最后一批，等待本批次完成
    if ($batchNum -lt $totalBatches) {
        Write-Info "等待本批次完成..."
        $allDone = $false
        while (!$allDone) {
            Start-Sleep -Seconds 5
            $allDone = $true
            foreach ($agent in $runningAgents) {
                if ($agent.Status -eq "running") {
                    $p = Get-Process -Id $agent.ProcessId -ErrorAction SilentlyContinue
                    if ($p -eq $null) {
                        $agent.Status = "done"
                        Write-Success "  ✓ $($agent.TaskId) 已完成"
                    }
                }
            }
        }
        Write-Host ""
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  已启动的子代理 ($($runningAgents.Count))" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

$runningAgents | ForEach-Object {
    Write-Host "  [$($_.TaskId)] session=$($_.SessionLabel) PID=$($_.ProcessId) status=$($_.Status)"
}

Write-Host ""
Write-Info "子代理完成后会通过 openclaw system event 通知主代理"
Write-Info "无需持续轮询，主代理收到通知后自动激活"
Write-Host ""

# 输出 session 映射供监控使用
$result = @{
    agents = $runningAgents
    projectPath = $ProjectPath
    startedAt = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    notification = @{
        success = "Done: <module-name>"
        failure = "Failed: <module-name>"
        mechanism = "openclaw system event --mode now"
    }
}

return $result
