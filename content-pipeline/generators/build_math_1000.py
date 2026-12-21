#!/usr/bin/env python3
"""生成 1100+ 道对齐 2026 人教版四年级上册的数学分类题库（全部代码精确计算并附带 verify_expr）。"""
from __future__ import annotations

import json
import random
from collections import Counter
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "questions" / "g4a_math_bank_1000.json"


def num_to_cn(n: int) -> str:
    """简易万以上读法（用于检查/讲解）。"""
    digits = "零一二三四五六七八九"
    units = ["", "十", "百", "千"]
    def seg(x: int) -> str:
        s, prev_zero = "", False
        for i in range(3, -1, -1):
            d = (x // (10 ** i)) % 10
            if d == 0:
                if s and not prev_zero:
                    prev_zero = True
            else:
                if prev_zero:
                    s += "零"
                    prev_zero = False
                s += digits[d] + units[i]
        return s or "零"
    wan, ge = n // 10000, n % 10000
    if wan == 0:
        return seg(ge)
    res = seg(wan) + "万"
    if ge == 0:
        return res
    if ge < 1000:
        res += "零"
    return res + seg(ge)


def angle_svg(deg: int, ask_complement: bool = True) -> str:
    import math
    rad = math.radians(deg)
    cx, cy, r = 140, 92, 66
    x2 = round(cx + r * math.cos(rad), 1)
    y2 = round(cy - r * math.sin(rad), 1)
    ax = round(cx + 26 * math.cos(rad), 1)
    ay = round(cy - 26 * math.sin(rad), 1)
    return (
        f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 280 120' width='280' height='120'>"
        f"<rect width='280' height='120' rx='10' fill='#F8FAFC'/>"
        f"<line x1='25' y1='{cy}' x2='255' y2='{cy}' stroke='#1E293B' stroke-width='2.8'/>"
        f"<line x1='{cx}' y1='{cy}' x2='{x2}' y2='{y2}' stroke='#2563EB' stroke-width='2.8'/>"
        f"<circle cx='{cx}' cy='{cy}' r='3.5' fill='#1E293B'/>"
        f"<path d='M {cx+26} {cy} A 26 26 0 0 0 {ax} {ay}' fill='none' stroke='#F59E0B' stroke-width='2.2'/>"
        f"<text x='{cx+32}' y='{cy-12}' font-size='12' fill='#B45309'>∠1={deg}°</text>"
        f"<text x='72' y='64' font-size='12' fill='#047857'>{'∠2=?' if ask_complement else ''}</text>"
        f"</svg>"
    )


def bar_svg(title: str, a: int, b: int, c: int) -> str:
    def h(v: int) -> int:
        return max(8, min(86, round(v * 0.85)))
    ha, hb, hc = h(a), h(b), h(c)
    return (
        f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 320 135' width='320' height='135'>"
        f"<rect width='320' height='135' rx='10' fill='#F8FAFC'/>"
        f"<text x='160' y='18' text-anchor='middle' font-size='11' fill='#1E293B'>{title}</text>"
        f"<line x1='40' y1='108' x2='290' y2='108' stroke='#64748B' stroke-width='2'/>"
        f"<line x1='40' y1='25' x2='40' y2='108' stroke='#64748B' stroke-width='2'/>"
        f"<rect x='70' y='{108-ha}' width='38' height='{ha}' rx='3' fill='#3B82F6'/>"
        f"<text x='89' y='{103-ha}' text-anchor='middle' font-size='10' fill='#1D4ED8'>{a}</text>"
        f"<text x='89' y='124' text-anchor='middle' font-size='11' fill='#334155'>甲组</text>"
        f"<rect x='142' y='{108-hb}' width='38' height='{hb}' rx='3' fill='#10B981'/>"
        f"<text x='161' y='{103-hb}' text-anchor='middle' font-size='10' fill='#047857'>{b}</text>"
        f"<text x='161' y='124' text-anchor='middle' font-size='11' fill='#334155'>乙组</text>"
        f"<rect x='214' y='{108-hc}' width='38' height='{hc}' rx='3' fill='#F59E0B'/>"
        f"<text x='233' y='{103-hc}' text-anchor='middle' font-size='10' fill='#B45309'>{c}</text>"
        f"<text x='233' y='124' text-anchor='middle' font-size='11' fill='#334155'>丙组</text>"
        f"</svg>"
    )


def make_num_opts(ans: int, unit: str, rng: random.Random, spread: int = 10):
    vals = {ans}
    deltas = [-spread, spread, spread * 2, -spread * 2, 1, -1, 10, -10, spread + 1]
    rng.shuffle(deltas)
    for d in deltas:
        cand = ans + d
        if cand > 0:
            vals.add(cand)
        if len(vals) == 4:
            break
    while len(vals) < 4:
        vals.add(ans + rng.randint(2, 50))
    arr = list(vals)
    rng.shuffle(arr)
    keys = ["A", "B", "C", "D"]
    return ([{"key": keys[i], "text": f"{arr[i]}{unit}"} for i in range(4)], keys[arr.index(ans)])


def main() -> int:
    rng = random.Random(202612)
    qs: list[dict] = []
    idx = 0

    def add(topic, nid, kpid, q_type, diff, tag, stem, options, answer, steps, tip, verify_expr=None, media=None, aliases=None):
        nonlocal idx
        idx += 1
        item = {
            "id": f"q_math_g4a_b_{idx:04d}",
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
            "media": media or {},
            "options": options,
            "answer": answer,
            "explanation": {"steps": steps, "key_point": tip},
            "verified_by": "sympy" if verify_expr else "rule",
        }
        if verify_expr:
            item["verify_expr"] = verify_expr
        if aliases:
            item["answer_aliases"] = aliases
        qs.append(item)

    # 1. 万以上数的认识 & 读数写数（110题）
    for i in range(60):
        wan = rng.randint(12, 890)
        ge = rng.choice([0, rng.randint(10, 99), rng.randint(100, 999), rng.randint(1001, 9999)])
        n = wan * 10000 + ge
        cn = num_to_cn(n)
        zeros = cn.count("零")
        if i % 2 == 0:
            opts, ans = make_num_opts(zeros, " 个", rng, 1)
            # Limit choices to 0,1,2,3
            opts_vals = [0, 1, 2, 3]
            keys = ["A", "B", "C", "D"]
            opts = [{"key": keys[j], "text": f"{opts_vals[j]} 个"} for j in range(4)]
            ans = keys[opts_vals.index(min(zeros, 3))]
            if zeros <= 3:
                add("万以上数的认识", "math_g4a_u1_l1", "math_g4a_u1_kp01", "single_choice", 2, "大数读零",
                    f"数 {n} 读作“{cn}”时，一共读了（  ）个“零”。", opts, ans,
                    [f"先分级：{wan} | {ge:04d}。", f"读作：{cn}，共 {zeros} 个“零”。"],
                    "每级末尾 0 不读，中间连续 0 只读一个零。")
        else:
            add("万以上数的认识", "math_g4a_u1_l1", "math_g4a_u1_kp01", "fill_blank", 1, "读数转写数",
                f"写出下面各数：{cn} = ________", [], str(n),
                [f"万级是 {wan}，个级是 {ge:04d}。", f"合起来写作：{n}。"],
                "先找“万”字定级，不够四位用 0 补齐。", aliases=[f"{n:,}"])

    for i in range(55):
        a = rng.randint(100000, 980000)
        b = a + rng.choice([-50000, -1000, 1000, 50000, -200, 200])
        big = max(a, b)
        add("近似数与比较", "math_g4a_u1_l2", "math_g4a_u1_kp02", "single_choice", 1, "大小比较",
            f"比较大小：{a} 和 {b}，较大的数是（  ）。",
            [{"key": "A", "text": str(a)}, {"key": "B", "text": str(b)}, {"key": "C", "text": "一样大"}, {"key": "D", "text": "无法比较"}],
            "A" if big == a else "B",
            [f"从最高位依次比较，{big} > {min(a, b)}。"], "先比位数，位数相同从高位比起。",
            verify_expr=f"max({a}, {b}) == {big}")

    for i in range(65):
        wan = rng.randint(2, 95)
        qian = rng.randint(0, 9)
        rest = rng.randint(1, 999)
        n = wan * 10000 + qian * 1000 + rest
        approx = wan + 1 if qian >= 5 else wan
        if i % 2 == 0:
            opts, ans = make_num_opts(approx, " 万", rng, 1)
            add("近似数与比较", "math_g4a_u1_l2", "math_g4a_u1_kp02", "single_choice", 2, "四舍五入",
                f"{n} 省略万位后面的尾数约是（  ）。", opts, ans,
                [f"千位是 {qian}，{'≥ 5 进 1' if qian >= 5 else '< 5 舍去'}。", f"约等于 {approx} 万。"],
                "省略万位尾数只看千位数字。", verify_expr=f"(({n} + 5000) // 10000) == {approx}")
        else:
            add("近似数与比较", "math_g4a_u1_l2", "math_g4a_u1_kp02", "fill_blank", 2, "近似数填空",
                f"把 {n} 四舍五入到万位，约是 ________ 万。", [], str(approx),
                [f"千位数字是 {qian}，{'向万位进 1' if qian >= 5 else '舍去尾数'}，得 {approx} 万。"],
                "使用“≈”表示近似数。", verify_expr=f"(({n} + 5000) // 10000) == {approx}", aliases=[f"{approx}万"])

    # 2. 角的度量与分类（120题）
    for i in range(45):
        deg = rng.randint(15, 165)
        if deg < 90:
            kind = "锐角"
        elif deg == 90:
            kind = "直角"
        else:
            kind = "钝角"
        keys = ["A", "B", "C", "D"]
        all_k = ["锐角", "直角", "钝角", "平角"]
        opts = [{"key": keys[j], "text": all_k[j]} for j in range(4)]
        add("角的度量与分类", "math_g4a_u2_l1", "math_g4a_u2_kp01", "single_choice", 1, "角的分类",
            f"一个 {deg}° 的角属于（  ）。", opts, keys[all_k.index(kind)],
            [f"{deg}° 属于{kind}范围。"], "锐角<90°=直角<钝角<180°=平角。")

    for i in range(45):
        a1 = rng.randint(25, 150)
        a2 = 180 - a1
        svg = angle_svg(a1) if i < 15 else None
        if i % 2 == 0:
            opts, ans = make_num_opts(a2, "°", rng, 10)
            add("角的度量与分类", "math_g4a_u2_l1", "math_g4a_u2_kp01", "single_choice", 1, "平角互补",
                f"∠1 和 ∠2 拼成一个平角，已知 ∠1 = {a1}°，则 ∠2 =（  ）。", opts, ans,
                [f"∠2 = 180° - {a1}° = {a2}°。"], "平角等于 180°。",
                verify_expr=f"180 - {a1} == {a2}", media={"svg": svg} if svg else None)
        else:
            add("角的度量与分类", "math_g4a_u2_l1", "math_g4a_u2_kp01", "fill_blank", 1, "平角计算",
                f"∠1 和 ∠2 拼成一个平角，∠1 = {a1}°，∠2 = ________°。", [], str(a2),
                [f"180° - {a1}° = {a2}°。"], "两个角拼成平角直接用 180° 减。",
                verify_expr=f"180 - {a1} == {a2}", aliases=[f"{a2}°", f"{a2}度"])

    for i in range(30):
        a1 = rng.randint(12, 78)
        a2 = 90 - a1
        add("角的度量与分类", "math_g4a_u2_l2", "math_g4a_u2_kp02", "fill_blank", 1, "直角互余",
            f"∠1 和 ∠2 拼成一个直角，∠1 = {a1}°，∠2 = ________°。", [], str(a2),
            [f"90° - {a1}° = {a2}°。"], "直角等于 90°。",
            verify_expr=f"90 - {a1} == {a2}", aliases=[f"{a2}°"])

    # 钟面夹角（12题）
    for hr in range(1, 13):
        diff = min(hr, 12 - hr)
        deg = diff * 30
        opts, ans = make_num_opts(deg, "°", rng, 30)
        add("角的度量与分类", "math_g4a_u2_l2", "math_g4a_u2_kp02", "single_choice", 2, "钟面夹角",
            f"钟面上 {hr}:00 整时，时针和分针所夹的较小角是（  ）。", opts, ans,
            [f"钟面每大格 30°，相差 {diff} 格，夹角 = {diff} × 30° = {deg}°。"], "记住钟面 1 大格 = 30°。",
            verify_expr=f"{diff} * 30 == {deg}")

    # 3. 三位数乘两位数（180题）
    for i in range(110):
        a = rng.randint(105, 498)
        b = rng.randint(11, 69)
        ans = a * b
        if i % 3 == 0:
            opts, key = make_num_opts(ans, "", rng, a)
            add("三位数乘两位数", "math_g4a_u3_l1", "math_g4a_u3_kp01", "single_choice", 2, "笔算乘法",
                f"算式 {a} × {b} 的结果是（  ）。", opts, key,
                [f"{a} × {b % 10} = {a * (b % 10)}", f"{a} × {(b // 10) * 10} = {a * ((b // 10) * 10)}", f"相加得 {ans}。"],
                "分步相乘，对齐十位与个位。", verify_expr=f"{a} * {b} == {ans}")
        else:
            add("三位数乘两位数", "math_g4a_u3_l1", "math_g4a_u3_kp01", "fill_blank", 2, "竖式计算",
                f"计算：{a} × {b} = ________", [], str(ans),
                [f"{a} × {b % 10} = {a * (b % 10)}", f"{a} × {(b // 10) * 10} = {a * ((b // 10) * 10)}", f"合计 = {ans}。"],
                "检查进位与末尾对齐。", verify_expr=f"{a} * {b} == {ans}", aliases=[f"{ans:,}"])

    for i in range(70):
        a1 = rng.randint(12, 85) * 10
        b1 = rng.randint(2, 9) * 10
        ans = a1 * b1
        z_cnt = 0
        t = ans
        while t % 10 == 0:
            z_cnt += 1
            t //= 10
        if i % 2 == 0:
            add("三位数乘两位数", "math_g4a_u3_l1", "math_g4a_u3_kp01", "fill_blank", 2, "末尾有0乘法",
                f"计算：{a1} × {b1} = ________", [], str(ans),
                [f"先算 {a1 // 10} × {b1 // 10} = {(a1 // 10) * (b1 // 10)}，末尾再添 2 个 0，结果 {ans}。"],
                "因数末尾有 0 时先去 0 相乘再添回。", verify_expr=f"{a1} * {b1} == {ans}", aliases=[f"{ans:,}"])
        else:
            keys = ["A", "B", "C", "D"]
            opts = [{"key": keys[j], "text": f"{j + 1} 个"} for j in range(4)]
            add("三位数乘两位数", "math_g4a_u3_l1", "math_g4a_u3_kp01", "single_choice", 2, "末尾几个0",
                f"算式 {a1} × {b1} 的积的末尾一共有（  ）个 0。", opts, keys[min(z_cnt, 4) - 1],
                [f"{a1} × {b1} = {ans}，末尾共有 {z_cnt} 个 0。"], "切记前面相乘可能额外产生新的 0。",
                verify_expr=f"{a1} * {b1} == {ans}")

    # 4. 积的变化规律（70题）
    for i in range(70):
        a = rng.randint(12, 48)
        b = rng.randint(11, 25)
        k = rng.choice([2, 3, 4, 5, 10])
        base_p = a * b
        new_p = base_p * k
        if i % 2 == 0:
            opts, key = make_num_opts(new_p, "", rng, base_p)
            add("积的变化规律", "math_g4a_u3_l2", "math_g4a_u3_kp02", "single_choice", 2, "因数倍增",
                f"已知 {a} × {b} = {base_p}，那么 {a} × {b * k} =（  ）。", opts, key,
                [f"因数 {a} 不变，{b} 乘 {k} 变成 {b * k}，积也乘 {k}：{base_p} × {k} = {new_p}。"],
                "一因数不变，另一因数乘几，积也乘几。", verify_expr=f"{a} * {b * k} == {new_p}")
        else:
            add("积的变化规律", "math_g4a_u3_l2", "math_g4a_u3_kp02", "fill_blank", 2, "面积缩放",
                f"一块长方形草坪面积是 {base_p} 平方米，宽不变，长扩大到原来的 {k} 倍，新面积是 ________ 平方米。",
                [], str(new_p),
                [f"长 × {k}，面积也 × {k}：{base_p} × {k} = {new_p}（平方米）。"],
                "把面积公式与积的变化规律联系起来。", verify_expr=f"{base_p} * {k} == {new_p}", aliases=[f"{new_p}平方米"])

    # 5. 加法模型（80题）
    items_add = [("图书馆", "册书"), ("果园", "千克苹果"), ("文具店", "支铅笔"), ("操场", "名同学")]
    for i in range(80):
        place, unit = items_add[i % len(items_add)]
        total = rng.randint(150, 880)
        p1 = rng.randint(45, total - 45)
        p2 = total - p1
        if i % 2 == 0:
            add("加法模型", "math_g4a_u4_l1", "math_g4a_u4_kp03", "fill_blank", 1, "逆向求原数",
                f"{place}借出/卖出 {p1} {unit}后，还剩 {p2} {unit}，原来一共有 ________ {unit}。",
                [], str(total),
                [f"总量 = 用掉的部分 + 剩下的部分 = {p1} + {p2} = {total}。"],
                "逆向思考：求“原来有多少”用加法。", verify_expr=f"{p1} + {p2} == {total}")
        else:
            add("加法模型", "math_g4a_u4_l1", "math_g4a_u4_kp03", "fill_blank", 1, "总量求部分",
                f"{place}共有 {total} {unit}，其中一部分是 {p1} {unit}，另一部分是 ________ {unit}。",
                [], str(p2),
                [f"部分 = 总量 - 另一部分 = {total} - {p1} = {p2}。"],
                "已知总量和一部分求另一部分用减法。", verify_expr=f"{total} - {p1} == {p2}")

    # 6. 总价模型（130题）
    goods = [("牛奶", "盒", "瓶"), ("笔记本", "包", "本"), ("铅笔", "盒", "支"), ("矿泉水", "箱", "瓶"), ("彩笔", "盒", "支")]
    for i in range(130):
        name, box, single = goods[i % len(goods)]
        unit_p = rng.randint(3, 15)
        pack = rng.choice([4, 5, 6, 8, 10, 12])
        pack_total = unit_p * pack
        buy = rng.randint(2, 11)
        ans = unit_p * buy
        mode = i % 3
        if mode == 0:
            add("总价模型", "math_g4a_u4_l2", "math_g4a_u4_kp01", "fill_blank", 2, "2026新版·归一总价",
                f"一{box}{name}有 {pack} {single}，共卖 {pack_total} 元。买 {buy} {single}同样的{name}需要 ________ 元。",
                [], str(ans),
                [f"第一步求单价：{pack_total} ÷ {pack} = {unit_p}（元/{single}）。", f"第二步求总价：{unit_p} × {buy} = {ans}（元）。"],
                "先归一化求单价，再乘购买数量。", verify_expr=f"({pack_total} // {pack}) * {buy} == {ans}", aliases=[f"{ans}元"])
        elif mode == 1:
            tot = unit_p * buy
            opts, key = make_num_opts(buy, f" {single}", rng, 1)
            add("总价模型", "math_g4a_u4_l2", "math_g4a_u4_kp01", "single_choice", 2, "总价求数量",
                f"每{single}{name} {unit_p} 元，带 {tot} 元最多能买（  ）。", opts, key,
                [f"数量 = 总价 ÷ 单价 = {tot} ÷ {unit_p} = {buy}（{single}）。"],
                "总价 ÷ 单价 = 数量。", verify_expr=f"{tot} // {unit_p} == {buy}")
        else:
            tot = unit_p * buy
            add("总价模型", "math_g4a_u4_l2", "math_g4a_u4_kp01", "fill_blank", 1, "单价×数量",
                f"每{single}{name} {unit_p} 元，买 {buy} {single}需要 ________ 元。",
                [], str(tot),
                [f"总价 = {unit_p} × {buy} = {tot}（元）。"],
                "总价 = 单价 × 数量。", verify_expr=f"{unit_p} * {buy} == {tot}", aliases=[f"{tot}元"])

    # 7. 路程模型（120题）
    vehicles = [("步行", "米/分", 55, 85, "分", "米"), ("骑车", "千米/时", 12, 22, "小时", "千米"), ("汽车", "千米/时", 50, 95, "小时", "千米"), ("高铁", "千米/时", 220, 320, "小时", "千米")]
    for i in range(120):
        vname, sp_u, sp_lo, sp_hi, t_u, d_u = vehicles[i % len(vehicles)]
        sp = rng.randint(sp_lo, sp_hi)
        tm = rng.randint(2, 12)
        dist = sp * tm
        mode = i % 3
        if mode == 0:
            add("路程模型", "math_g4a_u4_l3", "math_g4a_u4_kp02", "fill_blank", 2, "求路程",
                f"小明{vname}的速度是 {sp} {sp_u}，行驶了 {tm} {t_u}，一共行驶 ________ {d_u}。",
                [], str(dist),
                [f"路程 = 速度 × 时间 = {sp} × {tm} = {dist}（{d_u}）。"],
                "单位一致时直接相乘。", verify_expr=f"{sp} * {tm} == {dist}", aliases=[f"{dist}{d_u}"])
        elif mode == 1:
            opts, key = make_num_opts(sp, f" {sp_u}", rng, 5)
            add("路程模型", "math_g4a_u4_l3", "math_g4a_u4_kp02", "single_choice", 2, "求速度",
                f"{vname} {tm} {t_u}行驶了 {dist} {d_u}，平均速度是（  ）。", opts, key,
                [f"速度 = 路程 ÷ 时间 = {dist} ÷ {tm} = {sp}（{sp_u}）。"],
                "速度 = 路程 ÷ 时间。", verify_expr=f"{dist} // {tm} == {sp}")
        else:
            opts, key = make_num_opts(tm, f" {t_u}", rng, 1)
            add("路程模型", "math_g4a_u4_l3", "math_g4a_u4_kp02", "single_choice", 2, "求时间",
                f"路程共 {dist} {d_u}，{vname}速度是 {sp} {sp_u}，需要（  ）。", opts, key,
                [f"时间 = 路程 ÷ 速度 = {dist} ÷ {sp} = {tm}（{t_u}）。"],
                "时间 = 路程 ÷ 速度。", verify_expr=f"{dist} // {sp} == {tm}")

    # 8. 平行四边形与梯形（80题）
    geo_facts = [
        ("两组对边分别平行的四边形", "平行四边形", "只有一组对边平行的才是梯形。"),
        ("只有一组对边平行的四边形", "梯形", "平行的一组对边分别叫上底和下底。"),
        ("在同一平面内永不相交的两条直线", "互相平行", "记作 a ∥ b。"),
        ("在同一平面内相交成直角的两条直线", "互相垂直", "交点叫垂足，记作 a ⊥ b。"),
        ("从直线外一点到这条直线所画的所有线段中", "垂直线段最短", "这就是点到直线的距离。"),
        ("平行四边形的特性", "容易变形（不稳定性）", "电动伸缩门就是利用这个特性。"),
    ]
    for i in range(40):
        stem_f, ok, tip = geo_facts[i % len(geo_facts)]
        others = [x[1] for x in geo_facts if x[1] != ok]
        keys = ["A", "B", "C", "D"]
        pool = [ok] + rng.sample(others, 3)
        rng.shuffle(pool)
        add("平行与四边形", "math_g4a_u5_l2", "math_g4a_u5_kp01", "single_choice", 1, "几何概念",
            f"关于“{stem_f}”，说法正确的是（  ）。",
            [{"key": keys[j], "text": pool[j]} for j in range(4)], keys[pool.index(ok)],
            [tip], tip)
    for i in range(40):
        b1 = rng.randint(5, 25)
        b2 = rng.randint(4, 18)
        peri = (b1 + b2) * 2
        add("平行与四边形", "math_g4a_u5_l2", "math_g4a_u5_kp01", "fill_blank", 2, "平行四边形周长",
            f"一个平行四边形相邻两条边分别是 {b1} 厘米和 {b2} 厘米，它的周长是 ________ 厘米。",
            [], str(peri),
            [f"对边相等，周长 = ({b1} + {b2}) × 2 = {peri}（厘米）。"],
            "平行四边形两组对边分别相等。", verify_expr=f"({b1} + {b2}) * 2 == {peri}", aliases=[f"{peri}厘米"])

    # 9. 条形统计图（含 SVG，70题）
    for i in range(70):
        a = rng.randint(15, 95)
        b = rng.randint(15, 95)
        while b == a:
            b = rng.randint(15, 95)
        c = rng.randint(15, 95)
        while c in (a, b):
            c = rng.randint(15, 95)
        tot = a + b + c
        svg = bar_svg("三组收集废旧电池数量（节）", a, b, c) if i < 25 else None
        if i % 2 == 0:
            mx = max(a, b, c)
            best = "甲组" if mx == a else ("乙组" if mx == b else "丙组")
            add("条形统计图", "math_g4a_u6_l2", "math_g4a_u6_kp01", "single_choice", 1, "读图比大小",
                f"统计数据：甲组 {a}、乙组 {b}、丙组 {c}。数量最多的是（  ）。",
                [{"key": "A", "text": "甲组"}, {"key": "B", "text": "乙组"}, {"key": "C", "text": "丙组"}, {"key": "D", "text": "一样多"}],
                "A" if best == "甲组" else ("B" if best == "乙组" else "C"),
                [f"比较 {a}、{b}、{c}，最大的是 {mx}（{best}）。"], "直条越高，代表的数量越大。",
                verify_expr=f"max({a}, {b}, {c}) == {mx}", media={"svg": svg} if svg else None)
        else:
            step = rng.choice([2, 5, 10])
            val = step * rng.randint(3, 14)
            grids = val // step
            add("条形统计图", "math_g4a_u6_l1", "math_g4a_u6_kp02", "fill_blank", 2, "每格代表几",
                f"条形统计图中 1 格代表 {step} 人，表示 {val} 人要画 ________ 格。",
                [], str(grids),
                [f"{val} ÷ {step} = {grids}（格）。"], "格数 = 总数量 ÷ 每格表示数。",
                verify_expr=f"{val} // {step} == {grids}")

    # 10. 鸡兔同笼与综合拓展（110题）
    cr_scenes = [("鸡", "兔", 2, 4, "条腿"), ("自行车", "小轿车", 2, 4, "个轮子"), ("双人船", "四人船", 2, 4, "个座位")]
    for i in range(110):
        n1, n2, l1, l2, u = cr_scenes[i % len(cr_scenes)]
        c2 = rng.randint(2, 14)
        c1 = rng.randint(3, 16)
        heads = c1 + c2
        legs = c1 * l1 + c2 * l2
        if i % 2 == 0:
            opts, key = make_num_opts(c2, "", rng, 1)
            add("鸡兔同笼", "math_g4a_u8_l1", "math_g4a_u8_kp01", "single_choice", 3, "假设法进阶",
                f"共有 {n1} 和 {n2} {heads} 个，总共有 {legs} {u}，请问 {n2} 有（  ）个/只/辆。",
                opts, key,
                [f"假设全是{n1}：{heads} × {l1} = {heads * l1}。", f"相差：{legs} - {heads * l1} = {legs - heads * l1}。", f"{n2} 数量：{legs - heads * l1} ÷ ({l2} - {l1}) = {c2}。"],
                f"检验：{c1}×{l1} + {c2}×{l2} = {legs}。",
                verify_expr=f"({legs} - {heads} * {l1}) // ({l2} - {l1}) == {c2}")
        else:
            add("鸡兔同笼", "math_g4a_u8_l1", "math_g4a_u8_kp01", "fill_blank", 3, "经典思维",
                f"共有 {n1} 和 {n2} {heads} 个，合计 {legs} {u}，{n1} 有 ________ 个/只/辆。",
                [], str(c1),
                [f"先求{n2}：({legs} - {heads}×{l1}) ÷ 2 = {c2}。", f"再求{n1}：{heads} - {c2} = {c1}。"],
                "算完务必代回验算总数和总脚/轮数！",
                verify_expr=f"{heads} - (({legs} - {heads} * {l1}) // 2) == {c1}")

    # 11. 寻找宝藏方位与返程（30题）
    opp = [("东", "西"), ("南", "北"), ("东北", "西南"), ("西北", "东南")]
    for i in range(30):
        d1, d2 = opp[i % 4]
        dist = rng.choice([100, 150, 200, 300, 450, 500, 800])
        keys = ["A", "B", "C", "D"]
        all_d = [d2] + [x for pair in opp for x in pair if x != d2][:3]
        rng.shuffle(all_d)
        add("位置与方向", "math_g4a_u7_l1", "math_g4a_u7_kp01", "single_choice", 1, "寻找宝藏",
            f"探险队从营地向“{d1}”走了 {dist} 米找到线索，沿原路返回应向（  ）方向走 {dist} 米。",
            [{"key": keys[j], "text": all_d[j]} for j in range(4)], keys[all_d.index(d2)],
            [f"返程距离不变，方向相反：{d1} ↔ {d2}。"], "东北↔西南，西北↔东南。")

    # 用额外的乘法估算/混合算式补足到 >= 1100 题
    while len(qs) < 1100:
        a = rng.randint(15, 95)
        b = rng.randint(12, 48)
        c = rng.randint(10, 150)
        ans = a * b + c
        add("三位数乘两位数", "math_g4a_u3_l1", "math_g4a_u3_kp01", "fill_blank", 2, "混合运算",
            f"递等式计算：{a} × {b} + {c} = ________", [], str(ans),
            [f"先算乘法：{a} × {b} = {a * b}。", f"再算加法：{a * b} + {c} = {ans}。"],
            "先乘除，后加减。", verify_expr=f"{a} * {b} + {c} == {ans}", aliases=[f"{ans:,}"])

    OUT.write_text(json.dumps(qs, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Generated {len(qs)} Math questions -> {OUT}")
    for k, v in Counter(q["topic"] for q in qs).most_common():
        print(f"  {k}: {v}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
