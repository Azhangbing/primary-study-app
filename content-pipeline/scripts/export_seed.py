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
    exp["vertical"] = format_vertical_mul(a, b)
    item["explanation"] = exp


# 各学科专题对应的权威「考点」与「解题方法」映射
_EXAM_METHOD_MAP: dict[tuple[str, str], tuple[str, str]] = {
    # 语文
    ("chinese", "字音字形"): ("字音字形辨析", "读准声韵调与平翘舌，结合词语意思区分形近字偏旁。"),
    ("chinese", "多音字与词义"): ("多音字与词语理解", "“据义定音”——先看该字在词语中的意思，再判断读音或词义。"),
    ("chinese", "古诗文与名句"): ("古诗文背诵与主旨理解", "先准确默写或定位关键词释义，再结合创作背景体会情感与哲理。"),
    ("chinese", "课文理解与阅读"): ("课内阅读与信息提取", "回到课文对应段落找关键句，抓住起因、经过、结果或人物描写。"),
    ("chinese", "修辞手法"): ("常用修辞识别与赏析", "找标志词：像/犹如→比喻；人的动作神态→拟人；夸大→夸张；三句以上同结构→排比。"),
    ("chinese", "病句与语法"): ("常见病句修改与语法判断", "先读通顺找“搭配不当/成分残缺/前后矛盾/重复啰唆”，做最小改动。"),
    ("chinese", "说明方法与习作"): ("说明方法与写作技巧", "有数字→列数字；作对比→作比较；像……→打比方；例如→举例子。"),
    # 数学
    ("math", "万以上数的认识"): ("数位顺序与大数分级读写", "从右起每 4 位画分级线，先读高位再读低位，注意每级末尾 0 不读。"),
    ("math", "近似数与比较"): ("大数比较与四舍五入", "比大小先看位数再看高位；省略尾数只看右边紧挨的那一位（≥5进1，<5舍去）。"),
    ("math", "角的度量与分类"): ("角的特征与角度计算", "牢记 90°直角 / 180°平角 / 360°周角，拼角与补角直接用加减计算。"),
    ("math", "三位数乘两位数"): ("多位数笔算乘法算理", "按竖式先算个位再算十位（末位对齐十位），末尾有 0 先去 0 再补齐。"),
    ("math", "多位数简便运算"): ("运算律与凑整巧算", "先找 25×4、125×8、整百或相同因数，再选择交换、结合、拆数或分配律。"),
    ("math", "积的变化规律"): ("积随因数缩放规律", "一个因数不变，另一个因数乘或除以几（0除外），积也随之乘或除以几。"),
    ("math", "加法模型"): ("总量与部分数量关系", "先画线段图确定标准量：求总量用加法，求部分或相差量用减法。"),
    ("math", "总价模型"): ("单价×数量=总价模型", "先分清已知哪两个量，再套用：总价=单价×数量、单价=总价÷数量。"),
    ("math", "路程模型"): ("速度×时间=路程模型", "先统一速度与时间单位，再套用：路程=速度×时间、时间=路程÷速度。"),
    ("math", "平行与四边形"): ("垂直平行与四边形特征", "抓关键词“同一平面内”“两组对边平行”“只有一组对边平行”快速判断。"),
    ("math", "条形统计图"): ("统计图数据读取与对比", "先看图例与纵轴 1 格代表多少单位，再读出准确数值做加减比较。"),
    ("math", "位置与方向"): ("方向角度与距离定位", "明确观测点，记住方向相对性（东↔西、南↔北，角度与距离不变）。"),
    ("math", "鸡兔同笼"): ("假设法解经典应用题", "假设全是鸡→脚差÷(4−2)得兔数；最后用总头数减兔数并代回检验。"),
    # 英语
    ("english", "核心词汇与拼写"): ("PEP 四上核心词汇识记", "结合音标、自然拼读与词义场景成组记忆，注意动词/形容词词性。"),
    ("english", "冠词 a/an"): ("不定冠词 a / an 辨析", "看单词开头的【发音音素】（而非首字母）：元音音素用 an，辅音用 a。"),
    ("english", "一般现在时"): ("一般现在时动词形态", "先看主语：he/she/it/单数用三单；I/we/you/they/复数及 doesn't 后用原形。"),
    ("english", "现在进行时"): ("现在进行时 be + doing", "抓住标志词 Look!/Listen!/now，先配准 am/is/are，再检查 -ing 变形。"),
    ("english", "There be 句型"): ("There be 句型与就近原则", "看紧跟在 be 后的名词：单数/不可数用 is，复数用 are，绝不用 have。"),
    ("english", "be动词与 is/has"): ("描述人物外貌 is 与 has", "高矮胖瘦性格等形容词前用 is；头发五官衣着等“拥有”特征用 has。"),
    ("english", "物主代词与单复数"): ("物主代词与衣物单复数", "“有名则形，无名则名”：空格后有名词用 my/your…，无名词用 mine/yours…；is this配单数，are these配复数。"),
    ("english", "情景交际与阅读"): ("情景问答与微阅读定位", "先抓疑问词（What/How/Whose/Which）和代词性别/单复数，阅读题回原文找证据句。"),
}


def enrich_explanation(item: dict) -> None:
    exp = item.get("explanation")
    if not isinstance(exp, dict):
        exp = {}
    subj = item.get("subject", "")
    topic = item.get("topic", "综合")
    default_exam, default_method = _EXAM_METHOD_MAP.get(
        (subj, topic),
        (topic, "审清题干关键词，结合本课核心知识点逐项排查核对。"),
    )
    if not exp.get("exam_point"):
        tag = (item.get("source_tag") or "").strip()
        exp["exam_point"] = f"{topic} · {tag}" if tag and tag != topic else default_exam
    if not exp.get("method"):
        exp["method"] = default_method
    steps = list(exp.get("steps") or [])
    tip = (exp.get("key_point") or "").strip()
    if len(steps) < 2:
        steps.append(f"解题思路：{exp['method']}")
    if not tip:
        exp["key_point"] = exp["method"]
    exp["steps"] = steps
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
            enrich_explanation(item)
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
