#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# AI 工程化项目初始化脚本
# 一键生成标准目录骨架 + .ai/ 心智知识库 + AGENTS.md
# ============================================================

# --- 颜色定义 ---
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly RED='\033[0;31m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

# AGENTS.md 模板正本，与 .ps1 共用；缺失时下面显式报错，避免生成空文件。
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENTS_TEMPLATE="${SCRIPT_DIR}/../references/templates/AGENTS.md"


# --- 模式标志 ---
# EXISTING=true 表示已有项目模式：仅建立/覆盖 .ai/ 与 AGENTS.md，
# 不创建 src/ tests/ docs/ scripts/ 等工程目录，避免污染已有项目布局。
EXISTING=false
# OVERWRITE=true 表示用户确认覆盖已有 .ai/ 与 AGENTS.md；
# 仅在 check_overwrite 得到确认后置真，避免静默覆盖用户已有内容。
OVERWRITE=false
for arg in "$@"; do
    case "$arg" in
        --existing) EXISTING=true ;;
        *) ;;
    esac
done
# --- 日志函数 ---
info()  { echo -e "${GREEN}[✓]${NC} $*"; }
warn()  { echo -e "${YELLOW}[!]${NC} $*" >&2; }
error() { echo -e "${RED}[✗]${NC} $*" >&2; }
step()  { echo -e "${BLUE}[→]${NC} $*"; }

# --- 工具函数 ---
confirm() {
    local prompt="${1:-是否继续？}"
    local default="${2:-N}"
    local answer
    
    read -rp "$(echo -e "${YELLOW}[?]${NC} ${prompt} (y/N): ")" answer
    case "${answer:-$default}" in
        [Yy]* ) return 0 ;;
        * ) return 1 ;;
    esac
}

check_overwrite() {
    local has_existing=false
    
    [ -f "AGENTS.md" ] && has_existing=true
    [ -d ".ai" ] && has_existing=true
    
    if [ "$has_existing" = true ]; then
        warn "检测到当前目录已存在 AGENTS.md 或 .ai/ 目录"
        if ! confirm "是否覆盖继续？"; then
            echo "已取消。"
            exit 0
        fi
        # 备份现有文件
        local backup_dir=".ai_backup_$(date +%Y%m%d_%H%M%S)"
        step "创建备份到 ${backup_dir}/"
        OVERWRITE=true
        mkdir -p "$backup_dir"
        [ -f "AGENTS.md" ] && cp "AGENTS.md" "${backup_dir}/"
        [ -d ".ai" ] && cp -r ".ai" "${backup_dir}/"
        info "备份完成"
    fi
}

create_directory_structure() {
    if [ "$EXISTING" = true ]; then
        # 已有项目模式：仅确保 .ai/ 存在，不碰 src/tests/docs/scripts
        if [ ! -d ".ai" ]; then
            mkdir -p ".ai"
            info "创建 .ai/ 目录（已有项目模式，跳过工程目录）"
        else
            info ".ai/ 目录已存在"
        fi
        return 0
    fi

    local dirs=("src" "tests" "docs" "scripts" ".ai")
    local created=false
    
    for dir in "${dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            mkdir -p "$dir"
            created=true
        fi
    done
    
    [ "$created" = true ] && info "创建目录骨架完成" || info "目录骨架已存在"
}

generate_file() {
    local file_path="$1"
    local content="$2"
    local overwrite="${3:-false}"
    
    if [ -f "$file_path" ] && [ "$overwrite" != "force" ]; then
        warn "文件 ${file_path} 已存在，跳过"
        return 1
    fi
    
    # 确保目标目录存在
    mkdir -p "$(dirname "$file_path")"
    
    # 使用cat写入内容，保留here-doc格式
    cat > "$file_path" << 'EOF'
'"$content"'
EOF
    # 注意：由于here-doc的限制，这里需要特殊处理
    # 实际使用下面的函数替代
}

# 安全的文件生成函数（使用here-doc）
generate_file_from_heredoc() {
    local file_path="$1"
    local heredoc_marker="$2"
    local overwrite="${3:-false}"
    
    if [ -f "$file_path" ] && [ "$overwrite" != "force" ]; then
        warn "文件 ${file_path} 已存在，跳过"
        return 1
    fi
    
    mkdir -p "$(dirname "$file_path")"
    
    # 使用eval执行heredoc内容
    eval "cat > '$file_path' << '$heredoc_marker'
$(cat)
$heredoc_marker
"
}

generate_agents_md() {
    step "生成 AGENTS.md..."

    if [ ! -f "$AGENTS_TEMPLATE" ]; then
        error "缺少 AGENTS.md 模板：${AGENTS_TEMPLATE}"
        return 1
    fi

    (
        cat "$AGENTS_TEMPLATE"
    ) > AGENTS.md

    info "AGENTS.md 生成完成"
}

generate_ai_docs() {
    step "生成 .ai/ 心智知识库（六文档 + decisions/ 决策卡目录）..."

    # 模板正文与 front-matter 由 gen_ai_docs.py 统一产出：
    # 模板在 references/templates/ 下可独立修订，本脚本不再内嵌 here-doc 副本。
    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    local gen="${script_dir}/gen_ai_docs.py"

    if [ ! -f "$gen" ]; then
        error "缺少生成器：${gen}"
        return 1
    fi

    local py
    py="$(command -v python3 || command -v python || true)"
    if [ -z "$py" ]; then
        error "未找到 python，无法生成 .ai/（模板见 references/templates/）"
        return 1
    fi

    local args=( "$gen" --target "." )
    if [ "$EXISTING" = true ]; then
        args+=( --existing )
    fi
    if [ "$OVERWRITE" = true ]; then
        # 覆盖模式：由生成器自己再做一次细粒度备份，保证可回滚
        args+=( --force )
    fi

    "$py" "${args[@]}"
    info ".ai/ 文档生成完成（决策索引用 gen_ai_docs.py --index 重建）"
}

generate_gitignore() {
    if [ "$EXISTING" = true ]; then
        info "已有项目模式，跳过 .gitignore 生成"
        return 0
    fi

    if [ -f ".gitignore" ]; then
        info ".gitignore 已存在，跳过"
        return 0
    fi
    
    step "生成 .gitignore..."
    
    cat > .gitignore << 'GITIGNORE_EOF'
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
GITIGNORE_EOF
    
    info ".gitignore 生成完成"
}

print_summary() {
    echo ""
    echo -e "${GREEN}============================================${NC}"
    echo -e "${GREEN} ✅ AI 工程化项目初始化完成！${NC}"
    echo -e "${GREEN}============================================${NC}"
    echo ""
    echo "📂 已生成目录："
    echo "  📁 src/      — 源代码"
    echo "  📁 tests/    — 测试代码"
    echo "  📁 docs/     — 项目文档"
    echo "  📁 scripts/  — 工具脚本"
    echo "  📁 .ai/      — AI 心智知识库"
    echo ""
    echo "📄 已生成文件："
    echo "  📄 AGENTS.md              — AI 全局行为规则"
    echo "  📄 .ai/project_goal.md    — 项目定位与技术基线"
    echo "  📄 .ai/architecture.md    — 系统架构与模块职责"
    echo "  📄 .ai/constraints.md     — 硬性约束与踩坑记录"
    echo "  📄 .ai/api-contract.md    — 接口契约与数据模型"
    echo "  📄 .ai/README.md          — .ai/ 格式契约与 docs/ 分工"
    echo "  📄 .ai/roadmap.md         — 当前迭代路线（含决策索引）"
    echo "  📁 .ai/decisions/         — 决策卡 DEC-<项目>-<NNN>.md"
    [ -f ".gitignore" ] && echo "  📄 .gitignore             — Git 忽略规则"
    echo ""
}

# --- 主流程 ---
main() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}   AI 工程化项目初始化脚本 v2.0${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo ""
    
    # 检查当前目录是否为空项目
    if [ "$EXISTING" = true ]; then
        step "已有项目模式（--existing）：仅建立/覆盖 .ai/ 与 AGENTS.md"
    elif [ "$(ls -A 2>/dev/null | wc -l)" -gt 3 ]; then
        warn "当前目录不为空，建议在空项目目录中执行"
        if ! confirm "是否继续在当前目录执行？"; then
            echo "已取消。"
            exit 0
        fi
    fi
    
    check_overwrite
    create_directory_structure
    generate_agents_md
    generate_ai_docs
    generate_gitignore
    print_summary
}

# --- 执行入口 ---
main "$@"
