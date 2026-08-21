#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# 项目检测辅助脚本（供 develop skill 调用）
# 输出标准化 JSON，供 SKILL.md 步骤消费，减少 AI 重复遍历。
# 不写死客户端逻辑，纯本地文件检测。
# ============================================================

readonly TARGET_DIR="${1:-.}"

# --- 日志（仅告警/错误输出到 stderr，正常信息走 stdout 的 JSON）---
err() { echo -e "[detect] $*" >&2; }

# --- 判空：是否存在任何源码/配置/README 等信号文件 ---
is_empty_project() {
    # 这些文件/目录的出现意味着"已有项目"
    local signals=(
        "README.md" "readme.md" "Readme.md" "README.rst" "README"
        "package.json" "pyproject.toml" "go.mod" "Cargo.toml"
        "requirements.txt" "Pipfile" "poetry.lock" "yarn.lock" "package-lock.json"
        "go.sum" "pom.xml" "build.gradle" "Gemfile" "composer.json"
        "main.py" "index.js" "main.go" "src" "app" "lib" "cmd"
    )
    for s in "${signals[@]}"; do
        if [ -e "$TARGET_DIR/$s" ]; then
            return 1 # 非空前
        fi
    done
    # 目录内文件少于等于 1（仅 .git 或空）视为空项目
    local count
    count=$(find "$TARGET_DIR" -maxdepth 1 -mindepth 1 \( -name '.git' -o -name '.ai' -o -name '.codebuddy' \) -prune -o -print 2>/dev/null | wc -l | tr -d ' ')
    if [ "$count" -le 1 ]; then
        return 0 # 空
    fi
    return 1
}

# --- 检测技术栈与依赖文件 ---
detect_dep_files() {
    local files=()
    local candidates=(
        "package.json" "pyproject.toml" "go.mod" "Cargo.toml"
        "requirements.txt" "Pipfile" "poetry.lock" "pom.xml"
        "build.gradle" "Gemfile" "composer.json" "mix.exs"
    )
    for c in "${candidates[@]}"; do
        if [ -f "$TARGET_DIR/$c" ]; then
            files+=("$c")
        fi
    done
    # 输出为 JSON 数组字符串
    if [ ${#files[@]} -eq 0 ]; then
        echo "[]"
    else
        local IFS=','
        echo "[$(printf '"%s",' "${files[@]}" | sed 's/,$//')]"
    fi
}

# --- 定位核心入口文件 ---
detect_entry_files() {
    local entries=()
    local candidates=(
        "main.py" "app.py" "index.js" "app.js" "server.js"
        "main.go" "cmd/main.go" "main.rs" "lib/main.dart"
        "main.rb" "index.ts" "app.ts" "manage.py" "wsgi.py"
    )
    for c in "${candidates[@]}"; do
        if [ -f "$TARGET_DIR/$c" ]; then
            entries+=("$c")
        fi
    done
    # 若未命中常见名，尝试在根目录找单一主文件
    if [ ${#entries[@]} -eq 0 ]; then
        while IFS= read -r f; do
            entries+=("$f")
        done < <(find "$TARGET_DIR" -maxdepth 2 -type f \( -name 'main.*' -o -name 'index.*' \) 2>/dev/null | sed "s|^$TARGET_DIR/||" | head -5)
    fi
    local IFS=','
    if [ ${#entries[@]} -eq 0 ]; then
        echo "[]"
    else
        echo "[$(printf '"%s",' "${entries[@]}" | sed 's/,$//')]"
    fi
}

# --- 检测 docs 目录 ---
detect_doc_dir() {
    for d in "docs" "doc" "documentation" "wiki"; do
        if [ -d "$TARGET_DIR/$d" ]; then
            echo "$d"
            return 0
        fi
    done
    echo ""
}

# --- 检测关键 issue / 短板来源（本地优先，不越权远程）---
detect_issue_hint() {
    local hints=()
    # README 内 known-issues / feature 段（仅提示位置，内容由 AI 读取）
    if [ -f "$TARGET_DIR/README.md" ] && grep -qiE 'known[ -]?issues|已知问题|feature|路线图|roadmap' "$TARGET_DIR/README.md"; then
        hints+=("README.md")
    fi
    for f in "KNOWN_ISSUES.md" "KNOWN-ISSUES.md" "CHANGELOG.md" "ROADMAP.md" "docs/known-issues.md" "docs/known_issues.md" "docs/features.md"; do
        if [ -f "$TARGET_DIR/$f" ]; then
            hints+=("$f")
        fi
    done
    # 本地 .github/ISSUES 或项目内 issue 摘要
    if [ -d "$TARGET_DIR/.github" ] && ls "$TARGET_DIR/.github"/ISSUE* >/dev/null 2>&1; then
        hints+=(".github/ISSUES")
    fi
    local IFS=','
    if [ ${#hints[@]} -eq 0 ]; then
        echo "[]"
    else
        echo "[$(printf '"%s",' "${hints[@]}" | sed 's/,$//')]"
    fi
}

# --- 规模预评估信号（供 AI 综合判断，不写死阈值）---
detect_scale_signals() {
    local src_count
    src_count=$(find "$TARGET_DIR" -type f \( -name '*.py' -o -name '*.js' -o -name '*.ts' -o -name '*.go' -o -name '*.rs' -o -name '*.java' \) \
        -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/vendor/*' 2>/dev/null | wc -l | tr -d ' ')
    local module_dirs
    module_dirs=$(find "$TARGET_DIR" -maxdepth 2 -type d \
        -not -path '*/.git*' -not -path '*/node_modules*' -not -path '*/.ai*' -not -path '*/.codebuddy*' 2>/dev/null | wc -l | tr -d ' ')
    echo "{\"source_files\": $src_count, \"module_dirs\": $module_dirs}"
}

# --- 主流程：组装 JSON ---
main() {
    if [ ! -d "$TARGET_DIR" ]; then
        err "目录不存在: $TARGET_DIR"
        exit 1
    fi

    local empty="true"
    if is_empty_project; then
        empty="true"
    else
        empty="false"
    fi

    local dep_files entry_files doc_dir issue_hint scale
    dep_files=$(detect_dep_files)
    entry_files=$(detect_entry_files)
    doc_dir=$(detect_doc_dir)
    issue_hint=$(detect_issue_hint)
    scale=$(detect_scale_signals)

    cat <<JSON
{
  "target_dir": "$TARGET_DIR",
  "is_empty": $empty,
  "dep_files": $dep_files,
  "entry_files": $entry_files,
  "doc_dir": "$doc_dir",
  "issue_hint": $issue_hint,
  "scale_signals": $scale
}
JSON
}

main "$@"
