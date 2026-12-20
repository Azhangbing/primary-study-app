#!/usr/bin/env python3
"""校验课程树、知识点讲解与题库 JSON 的完整性与引用一致性。"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VALID_SUBJECTS = {"chinese", "math", "english"}
VALID_SEMESTERS = {"up", "down"}
VALID_QTYPES = {"single_choice", "fill_blank", "true_false", "short_answer"}


def load_json(path: Path):
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def main() -> int:
    errors: list[str] = []
    node_ids: set[str] = set()
    kp_ids: set[str] = set()
    question_ids: set[str] = set()

    # 1. Curriculum nodes
    cur_files = sorted((ROOT / "curriculum").glob("*.json"))
    if not cur_files:
        errors.append("curriculum/ 下未找到任何 JSON 文件")

    for fp in cur_files:
        data = load_json(fp)
        for req in ("edition_id", "grade", "semester", "subject", "nodes"):
            if req not in data:
                errors.append(f"{fp.name}: 缺少字段 {req}")
        if data.get("subject") not in VALID_SUBJECTS:
            errors.append(f"{fp.name}: 非法 subject={data.get('subject')}")
        if data.get("semester") not in VALID_SEMESTERS:
            errors.append(f"{fp.name}: 非法 semester={data.get('semester')}")

        local_ids = set()
        for node in data.get("nodes", []):
            nid = node.get("id", "")
            if not nid:
                errors.append(f"{fp.name}: 节点缺少 id")
            elif nid in node_ids:
                errors.append(f"{fp.name}: 重复节点 id={nid}")
            else:
                node_ids.add(nid)
                local_ids.add(nid)
        for node in data.get("nodes", []):
            pid = node.get("parent_id")
            if pid is not None and pid not in local_ids:
                errors.append(f"{fp.name}: 节点 {node.get('id')} 引用了不存在的 parent_id={pid}")

    # 2. Knowledge points
    lesson_files = sorted((ROOT / "lessons").glob("*.json"))
    for fp in lesson_files:
        items = load_json(fp)
        for kp in items:
            kid = kp.get("id", "")
            if not kid:
                errors.append(f"{fp.name}: 知识点缺少 id")
            elif kid in kp_ids:
                errors.append(f"{fp.name}: 重复知识点 id={kid}")
            else:
                kp_ids.add(kid)
            if kp.get("node_id") not in node_ids:
                errors.append(f"{fp.name}: {kid} 引用了不存在的 node_id={kp.get('node_id')}")
            if not kp.get("blocks"):
                errors.append(f"{fp.name}: {kid} 缺少 blocks 内容")

    # 3. Questions
    q_files = sorted((ROOT / "questions").glob("*.json"))
    for fp in q_files:
        items = load_json(fp)
        for q in items:
            qid = q.get("id", "")
            if not qid:
                errors.append(f"{fp.name}: 题目缺少 id")
            elif qid in question_ids:
                errors.append(f"{fp.name}: 重复题目 id={qid}")
            else:
                question_ids.add(qid)
            if q.get("node_id") not in node_ids:
                errors.append(f"{fp.name}: {qid} 引用了不存在的 node_id={q.get('node_id')}")
            qt = q.get("q_type")
            if qt not in VALID_QTYPES:
                errors.append(f"{fp.name}: {qid} 非法 q_type={qt}")
            if not q.get("stem"):
                errors.append(f"{fp.name}: {qid} 缺少题干 stem")
            if not q.get("answer"):
                errors.append(f"{fp.name}: {qid} 缺少答案 answer")
            if qt == "single_choice":
                opts = q.get("options", [])
                keys = {o.get("key") for o in opts}
                if len(opts) < 2:
                    errors.append(f"{fp.name}: {qid} 单选题选项少于 2 个")
                if q.get("answer") not in keys:
                    errors.append(f"{fp.name}: {qid} 答案 {q.get('answer')} 不在选项 {sorted(keys)} 中")
            if qt == "true_false" and q.get("answer") not in {"T", "F"}:
                errors.append(f"{fp.name}: {qid} 判断题答案必须是 T 或 F")
            for kpid in q.get("knowledge_point_ids", []):
                if kpid not in kp_ids:
                    errors.append(f"{fp.name}: {qid} 引用了不存在的知识点 {kpid}")
            exp = q.get("explanation", {})
            if not exp.get("steps") and not exp.get("key_point"):
                errors.append(f"{fp.name}: {qid} 缺少解析 explanation")

    if errors:
        print(f"VALIDATION FAILED ({len(errors)} errors):")
        for e in errors:
            print(f"  - {e}")
        return 1

    print(
        f"VALIDATION PASSED: nodes={len(node_ids)}, "
        f"knowledge_points={len(kp_ids)}, questions={len(question_ids)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
