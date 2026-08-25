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

# --- 模式标志 ---
# EXISTING=true 表示已有项目模式：仅建立/覆盖 .ai/ 与 AGENTS.md，
# 不创建 src/ tests/ docs/ scripts/ 等工程目录，避免污染已有项目布局。
EXISTING=false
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
    
    cat > AGENTS.md << 'AGENTS_EOF'
# AGENTS 核心准则

> **全局最高优先级规则**：本文件为项目 AI 协作唯一强制契约，所有编码、重构、迭代、文档行为必须严格遵守。

> **心智文档优先级规则**：源码为唯一真实标准，**文档滞后则同步修正.ai中文档，禁止脑补旧文档约束**。

## 1. 核心思维与行为红线
- **第一性原理与深度思考**: 面对复杂需求或 Bug，禁止生搬硬套过往经验。必须剥离表象，回归基础事实进行逻辑推导，**放慢分析步伐，禁止跳跃式决策**。
- **无痕执行与安全红线**:
  - 生成的内容与 Artifacts 必须使用**中文**。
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

当修改产生孤立代码时：
- 移除**因你的修改**而变得无用的导入、变量或函数。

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
3. [步骤] → 验证: [检查]
```

### 2.5 架构与工程规范
- **架构整洁**:
  - **职责单一**与**自解释**: 函数只做一件事，优先保证人类可读性，禁止取巧写法。
  - **最少依赖**与**显式错误**: 优先使用标准库，必须显式捕获并处理异常。
- **审查与追溯**: 代码审查严禁仅看局部。必须完整追溯调用链及多方调用上下文后再下结论。
- **迭代策略**: 选用能够完整满足当前需求的最简实现。避免前瞻性抽象、冗余配置与间接调用。分层迭代构建系统。先实现可端到端正常运行的最小可用版本，再在已稳定可用的成品之上新增功能。绝不以可用产品换取尚未完工的复杂方案。
- **模块化**: 组件保持模块化，职责边界清晰隔离。若成熟、维护活跃的库可以降低整体复杂度或提升可靠性，则优先选用。若无明确理由，请勿重复实现通用功能。
- **依赖管理**: 在自研实现或新增依赖包前，优先复用项目已引入的依赖。未经查阅文档与类型定义，不得默认某个库不具备所需能力。
- **长期视角**: 架构决策需具备长期视角。不接受仅临时可用、后续计划替换的临时兜底方案。
- **Commit 规范**：使用客观、精准、工程化措辞，禁止主观夸张描述。
- **代码扫描 (Diff)**: 提炼变更特性时，**绝对禁止**仅看 `git log/status`。必须通过完整差异文件（如 `git diff -U0` 导出）深度审阅，挖掘底层重构，确保 100% 无死角不遗漏

## 3. AI 认知加载机制

无需次次全量加载，精准区分「轻量任务」和「重磅任务」
### 全量加载.ai 心智库场景
- 新会话、会话重置、上下文清空
- 新增需求、功能迭代、跨模块修改、架构重构
- 对项目约束、架构、逻辑存在模糊、不确定场景
- 出现设计分歧、与原有项目逻辑冲突场景

### 免加载轻量场景（复用上下文即可）
微小 Bug 修复、文本调整、局部参数修改、简单格式优化

## 4. AI心智文档联动规则

项目五大心智文档与开发行为**强绑定、强制更新**，杜绝文档与代码脱节。

|开发行为|对应心智文档|更新要求|
|---|---|---|
|项目目标/范围/需求变更|.ai/project_goal.md|更新项目定位、核心目标、业务范围、非功能约束|
|架构分层、模块职责、目录重构|.ai/architecture.md|更新架构图、数据流、模块边界、依赖关系|
|技术选型、方案取舍、踩坑修复、风险变更|.ai/constraints.md|记录决策理由、历史问题、风险模块、禁止规范|
|新增/修改 API、数据模型、字段结构|.ai/api-contract.md|同步更新接口契约、入参出参、数据表结构、模型定义|
|迭代推进、功能完成、任务阻塞|.ai/roadmap.md|更新里程碑状态、待办、进行中、阻塞项|

### 更新触发原则
- 仅当本次变更确实触及上表某行「开发行为」时，才更新对应文档；无实质变更禁止更新，禁止为了更新而更新。
- 轻量任务（微小 Bug 修复、文本调整、参数修改）不触发任何 .ai 写入。

AGENTS_EOF
    
    info "AGENTS.md 生成完成"
}

generate_ai_docs() {
    step "生成 .ai/ 心智知识库..."
    
    # project_goal.md
    cat > .ai/project_goal.md << 'EOF'
# 项目定位与技术基线

<!-- 本文件为初始化占位模板：结构可在后续与用户交流 / 开发中由 AI 自行扩充、增删小节，无需拘泥本骨架，禁止停留于空占位 -->

## 项目概述
<!-- 一句话描述项目核心价值 -->

## 核心目标
- 

## 技术选型

| 层级 | 技术 | 版本 | 选型理由 |
|------|------|------|---------|
|      |      |      |         |

## 业务假设
- 

## 迭代里程碑
- [ ] v0.1: 
EOF

    # architecture.md
    cat > .ai/architecture.md << 'EOF'
# 系统架构

<!-- 本文件为初始化占位模板：结构可在后续与用户交流 / 开发中由 AI 自行扩充、增删小节，无需拘泥本骨架，禁止停留于空占位 -->

## 整体架构图
<!-- ASCII / Mermaid 架构图 -->

## 目录模块职责

| 目录/模块 | 职责 | 对外暴露 | 禁止事项 |
|-----------|------|---------|---------|
| src/      |      |         |         |

## 核心数据流
<!-- 描述关键业务的数据流转路径 -->

## 模块依赖关系
<!-- 哪些模块可以互相调用，哪些严禁交叉 -->
EOF

    # constraints.md
    cat > .ai/constraints.md << 'EOF'
# 硬性约束与红线

<!-- 本文件为初始化占位模板：结构可在后续与用户交流 / 开发中由 AI 自行扩充、增删小节，无需拘泥本骨架，禁止停留于空占位 -->

## 风险模块（谨慎修改）

| 模块/文件 | 风险说明 | 修改前必须 |
|-----------|---------|-----------|
|           |         |           |

## 历史踩坑记录
<!-- 格式：[日期] 问题描述 → 根因 → 解决方案 -->

## 设计取舍记录
<!-- 格式：[决策] 选择了A而非B，因为... -->
EOF

    # api-contract.md
    cat > .ai/api-contract.md << 'EOF'
# 接口契约与数据模型

<!-- 本文件为初始化占位模板：结构可在后续与用户交流 / 开发中由 AI 自行扩充、增删小节，无需拘泥本骨架，禁止停留于空占位 -->

## 对外 API
<!-- RESTful / RPC 接口定义 -->

## 内部核心接口
<!-- 模块间调用的关键函数/方法签名 -->

## 基础数据模型
<!-- 核心 Entity / DTO / Schema 定义 -->

## 入参出参规则
- 
EOF

    # roadmap.md
    cat > .ai/roadmap.md << 'EOF'
# 开发路线图

<!-- 本文件为初始化占位模板：结构可在后续与用户交流 / 开发中由 AI 自行扩充、增删小节，无需拘泥本骨架，禁止停留于空占位 -->

## 进行中
- [ ] 

## 待办
- [ ] 

## 方案取舍备忘
<!-- 后续需固化到 .ai/constraints.md -->
- 

## 阻塞项
- 
EOF

    info ".ai/ 文档生成完成"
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
    echo "  📄 .ai/roadmap.md         — 当前迭代路线"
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