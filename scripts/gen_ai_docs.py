#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ai-dev-foundation .ai/ 心智知识库生成器（标准库实现，无第三方依赖）。

职责：
  1. 按 templates/ 下的模板在 <target>/.ai/ 生成六份文档 + decisions/ 决策卡目录；
  2. 为每份文档写入符合「扁平 YAML 子集」契约的 front-matter（自动填 doc / version / updated / status）；
  3. --index 模式：从 decisions/*.md 的 front-matter 重建 roadmap.md 的「## 决策索引」表格。

红线（与 references/ai_memory_spec.md 一致）：
  - .ai/ 固定文件名不得改名或移动；工具按固定路径读取。
  - front-matter 只允许 key: scalar / key: [a, b] / key: null 三种形态。
  - 覆盖已有文件必须先备份（--force 亦备份为 .ai_backup_<时间戳>/）。
  - 决策索引只能由本脚本生成，禁止手改。

用法：
  python gen_ai_docs.py                 # 在 <target>/.ai 生成/补全缺失文件（不覆盖已有）
  python gen_ai_docs.py --existing      # 已有项目模式：只建 .ai/ 相关，不碰 src/tests/docs/scripts
  python gen_ai_docs.py --force         # 覆盖已有 .ai 文件（自动先备份）
  python gen_ai_docs.py --index         # 仅重建 roadmap.md 的决策索引
  python gen_ai_docs.py --target PATH   # 指定目标目录（默认当前目录）
"""

from __future__ import annotations

import argparse
import datetime as _dt
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
TEMPLATE_DIR = HERE.parent / "references" / "templates"

# .ai/ 下固定文件名 -> doc 取值（front-matter 的 doc 字段，决定解析器怎么读）
DOC_KIND = {
    "README.md": "readme",
    "project_goal.md": "goal",
    "roadmap.md": "roadmap",
    "constraints.md": "constraints",
    "architecture.md": "architecture",
    "api-contract.md": "api",
}

# 生成顺序（README 先，因为它本身是格式契约，其余文档遵守它）
ORDER = ["README.md", "project_goal.md", "roadmap.md", "constraints.md",
         "architecture.md", "api-contract.md"]


def _today() -> str:
    return _dt.date.today().isoformat()


def render_front_matter(kind: str) -> str:
    """按 doc 类型产出通用字段 + 专属字段的 front-matter 块。"""
    lines = ["---", f"doc: {kind}", "version: 1.0", f"updated: {_today()}"]
    if kind == "roadmap":
        # roadmap 专属：当前阶段 / 当前状态，供自演化逻辑读取
        lines += ["status: active", "current_phase: v0.1", "current_status: planning"]
    elif kind == "decision":
        lines += ["status: proposed", "date: " + _today(), "phase: null",
                  "tasks: []", "tags: []", "supersedes: null"]
    else:
        lines += ["status: draft"]
    lines.append("---")
    return "\n".join(lines) + "\n\n"


def _backup(root: Path) -> Path:
    stamp = _dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    backup = root / f".ai_backup_{stamp}"
    # 脚本已先备份过时 .ai 目录已存在，临时目录（如 /tmp 软链到 C:）路径大小写也可能撞上
    n = 1
    while backup.exists():
        backup = root / f".ai_backup_{stamp}_{n}"
        n += 1
    backup.mkdir(parents=True, exist_ok=True)
    src = root / ".ai"
    if src.is_dir():
        shutil.copytree(src, backup / ".ai")
    agents = root / "AGENTS.md"
    if agents.is_file():
        shutil.copy2(agents, backup / "AGENTS.md")
    return backup


def generate(target: Path, force: bool, existing: bool) -> int:
    root = target.resolve()
    ai_dir = root / ".ai"
    decisions_dir = ai_dir / "decisions"

    if not TEMPLATE_DIR.is_dir():
        print(f"[x] 模板目录缺失: {TEMPLATE_DIR}", file=sys.stderr)
        return 2

    # 覆盖前统一备份一次，避免逐个文件反复备份
    will_overwrite = force and ai_dir.is_dir()
    if will_overwrite:
        b = _backup(root)
        print(f"[!] 已有 .ai/ 将覆盖，已备份到 {b.name}/")

    ai_dir.mkdir(parents=True, exist_ok=True)
    decisions_dir.mkdir(parents=True, exist_ok=True)

    if not existing:
        for d in ("src", "tests", "docs", "scripts"):
            (root / d).mkdir(parents=True, exist_ok=True)

    written, skipped = [], []
    for name in ORDER:
        tpl = TEMPLATE_DIR / name
        if not tpl.is_file():
            print(f"[x] 模板缺失: {tpl}", file=sys.stderr)
            return 2
        dst = ai_dir / name
        if dst.exists() and not force:
            skipped.append(name)
            continue
        body = tpl.read_text(encoding="utf-8")
        dst.write_text(render_front_matter(DOC_KIND[name]) + body, encoding="utf-8")
        written.append(name)

    tpl_dec = TEMPLATE_DIR / "_TEMPLATE.md"
    if tpl_dec.is_file():
        dst = decisions_dir / "_TEMPLATE.md"
        if dst.exists() and not force:
            skipped.append("decisions/_TEMPLATE.md")
        else:
            body = tpl_dec.read_text(encoding="utf-8")
            dst.write_text(render_front_matter("decision") + body, encoding="utf-8")
            written.append("decisions/_TEMPLATE.md")

    for w in written:
        print(f"[+] .ai/{w}")
    for s in skipped:
        print(f"[=] .ai/{s} 已存在，跳过（--force 覆盖）")
    return 0


# --------------------------- 决策索引重建 ---------------------------

# 允许文件带 UTF-8 BOM（Windows 编辑器常见），否则 \A--- 锚点会失配
_FM_RE = re.compile(r"\A\ufeff?---\r?\n(.*?)\r?\n---\r?\n", re.S)


def parse_front_matter(text: str) -> dict:
    """解析扁平 YAML 子集。只支持 key: 标量 / key: [a, b] / key: null。"""
    m = _FM_RE.match(text)
    if not m:
        return {}
    out: dict = {}
    for raw in m.group(1).splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or ":" not in line:
            continue
        key, _, val = line.partition(":")
        key, val = key.strip(), val.strip()
        if val.startswith("[") and val.endswith("]"):
            inner = val[1:-1].strip()
            out[key] = [x.strip() for x in inner.split(",") if x.strip()] if inner else []
        elif val in ("null", "~", ""):
            out[key] = None
        else:
            out[key] = val.strip("'\"")
    return out


INDEX_HEADING = "## 决策索引"
INDEX_INTRO = ("> 由 `.ai/decisions/*.md` 的 front-matter 汇总生成，**禁止手改**。\n"
               "> 重建命令：`python scripts/gen_ai_docs.py --index`\n\n")


def rebuild_index(target: Path) -> int:
    root = target.resolve()
    roadmap = root / ".ai" / "roadmap.md"
    dec_dir = root / ".ai" / "decisions"
    if not roadmap.is_file():
        print(f"[x] 找不到 {roadmap}", file=sys.stderr)
        return 2

    rows = []
    for f in sorted(dec_dir.glob("DEC-*.md")):
        fm = parse_front_matter(f.read_text(encoding="utf-8"))
        rows.append("| {id} | {title} | {status} | {date} | {phase} |".format(
            id=fm.get("id") or f.stem,
            title=fm.get("title") or "-",
            status=fm.get("status") or "-",
            date=fm.get("date") or "-",
            phase=fm.get("phase") or "-",
        ))

    table = ["| ID | 标题 | 状态 | 日期 | 阶段 |", "|:---|:---|:---|:---|:---|"]
    table += rows or ["| - | 暂无决策卡 | - | - | - |"]
    block = INDEX_HEADING + "\n\n" + INDEX_INTRO + "\n".join(table) + "\n"

    text = roadmap.read_text(encoding="utf-8")
    # 替换到下一个二级标题为止；没有该章节则追加
    pattern = re.compile(r"^## 决策索引\s*$.*?(?=^## |\Z)", re.S | re.M)
    if pattern.search(text):
        text = pattern.sub(block + "\n", text, count=1)
    else:
        text = text.rstrip() + "\n\n" + block
    roadmap.write_text(text, encoding="utf-8")
    print(f"[+] 决策索引已重建：{len(rows)} 条 → .ai/roadmap.md")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--target", default=".", help="目标项目根目录，默认当前目录")
    ap.add_argument("--force", action="store_true", help="覆盖已有 .ai 文件（自动先备份）")
    ap.add_argument("--existing", action="store_true", help="已有项目模式：不创建工程目录")
    ap.add_argument("--index", action="store_true", help="仅重建 roadmap 的决策索引")
    args = ap.parse_args()

    target = Path(args.target)
    if not target.is_dir():
        print(f"[x] 目录不存在: {target}", file=sys.stderr)
        return 2
    if args.index:
        return rebuild_index(target)
    return generate(target, args.force, args.existing)


if __name__ == "__main__":
    sys.exit(main())
