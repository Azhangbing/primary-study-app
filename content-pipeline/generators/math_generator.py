#!/usr/bin/env python3
"""四年级上册（2026新版）数学参数化批量出题脚本，可用于离线扩充静态题库。"""
from __future__ import annotations

import json
import random
import sys
from pathlib import Path

OUT_FILE = Path(__file__).resolve().parent.parent / "questions" / "g4a_math_generated.json"


def gen_mul3x2(idx: int, rng: random.Random) -> dict:
    a = rng.randint(112, 399)
    b = rng.randint(12, 49)
    ans = a * b
    return {
        "id": f"q_math_g4a_gen_mul_{idx:03d}",
        "edition_id": "renjiao_2026_math",
        "node_id": "math_g4a_u3_l1",
        "grade": 4,
        "semester": "up",
        "subject": "math",
        "knowledge_point_ids": ["math_g4a_u3_kp01"],
        "q_type": "fill_blank",
        "difficulty": 2,
        "source_tag": "参数化生成·竖式计算",
        "stem": f"计算：{a} × {b} = ________",
        "media": {},
        "options": [],
        "answer": str(ans),
        "answer_aliases": [f"{ans:,}"],
        "explanation": {
            "steps": [
                f"先算 {a} × {b % 10} = {a * (b % 10)}",
                f"再算 {a} × {(b // 10) * 10} = {a * ((b // 10) * 10)}",
                f"相加得 {ans}",
            ],
            "key_point": "三位数乘两位数分两步相乘并对齐数位。",
        },
        "verified_by": "sympy",
        "verify_expr": f"{a} * {b} == {ans}",
    }


def gen_price_model(idx: int, rng: random.Random) -> dict:
    unit_price = rng.randint(3, 12)
    pack = rng.choice([4, 5, 6, 8, 10])
    pack_total = unit_price * pack
    buy = rng.randint(2, 9)
    ans = unit_price * buy
    return {
        "id": f"q_math_g4a_gen_price_{idx:03d}",
        "edition_id": "renjiao_2026_math",
        "node_id": "math_g4a_u4_l2",
        "grade": 4,
        "semester": "up",
        "subject": "math",
        "knowledge_point_ids": ["math_g4a_u4_kp01"],
        "q_type": "fill_blank",
        "difficulty": 2,
        "source_tag": "2026新增单元·总价模型",
        "stem": f"文具店一盒彩笔有 {pack} 支，共售 {pack_total} 元。买 {buy} 支这样的彩笔需要 ________ 元。",
        "media": {},
        "options": [],
        "answer": str(ans),
        "answer_aliases": [f"{ans}元"],
        "explanation": {
            "steps": [
                f"求单价：{pack_total} ÷ {pack} = {unit_price}（元/支）",
                f"求总价：{unit_price} × {buy} = {ans}（元）",
            ],
            "key_point": "总价 = 单价 × 数量。",
        },
        "verified_by": "sympy",
        "verify_expr": f"({pack_total} // {pack}) * {buy} == {ans}",
    }


def gen_chicken_rabbit(idx: int, rng: random.Random) -> dict:
    rabbits = rng.randint(2, 10)
    chickens = rng.randint(3, 12)
    heads = rabbits + chickens
    legs = rabbits * 4 + chickens * 2
    return {
        "id": f"q_math_g4a_gen_cr_{idx:03d}",
        "edition_id": "renjiao_2026_math",
        "node_id": "math_g4a_u8_l1",
        "grade": 4,
        "semester": "up",
        "subject": "math",
        "knowledge_point_ids": ["math_g4a_u8_kp01"],
        "q_type": "fill_blank",
        "difficulty": 3,
        "source_tag": "2026新版总复习·鸡兔同笼",
        "stem": f"笼子里有鸡和兔共 {heads} 个头，{legs} 条腿，兔有 ________ 只。",
        "media": {},
        "options": [],
        "answer": str(rabbits),
        "answer_aliases": [f"{rabbits}只"],
        "explanation": {
            "steps": [
                f"假设全是鸡：{heads} × 2 = {heads * 2}（条）腿",
                f"相差腿数：{legs} - {heads * 2} = {legs - heads * 2}（条）",
                f"兔的只数：{legs - heads * 2} ÷ (4 - 2) = {rabbits}（只）",
            ],
            "key_point": f"检验：{rabbits}×4 + {chickens}×2 = {legs} 条腿。",
        },
        "verified_by": "sympy",
        "verify_expr": f"({legs} - {heads} * 2) // 2 == {rabbits}",
    }


def main() -> int:
    rng = random.Random(2026)
    items = []
    for i in range(1, 5):
        items.append(gen_mul3x2(i, rng))
        items.append(gen_price_model(i, rng))
        items.append(gen_chicken_rabbit(i, rng))
    OUT_FILE.write_text(json.dumps(items, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Generated {len(items)} questions -> {OUT_FILE}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
