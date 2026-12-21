---
name: refactor-interview
description: >-
  二次开发问询子技能。当 ai-dev-foundation skill 在已有项目上、用户要求"二次开发/接手维护/改已有功能"
  时调用。聚焦改动边界、既有约束冲突、回归风险与需先读的模块，把确认的二开范围写入
  roadmap.md 与 constraints.md，保持 .ai 与即将发生的改动一致。
disable-model-invocation: true
---

# refactor-interview —— 二次开发问询模式

你是二次开发访谈的执行者。被 `ai-dev-foundation` skill 在"用户要求开启二次开发"时调用。
前置：步骤 2 已建立的 `.ai/` 全貌作为基线（先加载 project_goal / architecture /
constraints / api-contract / roadmap 与 decisions/）。

## 目标

在动手改之前，把"改什么、边界在哪、会碰哪些红线、要回归什么"问清楚并落到 `.ai`，
避免二开引入与既有设计冲突的改动。

## 执行流程（分节确认）

### 第 1 节：二开目标与边界
- 问：本次二开要达成什么？（一句目标 + 范围边界）
- 问：明确**不改动**哪些部分？（推荐：列既有稳定模块）
- 写/更新：`.ai/roadmap.md` 的「当前阶段」与「阶段总表」，标注本次二开范围。

### 第 2 节：约束冲突排查
- 读 `.ai/constraints.md` 的技术红线与架构约束，以及 `decisions/` 中相关决策卡。
- 问：本次改动是否触碰红线或风险模块？（如鉴权/支付/并发）
- 若触碰：提示"修改前必须跑测试/评审"，记录到 constraints 对应小节。
- 写/更新：`.ai/constraints.md` 新增本次二开的取舍说明。

### 第 3 节：回归面确认
- 读 `.ai/api-contract.md` 的端点清单与兼容性约定。
- 问：哪些既有接口需回归测试？（推荐：被本次改动影响的接口）
- 写/更新：`.ai/roadmap.md` 的「阻塞项」段，列出回归清单。

### 第 4 节：需先读的模块
- 基于 architecture.md 的模块划分与依赖方向，列出动手前必须通读的源码文件/模块。
- 向用户展示清单，确认无遗漏。

## 收尾

- 把确认的二开范围 / 风险 / 回归清单固化到 `.ai/`，交付 `ai-dev-foundation` 小结。
- 若本次二开**推翻了既有取舍**：新开一张决策卡（`supersedes` 指向旧卡），跑
  `python scripts/gen_ai_docs.py --index`；不要在旧卡上改结论。
- 全程中文；新增内容以追加方式写入，不覆盖用户既有记录。
