#!/usr/bin/env python3
"""导出离线内置 seed JSON 到 Flutter app/assets/seed/seed_g4a.json。"""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_PATH = ROOT.parent / "app" / "assets" / "seed" / "seed_g4a.json"


def main() -> int:
    versions = [
        {
            "id": "tongbian_2026_zh",
            "subject": "chinese",
            "publisher": "统编版（人民教育出版社）",
            "edition_year": 2026,
            "display_name": "统编版语文（2026新版）",
        },
        {
            "id": "renjiao_2026_math",
            "subject": "math",
            "publisher": "人民教育出版社",
            "edition_year": 2026,
            "display_name": "人教版数学（2026新版）",
        },
        {
            "id": "pep_2026_en",
            "subject": "english",
            "publisher": "人民教育出版社（PEP）",
            "edition_year": 2026,
            "display_name": "人教版PEP英语（2026新版）",
        },
    ]

    nodes = []
    for fp in sorted((ROOT / "curriculum").glob("*.json")):
        d = json.loads(fp.read_text(encoding="utf-8"))
        for n in d["nodes"]:
            nodes.append(
                {
                    **n,
                    "edition_id": d["edition_id"],
                    "grade": d["grade"],
                    "semester": d["semester"],
                    "subject": d["subject"],
                }
            )

    lessons = []
    for fp in sorted((ROOT / "lessons").glob("*.json")):
        lessons.extend(json.loads(fp.read_text(encoding="utf-8")))

    questions = []
    for fp in sorted((ROOT / "questions").glob("*.json")):
        for q in json.loads(fp.read_text(encoding="utf-8")):
            # 去掉仅构建期使用的 verify_expr
            item = {k: v for k, v in q.items() if k != "verify_expr"}
            questions.append(item)

    payload = {
        "schema_version": 1,
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "textbook_versions": versions,
        "curriculum_nodes": nodes,
        "knowledge_points": lessons,
        "questions": questions,
    }

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print(
        f"Exported {OUT_PATH}: versions={len(versions)}, nodes={len(nodes)}, "
        f"knowledge_points={len(lessons)}, questions={len(questions)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
