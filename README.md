# ai-dev-foundation

> AI 工程化项目构建与开发初始化技能。
> 在任何项目上开始开发前，先让 AI 准确掌握项目全貌（依赖版本、入口逻辑、文档、短板），
> 并建立一套可长期保持与源码一致的 `.ai/` 心智知识库 + `AGENTS.md` 契约。

## 这个技能做什么

初始化构建阶段（一次性），不介入后续日常开发——后续由生成的 `AGENTS.md` 主导 AI 工作：

1. **判空**：检测目标目录是空项目还是已有项目（输出标准化 JSON）。
2. **初始化**：调用 `project_init.sh` 生成目录骨架（`src/ tests/ docs/ scripts/ .ai/`）、
   `AGENTS.md` 与 5 份 `.ai/` 占位文档。
3. **分支补全**：
   - 空项目 → 调用 `init-interview` 子技能，拷问式问答引导用户逐步补全 `.ai`。
   - 已有项目 → 读取 README / 依赖配置 / 入口源码 / docs / 关键 issue 获取全貌；
     AI 自判信息是否充足，不足时引导用户安装并调用代码图谱 MCP（如 CodeGraph）。
4. **二开问询**（按需）：用户要求二次开发时，调用 `refactor-interview` 子技能确认改动边界与回归风险。

## 触发短语

- "开始开发这个项目" / "初始化项目" / "接入这个项目"
- "梳理一下项目" / "给项目建上下文" / "准备二次开发"

## 安装（客户端不同，目录不同）

将本目录（重命名为 `ai-dev-foundation`）整体放入对应客户端的 skills 目录：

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
│   ├── project_init.sh          # 工程骨架 + .ai/ 模板 + AGENTS.md 生成
│   └── detect_project.sh        # 项目检测，输出 JSON
├── references/
│   ├── ai_doc_fill_guide.md     # 五份 .ai 文档的填写规范与 AI 自判表
│   └── codegraph_setup.md       # CodeGraph 按需安装/调用指引
├── init-interview/SKILL.md      # 空项目拷问式问答子技能
└── refactor-interview/SKILL.md  # 二次开发问询子技能
```

## 注意事项

- **子技能调用**：`init-interview` 与 `refactor-interview` 仅由主技能显式调用，不应被 AI 自动触发。
  若目标客户端不支持 `disable-model-invocation` 字段，请依赖主流程控制调用。
- **破坏性操作**：覆盖已有 `AGENTS.md` / `.ai/` 前会备份（`.ai_backup_<时间戳>/`）并需确认；
  调用代码图谱 MCP 前需用户授权。
- **CodeGraph 是可选增强**：仅当 AI 判断人工读取不足以掌握全貌时才引导安装，非内置依赖。
- **模板可扩充**：生成的 `.ai/` 文档为最简占位，AI 会在交流/开发中自行扩充，无需拘泥初始骨架。

## 许可证

MIT（可自由分发与修改）。
