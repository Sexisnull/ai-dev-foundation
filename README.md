# ai-dev-foundation

> AI 工程化项目构建与开发初始化技能。
> 在任何项目上开始开发前，先让 AI 准确掌握项目全貌（依赖版本、入口逻辑、文档、短板），
> 并建立一套可长期保持与源码一致的 `.ai/` 心智知识库 + `AGENTS.md` 契约。
>
> `.ai/` 只放**长期约束**（目标 / 阶段 / 红线 / 架构 / 契约 / 决策卡）；
> 设计方案与专题设计放 `docs/`。这条分工是本技能的核心，详见 `references/ai_memory_spec.md`。

## 这个技能做什么

初始化构建阶段（一次性），不介入后续日常开发——后续由生成的 `AGENTS.md` 主导 AI 工作：

1. **判空**：检测目标目录是空项目还是已有项目（输出标准化 JSON）。
2. **初始化**：调用 `project_init.sh` 生成目录骨架（`src/ tests/ docs/ scripts/ .ai/`）、
   `AGENTS.md`，再由 `gen_ai_docs.py` 生成 `.ai/` 六份文档与 `decisions/` 决策卡目录。
3. **分支补全**：
   - 空项目 → 调用 `init-interview` 子技能，拷问式问答引导用户逐步补全 `.ai`。
   - 已有项目 → 读取 README / 依赖配置 / 入口源码 / docs / 关键 issue 获取全貌；
     AI 自判信息是否充足，不足时引导用户安装并调用代码图谱 MCP（如 CodeGraph）；
     并把散落的历史关键取舍补成决策卡，跑 `--index` 生成决策索引。
4. **二开问询**（按需）：用户要求二次开发时，调用 `refactor-interview` 子技能确认改动边界与回归风险。

## 触发短语

- "开始开发这个项目" / "初始化项目" / "接入这个项目"
- "梳理一下项目" / "给项目建上下文" / "准备二次开发"

## 安装（客户端不同，目录不同）

将本目录（重命名为 `ai-dev-foundation`）整体放入对应客户端的 skills 目录：

> `gen_ai_docs.py` 只用 Python 标准库，目标项目无需安装任何依赖；
> 缺少 `python` 时初始化会明确报错，而不是生成半成品。
>
> 初始化与检测脚本提供 `.ps1` / `.sh` 双版本，行为与输出等价：
> Windows 用 `.ps1`（该环境的 `bash` 实际由 PowerShell 执行，`.sh` 不可靠）；
> 有真实 Bash 的 macOS / Linux 用 `.sh`。

| 客户端 | 目标路径 |
|--------|---------|
| CodeBuddy | `<项目>/.codebuddy/skills/ai-dev-foundation/` |
| Claude Code | `<项目>/.claude/skills/ai-dev-foundation/` |

放入后无需额外配置，`project_init.sh` 与 `detect_project.sh` 由主技能按相对路径调用。

## 目录结构

```
ai-dev-foundation/
├── README.md                    # 本文件
├── SKILL.md                     # 主流程：判空 → 初始化 → 分支 → 二开
├── scripts/
│   ├── project_init.ps1         # 目录骨架 + AGENTS.md（Windows）
│   ├── project_init.sh          # 同上（macOS / Linux）
│   ├── gen_ai_docs.py           # .ai/ 六文档 + decisions/；--index 重建决策索引
│   ├── detect_project.ps1       # 项目检测，输出 JSON（Windows）
│   └── detect_project.sh        # 同上（macOS / Linux）
├── references/
│   ├── ai_memory_spec.md        # .ai/ 规范摘要（分工、注入预算、开卡标准）
│   ├── ai_doc_fill_guide.md     # 六份 .ai 文档的填写规范与 AI 自判表
│   ├── codegraph_setup.md       # CodeGraph 按需安装/调用指引
│   └── templates/               # 模板正本：AGENTS.md / .ai 六文档 / 决策卡
├── init-interview/SKILL.md      # 空项目拷问式问答子技能
└── refactor-interview/SKILL.md  # 二次开发问询子技能
```

## 注意事项

- **子技能调用**：`init-interview` 与 `refactor-interview` 仅由主技能显式调用，不应被 AI 自动触发。
  若目标客户端不支持 `disable-model-invocation` 字段，请依赖主流程控制调用。
- **破坏性操作**：覆盖已有 `AGENTS.md` / `.ai/` 前会备份（`.ai_backup_<时间戳>/`）并需确认；
  调用代码图谱 MCP 前需用户授权。
- **CodeGraph 是可选增强**：仅当 AI 判断人工读取不足以掌握全貌时才引导安装，非内置依赖。
- **模板可扩充**：生成的 `.ai/` 文档为占位骨架，AI 会在交流/开发中自行扩充；
  但 front-matter 与固定二级标题不可改动。
- **模板只有一份**：`AGENTS.md` 与 `.ai/` 六文档、决策卡的正本都在 `references/templates/`，
  `.sh` 与 `.ps1` 直接读取该目录，脚本内无副本；整目录复制本 skill，别只拷 `scripts/`。
- **`.ps1` 需 UTF-8 with BOM**：Windows PowerShell 5.1 按 ANSI 解析无 BOM 的中文文件
  会报语法错误；改动脚本后若报 `Unexpected token`，先确认 BOM。
- **索引是生成物**：`roadmap.md` 的「决策索引」禁止手改，用 `gen_ai_docs.py --index` 重建。

## 许可证

MIT（可自由分发与修改）。
