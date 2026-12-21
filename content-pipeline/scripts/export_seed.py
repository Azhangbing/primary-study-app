#!/usr/bin/env python3
"""导出离线内置 seed JSON 到 Flutter app/assets/seed/seed_g4a.json。"""
from __future__ import annotations

import json
import re
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_PATH = ROOT.parent / "app" / "assets" / "seed" / "seed_g4a.json"


def _spaced(s: str) -> str:
    return " ".join(list(s))


def format_vertical_mul(a: int, b: int) -> str:
    """生成像草稿本一样逐列右对齐的乘法竖式。"""
    product = a * b
    sa, sb, sp = str(a), str(b), str(product)

    # 情况 1：两个因数末尾都有 0（教材简便竖式）
    if a % 10 == 0 and b % 10 == 0:
        za = len(sa) - len(sa.rstrip("0"))
        zb = len(sb) - len(sb.rstrip("0"))
        na = sa[:-za]
        nb = sb[:-zb]
        core = str(int(na) * int(nb))
        total_z = za + zb
        left_w = max(len(na), len(nb), len(core))
        right_w = max(za, zb, total_z)

        def row(op: str, left: str, right: str) -> str:
            l_str = _spaced(left).rjust(left_w * 2 - 1)
            r_str = _spaced(right).ljust(right_w * 2 - 1)
            return f"{op} {l_str} | {r_str}"

        bar = "─" * (2 + left_w * 2 - 1 + 3 + right_w * 2 - 1)
        return "\n".join([
            row(" ", na, "0" * za),
            row("×", nb, "0" * zb),
            bar,
            row(" ", core, "0" * total_z) + f"   ← 先算 {na}×{nb}={core}，再补 {total_z} 个 0",
        ])

    # 情况 2：标准多位数竖式（一列一列严格对齐个位、十位、百位……）
    digits_b = [int(ch) for ch in reversed(sb)]
    # 每一列占 2 个字符宽度（数字 + 空格）
    max_digits = max(len(sa), len(sb), len(sp))
    col_w = max_digits * 2 - 1  # 最后一位后面无尾随空格

    def align_right(num_str: str, shift_left: int = 0) -> str:
        """shift_left=0 对齐个位，shift_left=1 对齐十位（左移一列）。"""
        body = _spaced(num_str)
        pad_right = "  " * shift_left
        return (body + pad_right).rjust(col_w)

    prefix_w = 2  # "× " or "  "
    bar = "─" * (prefix_w + col_w)
    lines = [
        f"  {align_right(sa)}",
        f"× {align_right(sb)}",
        bar,
    ]
    partial_count = 0
    for shift, d in enumerate(digits_b):
        if d == 0:
            continue
        p = a * d
        place_val = d * (10 ** shift)
        note_align = "末位对齐个位" if shift == 0 else ("末位对齐十位" if shift == 1 else f"末位对齐 10^{shift} 位")
        lines.append(f"  {align_right(str(p), shift)}   ← {a}×{place_val}={p * (10 ** shift)}（{note_align}）")
        partial_count += 1
    if partial_count > 1:
        lines.append(bar)
        lines.append(f"  {align_right(sp)}")
    return "\n".join(lines)


_MUL_RE = re.compile(r"(\d{2,4})\s*×\s*(\d{2,3})")


def attach_vertical_if_needed(item: dict) -> None:
    if item.get("subject") != "math":
        return
    if item.get("topic") != "三位数乘两位数":
        return
    exp = item.get("explanation")
    if not isinstance(exp, dict):
        return
    if exp.get("vertical"):
        return
    m = _MUL_RE.search(item.get("stem", ""))
    if not m:
        return
    a, b = int(m.group(1)), int(m.group(2))
    if a < 10 or b < 10:
        return
    # 确保只给计算类/乘积类加竖式，末尾几个0也适合展示！
    exp["vertical"] = format_vertical_mul(a, b)
    item["explanation"] = exp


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
            attach_vertical_if_needed(item)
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
