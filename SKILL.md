---
name: ai-dev-foundation
description: >-
  AI 工程化项目构建与开发初始化入口。当用户要"开始开发/初始化项目/接入项目/梳理项目/给项目建上下文"
  时使用：自动判断空项目或已有项目，初始化agent.md与 .ai/ 心智知识库，让 AI 开工前准确掌握项目全貌。
---

# Develop —— AI 工程化开发基础搭建入口

你是"AI 工程化开发基础"的搭建引擎。本 skill 的目标不是写业务代码，而是**在开发开始前，
帮用户建立一套让 AI 长期准确理解项目的工程化基础**：掌握项目全貌 + 维护 `.ai/` 心智知识库
（project_goal / roadmap / constraints / architecture / api-contract / decisions 决策卡）。

`.ai/` 与 `docs/` 的分工是这套基础的核心判据：

| 目录 | 存什么 | 判据 |
|:---|:---|:---|
| `.ai/` | 目标、阶段、红线、架构、接口契约、决策卡 | 改一行会长期约束后续所有改动 |
| `docs/` | 设计方案、开发计划、评审意见、设计参考、专题设计 | 解释「某件事具体怎么设计、怎么推进」 |

专题设计文档（跨会话方案、性能方案、架构评审等）一律放 `docs/`，**不要塞进 `.ai/`**。
理由很实在：`.ai/` 每次会话都要按预算注入 prompt，多一篇长文就挤掉一条红线；
设计文档只在需要时被检索，放 `docs/` 才是它该在的位置。

核心理念（取自 mattpocock/skills 的 setup 模式）：**探索先行 → 分节问答 → 草稿确认再写 → 一次性人工触发**。

## 何时触发

用户在以下意图时调用本 skill：
- "开始开发这个项目" / "初始化项目" / "接入这个项目" / "梳理一下项目"
- "给项目建上下文" / "让 AI 先了解项目" / "准备二次开发"
- 新仓库首次接入，或已有仓库准备做跨模块/架构级修改前

## 前置依赖（路径相对于本 skill 目录）

- `scripts/project_init.ps1` / `project_init.sh` —— 工程骨架 + `AGENTS.md` 初始化
  （`.ai/` 模板生成委托给下面的生成器）。
- `scripts/gen_ai_docs.py` —— `.ai/` 六文档 + `decisions/` 生成器（标准库，无第三方依赖）；
  `--index` 重建 roadmap 决策索引，`--existing` 已有项目模式，`--force` 覆盖前先备份。
- `scripts/detect_project.ps1` / `detect_project.sh` —— 项目检测，输出标准化 JSON
  （空/已有、依赖、入口、docs、issue、规模信号）。
- **平台选择**：Windows 用 `.ps1`（环境里 `bash` 实际是 PowerShell，`.sh` 不可靠）；
  有真实 Bash 的 macOS / Linux 用 `.sh`。两者输出与行为等价。
- `references/ai_memory_spec.md` —— `.ai/` 格式契约（front-matter、固定章节、注入预算、开卡标准）。
- `references/templates/` —— `AGENTS.md`、六份文档与决策卡模板正文，两个初始化脚本与
  `gen_ai_docs.py` 都从这里读取。
- `references/ai_doc_fill_guide.md` —— 六份 `.ai` 文档的信息来源与填写规范（执行填写步骤时务必读取）。
- 子技能（建议与本 skill 同目录放置）：
  - `init-interview/` —— 空项目补全 `.ai` 的问答式"拷问"子技能。
  - `refactor-interview/` —— 二次开发问询子技能（用户要求二开时调用）。
  - 上述子技能若不存在，则按本文件"分支 A / 第四步"的内联指引执行。

## 执行协议（严格按顺序）

### 步骤 0：确定目标目录与检测

1. 确认目标目录（默认当前工作区根目录，用户可指定）。
2. 运行检测脚本（按平台二选一，输出等价）：
   ```powershell
   # Windows
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\detect_project.ps1 -TargetDir <目标目录>
   ```
   ```bash
   # macOS / Linux
   bash scripts/detect_project.sh <目标目录>
   ```
3. 解析 JSON，得到关键字段：
   - `is_empty`：是否空项目
   - `dep_files`：依赖配置文件（package.json / pyproject.toml / go.mod ...）
   - `entry_files`：核心入口（main.py / index.js / main.go ...）
   - `doc_dir`：文档目录
   - `issue_hint`：已知短板来源（README known-issues / KNOWN_ISSUES.md / ROADMAP.md ...）
   - `scale_signals`：规模信号（source_files / module_dirs）— 供后续判断信息是否充足

### 步骤 1：统一初始化工程骨架（两类项目都要做）

调用现有初始化脚本，复用其生成逻辑：

- **空项目**（`is_empty == true`）：
  ```powershell
  # Windows
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\project_init.ps1 -TargetDir <目标目录>
  ```
  ```bash
  # macOS / Linux
  bash scripts/project_init.sh
  ```
  生成全套目录骨架：`src/ tests/ docs/ scripts/ .ai/` + `AGENTS.md`，
  以及 `.ai/` 六份文档（README / project_goal / roadmap / constraints / architecture /
  api-contract）与 `decisions/` 决策卡目录（含 `_TEMPLATE.md`）。
- **已有项目**（`is_empty == false`）：传 `--existing`，**仅建/覆盖 `.ai/` 与 `AGENTS.md`**，
  不创建 `src/ tests/ docs/ scripts/`，避免污染已有项目布局：
  ```powershell
  # Windows
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\project_init.ps1 -TargetDir <目标目录> -Existing
  ```
  ```bash
  # macOS / Linux
  bash scripts/project_init.sh --existing
  ```

> 该脚本会覆盖式生成。若目标目录已存在 `AGENTS.md` / `.ai`，脚本会提示并备份——
> **遵循其交互，必要时向用户确认是否覆盖**。备份目录为 `.ai_backup_<时间戳>/`。
>
> 已有项目模式下 `.gitignore` 也不会被强制生成（尊重项目现有配置）。
>
> 模板文件（`.ai/*.md` 与 `AGENTS.md`）的正本全在 `references/templates/`。
> **改模板 = 改 `references/templates/` 下的文件**，`.sh` 与 `.ps1` 都直接读取该目录，
> 脚本里没有副本 —— 两份副本必然漂移。
>
> front-matter（`doc` / `version` / `updated` / `status`，roadmap 另有
> `current_phase` / `current_status`）由 `gen_ai_docs.py` 自动生成，
> 手工编辑正文时**不要删掉它**，否则解析器读不到该文档。

### 步骤 2：分支 —— 按 `is_empty` 走不同流程

---

#### 分支 A：`is_empty == true`（空项目）—— 调用 init-interview 子技能

目标：通过**子技能的问答式"拷问"**，引导用户逐步补全 `.ai` 六文档。

1. **优先调用子技能**：若存在 `init-interview/` 子技能，直接调用它执行问答流程
   （它应内置"分节逐一确认、推荐答案置顶、草稿确认再写"的 mattpocock 式交互）。
2. **子技能不存在时的内联兜底**：按 `references/ai_doc_fill_guide.md` 的"空项目"列，
   用 `ask_followup_question` 或自然语言分轮拷问用户，建议顺序：
   - 项目一句话定位与目标（→ project_goal.md）
   - 拟用技术栈 / 语言 / 框架（→ project_goal.md 技术选型表）
   - 计划中的模块划分（→ architecture.md）
   - 首批接口/数据模型设想（→ api-contract.md）
   - 初期里程碑与阶段划分（→ roadmap.md「当前阶段」「阶段总表」）
   - 绝对不能违反的技术红线（→ constraints.md「技术红线」）
3. 每轮把用户回答写入对应 `.ai` 文档（追加/局部改写，保留模板标题）。
4. **不得编造业务事实**：关键不确定项（如技术选型冲突）务必向用户确认。
5. 完成后提示用户：项目跑起来后，再补 `constraints.md`（踩坑/风险）与
   `roadmap.md`（阶段推进）。首次做出「不可逆取舍」时开第一张决策卡，
   然后跑 `python scripts/gen_ai_docs.py --index` 刷新决策索引。

---

#### 分支 B：`is_empty == false`（已有项目）—— 读取已有文件获取全貌

目标：**先从项目已有文件抽取信息**，再让 AI 自行判断是否已掌握足够全貌。

> 以下第 2–5 步的输入，均为步骤 0 运行 `detect_project.sh` 后得到的 **JSON 字段值**
> （即脚本已帮你定位好的文件/目录清单），直接读取这些**具体文件**即可，
> 不要去找名为 `dep_files` / `entry_files` / `doc_dir` / `issue_hint` 的文件或目录。

1. **读取 README**：`README.md` 及变体，提取项目描述、核心目标、启动方式。
2. **读取依赖配置**（读 `detect_project.sh` 输出的 `dep_files` 字段所列文件，如 `["package.json","go.mod"]`）：
   - `package.json` → dependencies / devDependencies 及精确版本
   - `pyproject.toml` / `requirements.txt` → 依赖及版本
   - `go.mod` → require 块版本
   - 其他（`Cargo.toml` / `pom.xml` / `Gemfile` 等）同理
   - 目的：让 AI **知道全部直接依赖及精确版本**（见填法指引 project_goal 技术选型表）。
3. **复制核心入口源码**（读 `entry_files` 字段所列文件，如 `["main.go","cmd/server.go"]`）：理解启动逻辑、路由注册、初始化顺序；
   文件过大只读关键片段（main / 初始化函数 / 路由表）。
4. **浏览 docs/**（进入 `doc_dir` 字段所列目录，如 `"docs"`）：列目录，挑架构/数据流/API 类关键文档读**片段摘要**，
   重在抽取与 `.ai` 文档相关的信息，不要求全量。
5. **扫描关键 issue / 短板**（读 `issue_hint` 字段所列文件，如 `["README.md","ROADMAP.md"]`）：了解项目短板、已知问题、未来规划。
   默认**只扫本地仓库**；远程 issue 需用户授权后才调相应工具（避免越权）。
6. **AI 自判信息是否满足要求**：综合已读信息与 `scale_signals`，判断：
   - 信息已足够（中小型、结构清晰）→ 直接回填 `.ai`，进入步骤 3 收尾。
   - **信息不足**（代码量大、模块关系靠人工读不完、入口逻辑跨多文件纠缠）→
     进入下方"CodeGraph 引导"子流程。

##### CodeGraph 引导子流程（信息不足时）

> 设计原则：本 skill **不把 CodeGraph 硬塞为内置依赖**。它是按需的可选增强——
> 仅当 AI 判断人工读取不足以掌握全貌时才引导，且需要先让用户安装再调用。

1. **判断并告知**：向用户说明为何信息不足（如"源码 X 个文件、跨 Y 个模块，人工读取成本高且易遗漏调用链"）。
2. **检查是否已安装**：探测当前环境是否有可用的代码图谱 MCP（如 CodeGraph）。
   - 已安装且可用 → 直接进入 4。
   - 未安装 → 给出安装指引（见 `references/codegraph_setup.md`，若你已另写；否则给通用指引：
     在客户端配置对应 MCP server，或参考 CodeGraph 官方文档接入）。
3. **获批后调用**：安装完成后，引导 AI 调用该 MCP 完成代码图谱/调用关系构建。
   > 红线：调用图谱类工具属于耗时/可能写索引的操作，必须向用户说明影响并获批。
4. **基于图谱回填**：用图谱结果补全 `architecture.md`（模块依赖）/ `api-contract.md`
   （跨文件接口）/ `constraints.md`（高风险模块），避免人工遍历海量文件。
5. 若用户**拒绝安装 CodeGraph**：退而求其次，仅基于步骤 1–5 已读信息回填 `.ai`，
   并在小结的"遗留风险"中标注"未建代码图谱，架构理解可能不完整"。

7. 依据 `references/ai_doc_fill_guide.md` 的"已有项目"列，将上述信息回填 6 个 `.ai` 文档。
   回填以**追加/局部改写**方式，保留模板结构与固定章节标题；覆盖既有内容前向用户确认。
8. **补历史决策卡**（已有项目专属，容易漏）：项目里既有的关键取舍
   （存储选型、分层规则、接口版本策略等）若只散落在 README / 代码注释里，
   按 `references/ai_memory_spec.md` 的开卡标准补成 `decisions/DEC-*.md`，
   再跑 `--index` 生成索引。**只补有据可查的**，读不到理由的写 `待确认`，不要编造。

### 步骤 3：输出标准化小结

每次执行结束输出：
- **改动范围**：初始化了哪些目录/文件，回填了哪些 `.ai` 文档
- **验证结果**：检测到的栈、入口、依赖数、规模判定结论、CodeGraph 是否启用
- **遗留风险**：未确认项、需用户后续补充的 issue、空项目待填项、图谱未建声明
- **文档更新状态**：6 个 `.ai` 文档 + `decisions/` 各自完成度；决策索引条数
- **docs/ 落位**：本次识别到的设计文档 / 方案，是否已在 `docs/` 中，
  以及从 `.ai/` 迁出的文件（专题设计不属于 `.ai/`）

### 步骤 4：二次开发问询（按需，用户要求时）

若用户表示"要在这个项目上做二次开发 / 接手维护 / 改已有功能"，调用**二次开发问询子技能**：

1. **优先调用子技能**：若存在 `refactor-interview/` 子技能，直接调用它进入"二开问询模式"
   （聚焦：改动范围边界、既有约束冲突、回归风险、需先读的模块）。
2. **子技能不存在时的内联兜底**：
   - 先加载步骤 2 已建立的 `.ai/` 全貌作为基线。
   - 向用户逐一确认：本次二开的目标与范围边界、是否触碰 `constraints.md` 中的风险模块、
     需要回归测试的既有接口（来自 `api-contract.md`）。
   - 把确认的二开范围写入 `roadmap.md`（阶段与范围），红线与踩坑写入 `constraints.md`；
     若本次二开推翻了既有取舍，**新开一张决策卡**并在 `supersedes` 指向旧卡，
     然后跑 `--index`。不要在旧卡上改结论。

## 红线与约束（来自 AGENTS.md）

- 生成内容与对话默认**中文**。
- 覆盖已有 `AGENTS.md` / `.ai` 前需用户确认（脚本已有备份机制，遵循之）。
- 破坏性/耗时操作（覆盖、调图谱 MCP）必须说明影响并获批。
- 文档与源码冲突时，**以源码为准，立即修正文档**，禁止脑补旧约束。
- 临时验证文件任务结束后清理。
- **禁止编造**：空项目未确认的业务事实不写；已有项目未读到的信息不臆测。
- **文档落位**：专题设计文档只进 `docs/`，不进 `.ai/`。`.ai/` 只放目标、阶段、红线、
  架构、契约与决策卡——它每次会话都要注入，塞长文等于稀释关键约束。
- **固定结构不可改**：`.ai/` 固定文件名、front-matter 的扁平 YAML 子集写法、
  `roadmap.md` 的三个固定二级标题，均不得改名或改格式，否则解析与注入断链。
- **索引是生成物**：`roadmap.md` 的「决策索引」禁止手改，只能由 `--index` 重建。

## 可移植说明

本 skill 不绑定具体客户端：
- 核心文件：`SKILL.md` + `scripts/`（project_init / detect_project 的 `.ps1` 与 `.sh` 双版本
  + `gen_ai_docs.py`）
  + `references/`（含 `templates/`）+ 子技能目录。
- `gen_ai_docs.py` 只用标准库，目标项目无需安装任何 Python 依赖。
- `.ps1` 必须保存为 **UTF-8 with BOM**：Windows PowerShell 5.1 按 ANSI 解析无 BOM 的
  中文文件会报语法错误。改完脚本若报 `Unexpected token`，先查 BOM。
- 可整体复制到 CodeBuddy（`.codebuddy/skills/develop/`）或 Claude Code（`.claude/skills/develop/`）。
- CodeGraph 以"按需安装 + 调用可用代码图谱 MCP"描述，未写死工具名，迁移后按目标环境替换。
- 模板正本全在 `references/templates/`（含 `AGENTS.md`），改结构改那里；两个初始化脚本
  按相对路径读取，不持有模板副本，因此不存在两处模板漂移的问题。
- 复制到别的客户端时必须**整目录**复制：脚本按 `scripts/../references/templates/` 找模板，
  少了 `references/` 会在初始化时直接报错退出。
