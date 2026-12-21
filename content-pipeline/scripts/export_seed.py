#!/usr/bin/env python3
"""导出离线内置 seed JSON 到 Flutter app/assets/seed/seed_g4a.json。"""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_PATH = ROOT.parent / "app" / "assets" / "seed" / "seed_g4a.json"


def infer_topic(q: dict) -> str:
    if q.get("topic"):
        return q["topic"]
    subj = q.get("subject", "")
    nid = q.get("node_id", "")
    tag = q.get("source_tag", "")
    if subj == "chinese":
        if "字音" in tag or "多音" in tag:
            return "字音字形"
        if "古诗" in tag or "文言" in tag or "默写" in tag or "诗意" in tag:
            return "古诗文与名句"
        if "修辞" in tag:
            return "修辞手法"
        if "说明" in tag or "表达" in tag or "u6" in nid:
            return "说明方法与习作"
        return "课文理解与阅读"
    if subj == "math":
        if "u1" in nid:
            return "近似数与比较" if "近似" in tag or "比较" in tag else "万以上数的认识"
        if "u2" in nid:
            return "角的度量与分类"
        if "u3" in nid:
            return "积的变化规律" if "规律" in tag else "三位数乘两位数"
        if "u4_l1" in nid:
            return "加法模型"
        if "u4_l2" in nid or "总价" in tag:
            return "总价模型"
        if "u4_l3" in nid or "路程" in tag:
            return "路程模型"
        if "u5" in nid:
            return "平行与四边形"
        if "u6" in nid:
            return "条形统计图"
        if "u7" in nid:
            return "位置与方向"
        if "u8" in nid:
            return "鸡兔同笼"
        return "三位数乘两位数"
    if subj == "english":
        if "冠词" in tag:
            return "冠词 a/an"
        if "现在进行" in tag:
            return "现在进行时"
        if "is 与 has" in tag:
            return "be动词与 is/has"
        if "单复数" in tag:
            return "物主代词与单复数"
        if "拼写" in tag or "词汇" in tag or "短语" in tag:
            return "核心词汇与拼写"
        return "情景交际与阅读"
    return "综合"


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
            # 去掉仅构建期使用的 verify_expr，并确保每道题都有 topic 分类标签
            item = {k: v for k, v in q.items() if k != "verify_expr"}
            item["topic"] = infer_topic(item)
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
