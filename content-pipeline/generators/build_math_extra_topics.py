#!/usr/bin/env python3
"""生成：120 道「多位数简便运算」+ 30 道「亿以上数的认识」（全部带 SymPy 验算表达式与详尽考点/方法解析）。"""
from __future__ import annotations

import json
import random
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "questions" / "g4a_math_fast_calc.json"


def make_opts(ans: int, rng: random.Random, spread: int = 100):
    vals = {ans}
    deltas = [-spread, spread, 10, -10, 100, -100, 20, -20, 1, -1]
    rng.shuffle(deltas)
    for d in deltas:
        cand = ans + d
        if cand > 0:
            vals.add(cand)
        if len(vals) == 4:
            break
    while len(vals) < 4:
        vals.add(ans + rng.randint(2, 150))
    arr = list(vals)
    rng.shuffle(arr)
    keys = ["A", "B", "C", "D"]
    return ([{"key": keys[i], "text": str(arr[i])} for i in range(4)], keys[arr.index(ans)])


def main() -> int:
    rng = random.Random(20261223)
    qs: list[dict] = []
    idx = 0

    def add(topic, nid, kpid, q_type, diff, tag, stem, options, answer, exam_point, method, steps, tip, verify_expr=None, aliases=None):
        nonlocal idx
        idx += 1
        item = {
            "id": f"q_math_g4a_fc_{idx:04d}",
            "edition_id": "renjiao_2026_math",
            "node_id": nid,
            "grade": 4,
            "semester": "up",
            "subject": "math",
            "topic": topic,
            "knowledge_point_ids": [kpid],
            "q_type": q_type,
            "difficulty": diff,
            "source_tag": tag,
            "stem": stem,
            "media": {},
            "options": options,
            "answer": answer,
            "explanation": {
                "exam_point": exam_point,
                "method": method,
                "steps": steps,
                "key_point": tip,
            },
            "verified_by": "sympy" if verify_expr else "rule",
        }
        if verify_expr:
            item["verify_expr"] = verify_expr
        if aliases:
            item["answer_aliases"] = aliases
        qs.append(item)

    # 1. 加法凑整交换/结合（25 题）
    for i in range(25):
        base = rng.choice([100, 200, 300, 400])
        a1 = rng.randint(18, base - 18)
        a2 = base - a1
        mid = rng.randint(125, 689)
        ans = a1 + mid + a2
        stem = f"用简便方法计算：{a1} + {mid} + {a2} = ________"
        steps = [
            f"观察发现 {a1} 和 {a2} 凑成整百数：{a1} + {a2} = {base}。",
            f"运用加法交换律和结合律：({a1} + {a2}) + {mid} = {base} + {mid}。",
            f"口算得出最终结果：{ans}。",
        ]
        if i % 3 == 0:
            opts, key = make_opts(ans, rng, 100)
            add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "single_choice", 1, "加法凑整",
                f"算式 {a1} + {mid} + {a2} 巧算的结果是（  ）。", opts, key,
                "加法交换律与结合律（凑整百）", "先找末位/末两位相加得整百的两个数，交换位置先算。", steps,
                "加数交换位置、改变括号，和不变。", f"{a1} + {mid} + {a2} == {ans}")
        else:
            add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "fill_blank", 1, "加法凑整",
                stem, [], str(ans),
                "加法交换律与结合律（凑整百）", "先找相加得整百的两个“好朋友数”先结合。", steps,
                "养成先看数字特点再动笔的习惯。", f"{a1} + {mid} + {a2} == {ans}", [f"{ans:,}"])

    # 2. 连减凑整（20 题）
    for i in range(20):
        sub_sum = rng.choice([100, 200, 300])
        b = rng.randint(23, sub_sum - 23)
        c = sub_sum - b
        a = sub_sum + rng.randint(145, 590)
        ans = a - b - c
        steps = [
            f"观察两个减数：{b} + {c} = {sub_sum}（凑成整百数）。",
            f"运用减法性质：a − b − c = a − (b + c)，改写为 {a} − ({b} + {c})。",
            f"计算：{a} − {sub_sum} = {ans}。",
        ]
        add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "fill_blank", 2, "连减性质",
            f"用简便方法计算：{a} − {b} − {c} = ________", [], str(ans),
            "减法的性质（连减凑整）", "两个减数之和是整百数时，先加起来再一次减去。", steps,
            "切记：添括号时两个减号中间必须变成“+”号！", f"{a} - {b} - {c} == {ans}", [f"{ans:,}"])

    # 3. 乘法凑整拆数：25×4 / 125×8（25 题）
    for i in range(25):
        if i % 2 == 0:
            k = rng.choice([3, 5, 6, 7, 9, 11, 12, 13, 15])
            m = 4 * k
            ans = 25 * m
            steps = [
                f"看到 25 先找“好朋友” 4，把 {m} 拆成 4 × {k}。",
                f"运用乘法结合律：(25 × 4) × {k} = 100 × {k}。",
                f"口算得 {ans}。",
            ]
            expr = f"25 * {m} == {ans}"
            stem = f"简便计算：25 × {m} = ________"
            tip = "牢记 25 × 4 = 100；这是乘法拆数（用 × 连接，不是 +）！"
        else:
            k = rng.choice([2, 3, 4, 5, 6, 7, 9, 11])
            m = 8 * k
            ans = 125 * m
            steps = [
                f"看到 125 先找“好朋友” 8，把 {m} 拆成 8 × {k}。",
                f"运用乘法结合律：(125 × 8) × {k} = 1000 × {k}。",
                f"口算得 {ans}。",
            ]
            expr = f"125 * {m} == {ans}"
            stem = f"简便计算：125 × {m} = ________"
            tip = "牢记 125 × 8 = 1000；如 125 × 32 = (125 × 8) × 4。"
        add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "fill_blank", 2, "乘法拆数凑整",
            stem, [], str(ans),
            "乘法结合律（25×4 与 125×8 凑整）", "把另一个因数拆成 4×几 或 8×几，先凑整百/整千。", steps, tip, expr, [f"{ans:,}"])

    # 4. 乘法分配律正用：接近整百 101 / 99（25 题）
    for i in range(25):
        a = rng.randint(18, 96)
        if i % 2 == 0:
            near = rng.choice([101, 102, 201])
            diff = near - 100 if near < 200 else near - 200
            base = 100 if near < 200 else 200
            ans = a * near
            steps = [
                f"把接近整百的 {near} 拆成 ({base} + {diff})。",
                f"正用乘法分配律：{a} × {base} + {a} × {diff} = {a * base} + {a * diff}。",
                f"相加得 {ans}。",
            ]
            stem_calc = f"{a} × {near}"
            expr = f"{a} * {near} == {ans}"
        else:
            near = rng.choice([99, 98, 199])
            base = 100 if near < 150 else 200
            diff = base - near
            ans = a * near
            steps = [
                f"把接近整百的 {near} 拆成 ({base} − {diff})。",
                f"正用乘法分配律：{a} × {base} − {a} × {diff} = {a * base} − {a * diff}。",
                f"相减得 {ans}。",
            ]
            stem_calc = f"{a} × {near}"
            expr = f"{a} * {near} == {ans}"
        if i % 3 == 0:
            opts, key = make_opts(ans, rng, a)
            add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "single_choice", 2, "分配律正用",
                f"用简便方法计算 {stem_calc} 的结果是（  ）。", opts, key,
                "乘法分配律正用（拆成整百±几）", "把 99/101 写成 100±1，分别与另一个因数相乘后再加减。", steps,
                "切记：拆开后括号外面的数要“雨露均沾”乘遍每一项！", expr)
        else:
            add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "fill_blank", 2, "分配律正用",
                f"简便计算：{stem_calc} = ________", [], str(ans),
                "乘法分配律正用（拆成整百±几）", "将接近整百的因数改写为 (整百±差)，再展开分别相乘。", steps,
                "例如 48×101 = 48×100 + 48，千万别漏加 48！", expr, [f"{ans:,}"])

    # 5. 乘法分配律逆用：提相同因数（25 题）
    for i in range(25):
        a = rng.randint(17, 94)
        if i % 3 == 0:
            # a × 99 + a
            ans = a * 100
            steps = [
                f"把单独的 {a} 看作 {a} × 1，找出相同因数 {a}。",
                f"逆用乘法分配律：{a} × (99 + 1) = {a} × 100。",
                f"口算得出 {ans}。",
            ]
            add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "fill_blank", 3, "分配律逆用·补1",
                f"简便计算：{a} × 99 + {a} = ________", [], str(ans),
                "乘法分配律逆用（隐含 ×1）", "遇到 a×99+a 时把单独的 a 写成 a×1，再提取相同因数 a。", steps,
                "最常见易错点：忘了 +1，误算成 99×a！", f"{a} * 99 + {a} == {ans}", [f"{ans:,}"])
        else:
            b = rng.randint(23, 77)
            c = 100 - b
            ans = a * (b + c)
            steps = [
                f"观察两个乘法算式都有相同因数 {a}。",
                f"逆用乘法分配律提取 {a}：{a} × ({b} + {c}) = {a} × 100。",
                f"口算得出 {ans}。",
            ]
            add("多位数简便运算", "math_g4a_u3_l3", "math_g4a_u3_kp03", "fill_blank", 2, "分配律逆用",
                f"简便计算：{a} × {b} + {a} × {c} = ________", [], str(ans),
                "乘法分配律逆用（提公因数）", "找出前后共有的因数提到括号外，剩下两数凑整相加。", steps,
                "公式：a×b + a×c = a×(b + c)。", f"{a} * {b} + {a} * {c} == {ans}", [f"{ans:,}"])

    # 6. 补齐「亿以上数的认识」课时 30 题（node_id = math_g4a_u1_l3）
    for i in range(30):
        yi = rng.randint(2, 89)
        if i % 3 == 0:
            wan = rng.choice([0, rng.randint(10, 99)])
            q_yi = rng.randint(0, 9)
            n = yi * 100_000_000 + q_yi * 10_000_000 + wan * 10_000
            approx = yi + 1 if q_yi >= 5 else yi
            opts, key = make_opts(approx, rng, 1)
            for j, o in enumerate(opts):
                o["text"] = f"{o['text']} 亿"
            add("万以上数的认识", "math_g4a_u1_l3", "math_g4a_u1_kp03", "single_choice", 2, "省略亿位近似",
                f"把 {n} 省略亿位后面的尾数，约是（  ）。", opts, key,
                "亿以上数的四舍五入（求近似数）", "省略亿位尾数只看千万位数字：≥5 进 1，<5 舍去。",
                [
                    f"先分级找出亿位：{yi} 亿，千万位数字是 {q_yi}。",
                    f"因为 {q_yi} {'≥ 5，向亿位进 1' if q_yi >= 5 else '< 5，直接舍去尾数'}。",
                    f"约等于 {approx} 亿。",
                ],
                "省略哪一位后面的尾数，就只看它右边紧挨着的那一位！",
                f"(({n} + 50000000) // 100000000) == {approx}")
        elif i % 3 == 1:
            ans = yi * 10
            add("万以上数的认识", "math_g4a_u1_l3", "math_g4a_u1_kp03", "fill_blank", 1, "十进制换算",
                f"{yi} 亿里面有 ________ 个一千万。", [], str(ans),
                "十进制计数法与相邻计数单位进率", "一亿 = 10 个一千万，用亿数直接乘 10。",
                [
                    "相邻两个计数单位之间的进率都是 10，即 1 亿 = 10 个一千万。",
                    f"所以 {yi} 亿 = {yi} × 10 = {ans}（个）一千万。",
                ],
                "数清亿和千万之间隔几级：亿→千万是 1 级，进率为 10。",
                f"{yi} * 10 == {ans}")
        else:
            ans = yi * 100_000_000
            add("万以上数的认识", "math_g4a_u1_l3", "math_g4a_u1_kp03", "fill_blank", 1, "整亿改写",
                f"把 {ans} 改写成用“亿”作单位的数是 ________ 亿。", [], str(yi),
                "整亿数的改写", "去掉末尾 8 个 0（个级 4 个 + 万级 4 个），添上“亿”字。",
                [
                    f"从右向左每 4 位分一级：{yi} | 0000 | 0000。",
                    f"去掉个级和万级共 8 个 0，改写为 {yi} 亿（用“=”号连接）。",
                ],
                "改写不改变数的大小用“=”，近似数改变大小用“≈”。",
                f"{ans} // 100000000 == {yi}")

    OUT.write_text(json.dumps(qs, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Generated {len(qs)} questions -> {OUT} (120 fast_calc + 30 u1_l3)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
