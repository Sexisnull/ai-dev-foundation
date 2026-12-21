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
    $content = (@'
# AGENTS 核心准则

> **全局最高优先级规则**：本文件为项目 AI 协作唯一强制契约，所有编码、重构、迭代、文档行为必须严格遵守。

> **心智文档优先级规则**：源码为唯一真实标准，**文档滞后则同步修正 .ai 中文档，禁止脑补旧文档约束**。

## 1. 核心思维与行为红线

- **第一性原理与深度思考**：面对复杂需求或 Bug，禁止生搬硬套过往经验。必须剥离表象，回归基础事实进行逻辑推导，放慢分析步伐，禁止跳跃式决策。
- **无痕执行与安全红线**：
  - 生成的内容与产物必须使用**中文**。
  - 涉及销毁容器、清理网络、丢弃未追踪文件（如 `git reset --hard` / `git clean -fd`）等破坏性操作前，**必须向用户说明影响并获批**。

## 2. 编码与架构规范

### 2.1 思考后编码

- **明确表达你的假设**，如果不确定，**问，不要猜**。
- **如果用户输入存在多种解读**，不明确，需提出来，不要默默选择一种。
- **如果有更简单的方法**，请说明。必要时反驳用户。
- **如果有什么不清楚的地方**，说出困惑的地方，反问用户。

### 2.2 简洁优先

只需最小限度的代码来解决问题，不要有任何猜测性内容。

- 坚持"少即是多"，代码避免过度设计。
- 不要实现用户未要求的功能。
- 不要为只使用一次的代码引入抽象。
- 不对不可能发生的情况引入错误处理。
- 如果你写了 200 行代码，但实际上可以使用 50 行实现，那就重写。

### 2.3 精准修改

在编辑现有代码时：

- 不要"改进"相邻的代码、注释或格式。
- 不要重构没有问题的代码。
- 匹配现有风格，哪怕你个人偏好不同。
- 如果发现无关的废弃代码，**提及但不要删除**。

当修改产生孤立代码时：移除**因你的修改**而变得无用的导入、变量或函数。

### 2.4 目标驱动执行

将任务转化为可验证的目标：

| 用户说 | 转化为 |
|--------|--------|
| "添加验证" | "为无效输入编写测试，然后让测试通过" |
| "修复漏洞" | "编写一个能复现该漏洞的测试，然后让测试通过" |
| "重构 X" | "确保重构前后测试均能通过" |

对于多步骤任务，列出简要计划：

```
1. [步骤] → 验证: [检查]
2. [步骤] → 验证: [检查]
```

### 2.5 架构与工程规范

- **架构整洁**：
  - **职责单一**与**自解释**：函数只做一件事，优先保证人类可读性，禁止取巧写法。
  - **最少依赖**与**显式错误**：优先使用标准库，必须显式捕获并处理异常。
- **审查与追溯**：代码审查严禁仅看局部。必须完整追溯调用链及多方调用上下文后再下结论。
- **迭代策略**：选用能够完整满足当前需求的最简实现。避免前瞻性抽象、冗余配置与间接调用。分层迭代构建系统。
- **模块化**：组件保持模块化，职责边界清晰隔离。若成熟、维护活跃的库可以降低整体复杂度或提升可靠性，则优先选用。
- **依赖管理**：在自研实现或新增依赖包前，优先复用项目已引入的依赖。
- **长期视角**：架构决策需具备长期视角。不接受仅临时可用、后续计划替换的临时兜底方案。
- **Commit 规范**：使用客观、精准、工程化措辞，禁止主观夸张描述。
- **代码扫描 (Diff)**：提炼变更特性时，**绝对禁止**仅看 `git log/status`。必须通过完整差异文件（如 `git diff -U0` 导出）深度审阅。

## 3. AI 认知加载机制

无需次次全量加载，精准区分「轻量任务」和「重磅任务」。

### 全量加载 .ai 心智库场景

- 新会话、会话重置、上下文清空
- 新增需求、功能迭代、跨模块修改、架构重构
- 对项目约束、架构、逻辑存在模糊、不确定场景
- 出现设计分歧、与原有项目逻辑冲突场景

### 免加载轻量场景（复用上下文即可）

微小 Bug 修复、文本调整、局部参数修改、简单格式优化。

## 4. AI 心智文档联动规则

`.ai/` 六份文档与 `decisions/` 决策卡与开发行为**强绑定、强制更新**，杜绝文档与代码脱节。

| 开发行为 | 对应心智文档 | 更新要求 |
|---|---|---|
| 项目目标/范围变更 | `.ai/project_goal.md` | 更新定位、核心目标、非目标、技术选型 |
| 架构分层、模块职责、依赖方向变化 | `.ai/architecture.md` | 更新模块划分、依赖方向、数据流、扩展点 |
| 技术选型、方案取舍、踩坑修复 | `.ai/constraints.md` | 更新红线、架构约束、编码规范 |
| 新增/修改接口、数据结构 | `.ai/api-contract.md` | 同步端点、字段、错误码、兼容性 |
| 阶段推进、里程碑完成 | `.ai/roadmap.md` | 更新当前阶段、阶段总表 |
| 做出不可逆取舍 | `.ai/decisions/DEC-*.md` | 新开决策卡，跑 `gen_ai_docs.py --index` |

### 更新触发原则

- 仅当本次变更确实触及上表某行时才更新对应文档；无实质变更禁止更新。
- 轻量任务（微小 Bug 修复、文本调整、参数修改）不触发任何 `.ai` 写入。
- **`.ai/` 只放长期约束**；设计方案、评审意见、专题设计一律放 `docs/`。
- `roadmap.md` 的「决策索引」是生成物，**禁止手改**。

'@).Replace("`r`n", "`n")
    [System.IO.File]::WriteAllText($agentsPath, $content)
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
