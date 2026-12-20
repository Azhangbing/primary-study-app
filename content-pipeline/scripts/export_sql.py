#!/usr/bin/env python3
"""从离线 seed_g4a.json 生成幂等 PostgreSQL 种子脚本（可在 Supabase SQL Editor 直接执行）。"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SEED_PATH = ROOT.parent / "app" / "assets" / "seed" / "seed_g4a.json"
OUT_SQL = ROOT.parent / "supabase" / "migrations" / "0002_seed_g4a.sql"


def sql_str(val: str | None) -> str:
    if val is None:
        return "NULL"
    return "'" + str(val).replace("'", "''") + "'"


def sql_json(val) -> str:
    return sql_str(json.dumps(val, ensure_ascii=False)) + "::jsonb"


def main() -> int:
    data = json.loads(SEED_PATH.read_text(encoding="utf-8"))
    lines: list[str] = [
        "-- 自动生成：四年级上册（2026新版）幂等种子数据",
        "-- 生成脚本：content-pipeline/scripts/export_sql.py",
        "begin;",
        "",
    ]

    # 1. textbook_versions
    for v in data["textbook_versions"]:
        lines.append(
            "insert into public.textbook_versions (id, subject, publisher, edition_year, display_name) values ("
            f"{sql_str(v['id'])}, {sql_str(v['subject'])}, {sql_str(v['publisher'])}, "
            f"{int(v['edition_year'])}, {sql_str(v['display_name'])}) "
            "on conflict (id) do update set "
            "subject = excluded.subject, publisher = excluded.publisher, "
            "edition_year = excluded.edition_year, display_name = excluded.display_name;"
        )
    lines.append("")

    # 2. curriculum_nodes（先插父节点，再插子节点，避免外键冲突）
    nodes = sorted(
        data["curriculum_nodes"],
        key=lambda n: (0 if n.get("parent_id") is None else 1, n.get("sort_order", 0), n["id"]),
    )
    for n in nodes:
        lines.append(
            "insert into public.curriculum_nodes "
            "(id, edition_id, grade, semester, subject, parent_id, node_type, title, subtitle, sort_order) values ("
            f"{sql_str(n['id'])}, {sql_str(n['edition_id'])}, {int(n['grade'])}, {sql_str(n['semester'])}, "
            f"{sql_str(n['subject'])}, {sql_str(n.get('parent_id'))}, {sql_str(n['node_type'])}, "
            f"{sql_str(n['title'])}, {sql_str(n.get('subtitle', ''))}, {int(n.get('sort_order', 0))}) "
            "on conflict (id) do update set "
            "edition_id = excluded.edition_id, parent_id = excluded.parent_id, "
            "node_type = excluded.node_type, title = excluded.title, "
            "subtitle = excluded.subtitle, sort_order = excluded.sort_order, updated_at = now();"
        )
    lines.append("")

    # 3. knowledge_points
    for kp in data["knowledge_points"]:
        lines.append(
            "insert into public.knowledge_points "
            "(id, edition_id, node_id, grade, semester, subject, title, summary, difficulty, tags, blocks) values ("
            f"{sql_str(kp['id'])}, {sql_str(kp['edition_id'])}, {sql_str(kp['node_id'])}, "
            f"{int(kp['grade'])}, {sql_str(kp['semester'])}, {sql_str(kp['subject'])}, "
            f"{sql_str(kp['title'])}, {sql_str(kp.get('summary', ''))}, {int(kp.get('difficulty', 1))}, "
            f"{sql_json(kp.get('tags', []))}, {sql_json(kp.get('blocks', []))}) "
            "on conflict (id) do update set "
            "node_id = excluded.node_id, title = excluded.title, summary = excluded.summary, "
            "difficulty = excluded.difficulty, tags = excluded.tags, blocks = excluded.blocks, updated_at = now();"
        )
    lines.append("")

    # 4. questions
    for q in data["questions"]:
        lines.append(
            "insert into public.questions "
            "(id, edition_id, node_id, grade, semester, subject, knowledge_point_ids, q_type, difficulty, "
            "source_tag, stem, media, options, answer, answer_aliases, explanation, verified_by) values ("
            f"{sql_str(q['id'])}, {sql_str(q['edition_id'])}, {sql_str(q['node_id'])}, "
            f"{int(q['grade'])}, {sql_str(q['semester'])}, {sql_str(q['subject'])}, "
            f"{sql_json(q.get('knowledge_point_ids', []))}, {sql_str(q['q_type'])}, {int(q.get('difficulty', 1))}, "
            f"{sql_str(q.get('source_tag', ''))}, {sql_str(q['stem'])}, {sql_json(q.get('media', {}))}, "
            f"{sql_json(q.get('options', []))}, {sql_str(q['answer'])}, "
            f"{sql_json(q.get('answer_aliases', []))}, {sql_json(q.get('explanation', {}))}, "
            f"{sql_str(q.get('verified_by', 'manual'))}) "
            "on conflict (id) do update set "
            "node_id = excluded.node_id, knowledge_point_ids = excluded.knowledge_point_ids, "
            "q_type = excluded.q_type, difficulty = excluded.difficulty, source_tag = excluded.source_tag, "
            "stem = excluded.stem, media = excluded.media, options = excluded.options, "
            "answer = excluded.answer, answer_aliases = excluded.answer_aliases, "
            "explanation = excluded.explanation, verified_by = excluded.verified_by, updated_at = now();"
        )

    lines.extend(["", "commit;", ""])
    OUT_SQL.write_text("\n".join(lines), encoding="utf-8")
    print(
        f"Exported {OUT_SQL}: versions={len(data['textbook_versions'])}, "
        f"nodes={len(nodes)}, kps={len(data['knowledge_points'])}, questions={len(data['questions'])}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
