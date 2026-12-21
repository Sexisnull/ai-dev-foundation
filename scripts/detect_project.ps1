# detect_project.ps1 —— 项目检测，输出标准化 JSON（PowerShell 版，等价于 detect_project.sh）
# 用 PowerShell 7.3+ 的 ConvertTo-Json（-Compress 由手工拼装取得）保证输出可直接被解析。
param(
    [string]$TargetDir = "."
)

$ErrorActionPreference = "Stop"

function Write-DetectError { param([string]$Message) [Console]::Error.WriteLine("[detect] $Message") }

if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
    Write-DetectError "目录不存在: $TargetDir"
    exit 1
}

$root = (Resolve-Path -LiteralPath $TargetDir).ProviderPath

# 判断是否空项目：出现任一信号文件/目录即视为已有项目
function Test-IsEmptyProject {
    $signals = @(
        "README.md", "readme.md", "Readme.md", "README.rst", "README",
        "package.json", "pyproject.toml", "go.mod", "Cargo.toml",
        "requirements.txt", "Pipfile", "poetry.lock", "yarn.lock", "package-lock.json",
        "go.sum", "pom.xml", "build.gradle", "Gemfile", "composer.json",
        "main.py", "index.js", "main.go", "src", "app", "lib", "cmd"
    )
    foreach ($s in $signals) {
        if (Test-Path -LiteralPath (Join-Path $root $s)) { return $false }
    }
    # 目录内条目 <= 1（仅 .git/.ai/.codebuddy 等忽略项）视为空
    $items = Get-ChildItem -LiteralPath $root -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin @('.git', '.ai', '.codebuddy', '.claude') }
    return ($items.Count -le 1)
}

function Get-ExistingFiles {
    param([string[]]$Candidates)
    return @($Candidates | Where-Object { Test-Path -LiteralPath (Join-Path $root $_) -PathType Leaf })
}

function Get-DepFiles {
    return Get-ExistingFiles @(
        "package.json", "pyproject.toml", "go.mod", "Cargo.toml",
        "requirements.txt", "Pipfile", "poetry.lock", "pom.xml",
        "build.gradle", "Gemfile", "composer.json", "mix.exs"
    )
}

function Get-EntryFiles {
    $entries = Get-ExistingFiles @(
        "main.py", "app.py", "index.js", "app.js", "server.js",
        "main.go", "cmd/main.go", "main.rs", "lib/main.dart",
        "main.rb", "index.ts", "app.ts", "manage.py", "wsgi.py"
    )
    if ($entries.Count -eq 0) {
        # 未命中常见名时，根目录下 2 层内找 main.* / index.*，取前 5 个
        $entries = @(
            Get-ChildItem -LiteralPath $root -Recurse -Depth 1 -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like 'main.*' -or $_.Name -like 'index.*' } |
                Select-Object -First 5 |
                ForEach-Object { $_.FullName.Substring($root.Length).TrimStart('\', '/') }
        )
    }
    return $entries
}

function Get-DocDir {
    foreach ($d in @("docs", "doc", "documentation", "wiki")) {
        if (Test-Path -LiteralPath (Join-Path $root $d) -PathType Container) { return $d }
    }
    return ""
}

function Get-IssueHint {
    $hints = @()
    $readme = Join-Path $root "README.md"
    if (Test-Path -LiteralPath $readme -PathType Leaf) {
        $hit = Select-String -LiteralPath $readme -Pattern 'known[ -]?issues|已知问题|feature|路线图|roadmap' `
            -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($hit) { $hints += "README.md" }
    }
    $hints += Get-ExistingFiles @(
        "KNOWN_ISSUES.md", "KNOWN-ISSUES.md", "CHANGELOG.md", "ROADMAP.md",
        "docs/known-issues.md", "docs/known_issues.md", "docs/features.md"
    )
    $ghIssue = Join-Path $root ".github"
    if (Test-Path -LiteralPath $ghIssue -PathType Container) {
        if (Get-ChildItem -LiteralPath $ghIssue -Filter 'ISSUE*' -ErrorAction SilentlyContinue) {
            $hints += ".github/ISSUES"
        }
    }
    return @($hints)
}

function Get-ScaleSignals {
    $codeExt = @('.py', '.js', '.ts', '.go', '.rs', '.java')
    $sourceFiles = @(
        Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $codeExt -contains $_.Extension } |
            Where-Object { $_.FullName -notmatch '\\(node_modules|\.git|vendor)\\' }
    ).Count
    # 与原 bash 版口径一致：含根目录本身及其下 2 层
    $moduleDirs = @(
        Get-ChildItem -LiteralPath $root -Recurse -Depth 1 -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '\\(\.git|node_modules|\.ai|\.codebuddy|\.claude)' }
    ).Count
    return [ordered]@{ source_files = $sourceFiles; module_dirs = $moduleDirs }
}

$isCustomObject = $null
$result = [ordered]@{
    target_dir    = $root
    is_empty      = (Test-IsEmptyProject)
    dep_files     = @(Get-DepFiles)
    entry_files   = @(Get-EntryFiles)
    doc_dir       = (Get-DocDir)
    issue_hint    = @(Get-IssueHint)
    scale_signals = (Get-ScaleSignals)
}

# 只输出 JSON 到 stdout；告警走 stderr，避免污染被解析的正文
$json = $result | ConvertTo-Json -Depth 5
[Console]::Out.WriteLine($json)
