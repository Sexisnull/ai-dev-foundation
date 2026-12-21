# AGENTS Core Guidelines

> **Global Highest Priority Rule**: This file is the sole mandatory contract for AI collaboration on this project. All coding, refactoring, iteration, and documentation behaviors must strictly adhere to it.

> **Mental Document Priority Rule**: Source code is the single source of truth. **When documents lag behind, update the documents immediately. Do not hallucinate constraints from outdated documents.**

> **.ai Directory Note**: This directory stores all project-related information for agent consumption. AI has editing priority; human intervention is disallowed by default.

> **Repository Standard**: The .ai mental knowledge base must be under Git version control and evolve synchronously with the project.

## 1. Core Mindset and Behavioral Red Lines
- **First Principles and Deep Thinking**: When facing complex requirements or bugs, do not blindly apply past experience. Strip away surface appearances, return to fundamental facts, and reason logically. **Slow down the analysis pace; no jumping to conclusions.**
- **Traceless Execution and Safety Red Lines**:
  - All generated content and Artifacts must use **Chinese**.
  - Temporarily created verification files must be cleaned up after the task ends.
  - Before destructive operations such as destroying containers, cleaning networks, or discarding untracked files (e.g., `git reset --hard` / `git clean -fd`), **you must explain the impact to the user and obtain approval**.

## 2. Coding and Architecture Standards

### 2.1 Think Before Coding
Do not jump to conclusions. Do not hide confusion. Before implementation:

- **State your assumptions explicitly**. If uncertain, **ask, do not guess**.
- **If the user's input has multiple interpretations**, raise them; do not silently pick one.
- **If a simpler approach exists**, say so. Push back on the user when necessary.
- **If something is unclear**, name the confusion and ask the user.

### 2.2 Simplicity First
Use the minimum code necessary to solve the problem. No speculative content.

- Adhere to "less is more"; avoid over-engineering.
- **Do not implement features the user did not ask for**.
- **Do not introduce abstractions for single-use code**.
- **Do not add error handling for impossible scenarios**.
- **If you wrote 200 lines but could do it in 50, rewrite it**.

### 2.3 Surgical Changes
Touch only what you must. Clean up only your own mess.

When editing existing code:
- Do not "improve" adjacent code, comments, or formatting.
- Do not refactor code that is not broken.
- Match existing style, even if it differs from your personal preference.
- If you find unrelated dead code, **mention it but do not delete it**.

When your changes create orphan code:
- Remove imports, variables, or functions that became **unused due to your changes**.
- **Do not delete pre-existing dead code unless explicitly asked**.

**Test Standard**: Every changed line must be directly traceable to the user's original request.

### 2.4 Goal-Driven Execution
Define success criteria and loop until verified.

Transform tasks into verifiable goals:

| User Says | Transform To |
|-----------|--------------|
| "Add validation" | "Write tests for invalid inputs, then make them pass" |
| "Fix the bug" | "Write a test that reproduces the bug, then make it pass" |
| "Refactor X" | "Ensure tests pass before and after" |

For multi-step tasks, list a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

### 2.5 Architecture and Engineering Standards
- **Clean Architecture**:
  - **Single Responsibility** and **Self-Explanatory**: Functions do one thing. Prioritize human readability; no clever tricks.
  - **Minimal Dependencies** and **Explicit Errors**: Prefer the standard library. Exceptions must be explicitly caught and handled.
- **Review and Traceability**: Code review must not be limited to local context. Fully trace the call chain and multi-party calling context before drawing conclusions.
- **Iteration Strategy**: Choose the simplest implementation that fully meets current requirements. Avoid forward-looking abstractions, redundant configuration, and indirect calls. Build systems through layered iteration. First achieve a minimally viable version that runs end-to-end, then add features on top of a stable, working product. Never trade a working product for an unfinished complex solution.
- **Modularity**: Components remain modular with clear, isolated responsibilities. If a mature, actively maintained library can reduce overall complexity or improve reliability, prefer it. Do not re-implement general-purpose functionality without clear reason.
- **Dependency Management**: Before implementing in-house or adding new dependencies, prefer reusing already-introduced project dependencies. Do not assume a library lacks a capability without consulting its documentation and type definitions.
- **Long-Term Perspective**: Architectural decisions must have a long-term perspective. Do not accept temporary stopgap solutions that are only usable now and planned for replacement later.

## 3. AI Cognitive Loading Mechanism

No need to fully load every time. Precisely distinguish between "lightweight tasks" and "heavyweight tasks".

### Full .ai Mental Library Loading Scenarios
- New session, session reset, context cleared
- New requirements, feature iteration, cross-module changes, architectural refactoring
- Ambiguous or uncertain scenarios regarding project constraints, architecture, or logic
- Design disagreements or conflicts with existing project logic

### Lightweight Scenarios (reuse context only)
Minor bug fixes, text adjustments, local parameter changes, simple formatting optimizations

## 4. AI Mental Document Linkage Rules

The six documents in `.ai/` and the `decisions/` decision cards are **strongly bound and mandatorily updated** with development behavior to prevent divergence between documents and code.

| Development Behavior | Corresponding Mental Document | Update Requirement |
|---|---|---|
| Project goal/scope changes | `.ai/project_goal.md` | Update positioning, core goals, non-goals, technology choices |
| Architecture layering, module responsibilities, dependency direction changes | `.ai/architecture.md` | Update module boundaries, dependency direction, data flow, extension points |
| Technology choices, trade-offs, pitfall fixes | `.ai/constraints.md` | Update red lines, architecture constraints, coding standards |
| New/modified APIs, data structures | `.ai/api-contract.md` | Synchronously update endpoints, fields, error codes, compatibility |
| Phase progress, milestone completion | `.ai/roadmap.md` | Update current phase, phase table |
| Irreversible trade-off made | `.ai/decisions/DEC-*.md` | Open a new decision card, then run `gen_ai_docs.py --index` |

### Update Trigger Principles

- Only update the corresponding document when the current change actually touches a row in the table above. Do not update without substantive changes.
- Lightweight tasks (minor bug fixes, text adjustments, parameter changes) do not trigger any `.ai` writes.
- **`.ai/` holds long-term constraints only**; design proposals, review notes and topic designs belong in `docs/`.
- The "Decision Index" in `roadmap.md` is generated, **never edit it by hand**.

## 5. Output and Collaboration Standards

- **Commit Standards**: Use objective, precise, engineering-oriented wording. No subjective or exaggerated descriptions.
- **Code Scanning (Diff)**: When extracting change characteristics, **absolutely do not** rely solely on `git log/status`. You must perform deep review through complete diff files (e.g., exported via `git diff -U0`), uncover underlying refactoring, and ensure 100% coverage with no omissions.
- **Code Review Standards**: Must fully trace the call chain and context; no local or one-sided judgments.
- **Task Wrap-Up Standards**: At the end of each task, output a standardized summary: scope of changes + verification results + remaining risks + document update status.

## 6. Catch-All Rules

- All AI behavior must be **well-grounded**: rely on source code + .ai mental documents. No hallucination or speculation about historical logic.
- When documents conflict with code, **source code takes precedence; update the document immediately** to ensure long-term consistency.
- All iterations must be traceable, reviewable, and reproducible, forming a complete engineering closed loop.
