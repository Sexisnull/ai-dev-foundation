# project_init.ps1 —— AI 工程化项目初始化（PowerShell 版，等价于 project_init.sh）
# 生成目录骨架 + AGENTS.md，.ai/ 六文档与 decisions/ 委托给 gen_ai_docs.py。
#
# 用法：
#   powershell -File project_init.ps1                     # 空项目：建全套骨架
#   powershell -File project_init.ps1 -Existing           # 已有项目：只建 .ai/ 与 AGENTS.md
#   powershell -File project_init.ps1 -TargetDir <路径>   # 指定目标目录
#
# 说明：本文件必须保存为 UTF-8 with BOM，否则 Windows PowerShell 5.1 会按 ANSI
# 解析中文，导致语法错误。修改后请保持 BOM。

param(
    [string]$TargetDir = ".",
    [switch]$Existing
)

$ErrorActionPreference = "Stop"

# --- 日志 ---
function Write-Info  { param([string]$m) Write-Host "[OK] $m" -ForegroundColor Green }
function Write-Warn2 { param([string]$m) Write-Host "[!]  $m" -ForegroundColor Yellow }
function Write-Err   { param([string]$m) Write-Host "[x]  $m" -ForegroundColor Red }
function Write-Step  { param([string]$m) Write-Host "[->] $m" -ForegroundColor Cyan }

# --- 前置检查 ---
if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
    Write-Err "目标目录不存在: $TargetDir"
    exit 2
}
$root = (Resolve-Path -LiteralPath $TargetDir).ProviderPath
Set-Location -LiteralPath $root

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$agentsTemplate = Join-Path $scriptDir "..\references\templates\AGENTS.md"
if (-not (Test-Path -LiteralPath $agentsTemplate -PathType Leaf)) {
    Write-Err "缺少 AGENTS.md 模板: $agentsTemplate"
    exit 2
}
$generator = Join-Path $scriptDir "gen_ai_docs.py"
if (-not (Test-Path -LiteralPath $generator -PathType Leaf)) {
    Write-Err "缺少生成器: $generator"
    exit 2
}

$python = (Get-Command python -ErrorAction SilentlyContinue)
if (-not $python) { $python = (Get-Command python3 -ErrorAction SilentlyContinue) }
if (-not $python) {
    Write-Err "未找到 python，无法生成 .ai/（模板正本见 references/templates/）"
    exit 2
}

# --- 覆盖确认与备份 ---
$overwrite = $false
$hasAi = Test-Path -LiteralPath (Join-Path $root ".ai") -PathType Container
$hasAgents = Test-Path -LiteralPath (Join-Path $root "AGENTS.md") -PathType Leaf

if ($hasAi -or $hasAgents) {
    Write-Warn2 "检测到已存在的 AGENTS.md 或 .ai/ 目录"
    $answer = Read-Host "是否覆盖继续？(y/N)"
    if ($answer -notmatch '^[Yy]') {
        Write-Host "已取消。"
        exit 0
    }
    $overwrite = $true
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $backup = Join-Path $root ".ai_backup_$stamp"
    Write-Step "创建备份到 $([System.IO.Path]::GetFileName($backup))/"
    New-Item -ItemType Directory -Path $backup -Force | Out-Null
    if ($hasAgents) { Copy-Item -LiteralPath (Join-Path $root "AGENTS.md") -Destination $backup -Force }
    if ($hasAi) { Copy-Item -LiteralPath (Join-Path $root ".ai") -Destination $backup -Recurse -Force }
    Write-Info "备份完成"
} elseif (-not $Existing) {
    # 空目录判定：忽略 .git / .ai 等元目录后仍有内容则提示
    $entries = @(Get-ChildItem -LiteralPath $root -Force |
        Where-Object { $_.Name -notin @('.git', '.ai', '.codebuddy', '.claude') })
    if ($entries.Count -gt 3) {
        Write-Warn2 "当前目录不为空，建议在空项目目录中执行"
        $answer = Read-Host "是否继续在当前目录执行？(y/N)"
        if ($answer -notmatch '^[Yy]') { Write-Host "已取消。"; exit 0 }
    }
}

# --- 目录骨架 ---
if ($Existing) {
    if (-not (Test-Path -LiteralPath (Join-Path $root ".ai"))) {
        New-Item -ItemType Directory -Path (Join-Path $root ".ai") -Force | Out-Null
        Write-Info "创建 .ai/ 目录（已有项目模式，跳过工程目录）"
    } else {
        Write-Info ".ai/ 目录已存在"
    }
} else {
    foreach ($d in @("src", "tests", "docs", "scripts", ".ai")) {
        $p = Join-Path $root $d
        if (-not (Test-Path -LiteralPath $p -PathType Container)) {
            New-Item -ItemType Directory -Path $p -Force | Out-Null
        }
    }
    Write-Info "目录骨架就绪"
}

# --- AGENTS.md ---
function New-AgentsMd {
    $agentsPath = Join-Path $root "AGENTS.md"
    if ((Test-Path -LiteralPath $agentsPath) -and -not $overwrite) {
        Write-Warn2 "AGENTS.md 已存在，跳过（确认覆盖时会先备份）"
        return
    }
    Write-Step "生成 AGENTS.md..."
    $content = [System.IO.File]::ReadAllText($agentsTemplate, [System.Text.Encoding]::UTF8)
    [System.IO.File]::WriteAllText($agentsPath, $content.Replace("`r`n", "`n"))
    Write-Info "AGENTS.md 生成完成"
}

New-AgentsMd

# --- .ai/ 六文档 + decisions/：委托生成器 ---
Write-Step "生成 .ai/ 心智知识库（六文档 + decisions/）..."
$genArgs = @("--target", $root)
# 已有项目模式必须透传，否则生成器会按空项目建 src/tests/docs/scripts，污染已有布局
if ($Existing) { $genArgs += "--existing" }
if ($overwrite) { $genArgs += "--force" }
& $python.Source $generator @genArgs
if ($LASTEXITCODE -ne 0) {
    Write-Err "生成器执行失败（exit $LASTEXITCODE）"
    exit $LASTEXITCODE
}

# --- .gitignore（仅空项目模式）---
function New-Gitignore {
    $gi = Join-Path $root ".gitignore"
    if ($Existing) { Write-Info "已有项目模式，跳过 .gitignore"; return }
    if (Test-Path -LiteralPath $gi) { Write-Info ".gitignore 已存在，跳过"; return }
    Write-Step "生成 .gitignore..."
    $content = (@'
# IDE
.idea/
.vscode/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Env
.env
.env.*
!.env.example

# Build
dist/
build/
node_modules/
__pycache__/
*.pyc
target/
vendor/

# Temp
*.tmp
*.bak
*.log

# AI
.ai_backup_*/

'@).Replace("`r`n", "`n")
    [System.IO.File]::WriteAllText($gi, $content)
    Write-Info ".gitignore 生成完成"
}

New-Gitignore

# --- 小结 ---
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host " AI 工程化项目初始化完成" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "目录：src/ tests/ docs/ scripts/ .ai/"
Write-Host "文件：AGENTS.md"
Write-Host "     .ai/README.md          — .ai/ 格式契约与 docs/ 分工"
Write-Host "     .ai/project_goal.md    — 定位、目标、非目标、技术选型"
Write-Host "     .ai/roadmap.md         — 阶段与决策索引"
Write-Host "     .ai/constraints.md     — 红线与编码规范"
Write-Host "     .ai/architecture.md    — 模块划分与依赖方向"
Write-Host "     .ai/api-contract.md    — 跨边界接口契约"
Write-Host "     .ai/decisions/         — 决策卡 DEC-<项目>-<NNN>.md"
Write-Host ""
Write-Host "提示：决策卡增改后用 python scripts/gen_ai_docs.py --index 重建索引"
