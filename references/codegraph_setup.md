# CodeGraph 安装与调用指引（按需增强）

本指引供 `develop` skill 在"已有项目信息不足"时引导用户使用代码图谱 MCP。
**设计原则：CodeGraph 不是内置依赖，而是可选增强**——仅当 AI 判断人工读取不足以
掌握全貌时才引导，且需先安装再调用。

---

## 1. 何时需要 CodeGraph

出现以下信号时，人工读取成本高、易遗漏，建议引导用户启用代码图谱：

- `scale_signals.source_files` 较大（成百上千源码文件）
- `scale_signals.module_dirs` 多（跨多模块 / 多 package / monorepo）
- 入口逻辑跨多文件纠缠，仅靠读 `main.*` 无法理清调用链
- 需准确补全 `architecture.md` 的模块依赖、`api-contract.md` 的跨文件接口、
  `constraints.md` 的高风险模块

中小型项目（结构清晰、人工可读完）**不强制**使用，直接回填 `.ai` 即可。

---

## 2. 检查是否已安装

在客户端配置中探测是否有可用的代码图谱 MCP server（如 CodeGraph）：

- **CodeBuddy / Claude Code**：查看 `.mcp.json` 或客户端 MCP 设置中是否已注册
  `codegraph` / 类似代码索引服务。
- 若 `mcp_get_tool_description` 能查到图谱工具（如 `codegraph_index` /
  `codegraph_query`），说明已可用，直接进入第 4 步。

---

## 3. 未安装时的安装指引（通用）

若未安装，向用户提供以下通用路径（具体以官方文档为准）：

1. **确认客户端支持 MCP**：CodeBuddy / Claude Code 均支持 MCP server 配置。
2. **获取 CodeGraph（或等价代码图谱服务）**：参考其官方文档完成服务部署/注册，
   拿到 MCP server 的启动方式（命令或 URL）。
3. **写入客户端 MCP 配置**：在 `.mcp.json`（或对应客户端配置）中加入该 server，例如：
   ```json
   {
     "mcpServers": {
       "codegraph": {
         "command": "npx",
         "args": ["-y", "@your-org/codegraph-mcp"],
         "env": { "CODEGRAPH_TOKEN": "<your-token>" }
       }
     }
   }
   ```
   > 上例为占位，实际参数以 CodeGraph 官方文档为准。
4. **重启客户端** 使 MCP server 生效。

---

## 4. 安装后调用（获用户批准）

> 红线：构建代码图谱属于耗时 / 可能写索引的操作，调用前必须向用户说明影响并获批。

获批后，引导 AI 调用该 MCP 完成索引构建与查询，例如：
- 索引整个目标目录
- 查询核心入口的调用链 / 模块依赖图
- 查询跨文件接口签名

将图谱结果用于补全：
- `architecture.md`：模块依赖关系（允许/禁止的跨模块调用）
- `api-contract.md`：跨文件内部核心接口
- `constraints.md`：高风险模块（被广泛依赖、修改影响面大）

---

## 5. 用户拒绝时的退路

若用户拒绝安装 CodeGraph：
- 仅基于 `develop` 步骤 2 已读信息（README / 依赖 / 入口片段 / docs / issue）回填 `.ai`。
- 在标准化小结的"遗留风险"中明确标注：
  "未构建代码图谱，架构/调用链理解可能不完整，建议后续补充。"
