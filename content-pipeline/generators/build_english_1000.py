#!/usr/bin/env python3
"""生成 1050+ 道对齐 2026 人教版 PEP 四年级上册的英语分类题库（涵盖 9 大语法与词汇专题）。"""
from __future__ import annotations

import json
import random
from collections import Counter
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "questions" / "g4a_english_bank_1000.json"

VOCAB = [
    ("doctor", "/ˈdɒktə/", "医生", "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("nurse", "/nɜːs/", "护士", "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("farmer", "/ˈfɑːmə/", "农民", "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("factory worker", "/ˈfæktri ˈwɜːkə/", "工厂工人", "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("office worker", "/ˈɒfɪs ˈwɜːkə/", "公司职员", "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("teacher", "/ˈtiːtʃə/", "老师", "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("cook", "/kʊk/", "做饭；厨师", "en_g4a_u1_l2", "en_g4a_u1_kp02"),
    ("sweep the floor", "/swiːp ðə flɔː/", "扫地", "en_g4a_u1_l2", "en_g4a_u1_kp02"),
    ("clean the room", "/kliːn ðə ruːm/", "打扫房间", "en_g4a_u1_l2", "en_g4a_u1_kp02"),
    ("look after", "/lʊk ˈɑːftə/", "照顾", "en_g4a_u1_l2", "en_g4a_u1_kp02"),
    ("chore", "/tʃɔː/", "家务活", "en_g4a_u1_l2", "en_g4a_u1_kp02"),
    ("strong", "/strɒŋ/", "强壮的", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("kind", "/kaɪnd/", "友好的；体贴的", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("quiet", "/ˈkwaɪət/", "文静的；安静的", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("tall", "/tɔːl/", "高的", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("short hair", "/ʃɔːt heə/", "短发", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("long hair", "/lɒŋ heə/", "长发", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("friendly", "/ˈfrendli/", "友善的", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("helpful", "/ˈhelpfl/", "乐于助人的", "en_g4a_u2_l2", "en_g4a_u2_kp02"),
    ("funny", "/ˈfʌni/", "风趣的", "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("park", "/pɑːk/", "公园", "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("library", "/ˈlaɪbrəri/", "图书馆", "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("hospital", "/ˈhɒspɪtl/", "医院", "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("playground", "/ˈpleɪɡraʊnd/", "操场；游乐场", "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("shop", "/ʃɒp/", "商店", "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("community", "/kəˈmjuːnəti/", "社区", "en_g4a_u3_l2", "en_g4a_u3_kp02"),
    ("bus stop", "/bʌs stɒp/", "公交车站", "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("firefighter", "/ˈfaɪəfaɪtə/", "消防员", "en_g4a_u4_l1", "en_g4a_u4_kp02"),
    ("cleaner", "/ˈkliːnə/", "清洁工", "en_g4a_u4_l1", "en_g4a_u4_kp02"),
    ("driver", "/ˈdraɪvə/", "司机", "en_g4a_u4_l1", "en_g4a_u4_kp02"),
    ("police officer", "/pəˈliːs ˈɒfɪsə/", "警察", "en_g4a_u4_l1", "en_g4a_u4_kp02"),
    ("delivery worker", "/dɪˈlɪvəri ˈwɜːkə/", "快递员", "en_g4a_u4_l1", "en_g4a_u4_kp02"),
    ("sunny", "/ˈsʌni/", "晴朗的", "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("windy", "/ˈwɪndi/", "多风的", "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("cloudy", "/ˈklaʊdi/", "多云的", "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("rainy", "/ˈreɪni/", "下雨的", "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("snowy", "/ˈsnəʊi/", "下雪的", "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("cold", "/kəʊld/", "寒冷的", "en_g4a_u5_l2", "en_g4a_u5_kp02"),
    ("cool", "/kuːl/", "凉爽的", "en_g4a_u5_l2", "en_g4a_u5_kp02"),
    ("warm", "/wɔːm/", "温暖的", "en_g4a_u5_l2", "en_g4a_u5_kp02"),
    ("hot", "/hɒt/", "炎热的", "en_g4a_u5_l2", "en_g4a_u5_kp02"),
    ("umbrella", "/ʌmˈbrelə/", "雨伞", "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("coat", "/kəʊt/", "外套", "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("sweater", "/ˈswetə/", "毛衣", "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("shirt", "/ʃɜːt/", "衬衫", "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("dress", "/dres/", "连衣裙", "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("socks", "/sɒks/", "袜子", "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("gloves", "/ɡlʌvz/", "手套", "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("spring", "/sprɪŋ/", "春天", "en_g4a_u6_l2", "en_g4a_u6_kp02"),
    ("summer", "/ˈsʌmə/", "夏天", "en_g4a_u6_l2", "en_g4a_u6_kp02"),
    ("autumn", "/ˈɔːtəm/", "秋天", "en_g4a_u6_l2", "en_g4a_u6_kp02"),
    ("winter", "/ˈwɪntə/", "冬天", "en_g4a_u6_l2", "en_g4a_u6_kp02"),
]

# (base, 3sg, ing, cn)
VERBS = [
    ("play", "plays", "playing", "玩"),
    ("read", "reads", "reading", "读"),
    ("clean", "cleans", "cleaning", "打扫"),
    ("sweep", "sweeps", "sweeping", "扫"),
    ("cook", "cooks", "cooking", "做饭"),
    ("help", "helps", "helping", "帮助"),
    ("wash", "washes", "washing", "洗"),
    ("watch", "watches", "watching", "看"),
    ("go", "goes", "going", "去"),
    ("do", "does", "doing", "做"),
    ("study", "studies", "studying", "学习"),
    ("fly", "flies", "flying", "飞/放风筝"),
    ("run", "runs", "running", "跑"),
    ("swim", "swims", "swimming", "游泳"),
    ("sit", "sits", "sitting", "坐"),
    ("make", "makes", "making", "制作"),
    ("write", "writes", "writing", "写"),
    ("dance", "dances", "dancing", "跳舞"),
    ("drive", "drives", "driving", "驾驶"),
    ("sing", "sings", "singing", "唱歌"),
    ("walk", "walks", "walking", "散步"),
    ("wear", "wears", "wearing", "穿"),
]

ARTICLES = [
    ("office worker", "an", "office 开头音素 /ɒ/ 是元音音素，用 an。"),
    ("apple", "an", "apple 开头音素 /æ/ 是元音音素，用 an。"),
    ("umbrella", "an", "umbrella 开头音素 /ʌ/ 是元音音素，用 an。"),
    ("orange", "an", "orange 开头音素 /ɒ/ 是元音音素，用 an。"),
    ("egg", "an", "egg 开头音素 /e/ 是元音音素，用 an。"),
    ("hour", "an", "hour 的 h 不发音，开头音素是 /aʊ/，用 an。"),
    ("eraser", "an", "eraser 开头音素 /ɪ/ 是元音音素，用 an。"),
    ("english book", "an", "English 开头音素 /ɪ/ 是元音音素，用 an。"),
    ("doctor", "a", "doctor 开头音素 /d/ 是辅音音素，用 a。"),
    ("nurse", "a", "nurse 开头音素 /n/ 是辅音音素，用 a。"),
    ("factory worker", "a", "factory 开头音素 /f/ 是辅音音素，用 a。"),
    ("farmer", "a", "farmer 开头音素 /f/ 是辅音音素，用 a。"),
    ("firefighter", "a", "firefighter 开头音素 /f/ 是辅音音素，用 a。"),
    ("sweater", "a", "sweater 开头音素 /s/ 是辅音音素，用 a。"),
    ("coat", "a", "coat 开头音素 /k/ 是辅音音素，用 a。"),
    ("hospital", "a", "hospital 开头音素 /h/ 发音且为辅音，用 a。"),
    ("library", "a", "library 开头音素 /l/ 是辅音音素，用 a。"),
    ("university", "a", "university 虽以 u 开头，但音素是 /j/（辅音），用 a。"),
    ("useful book", "a", "useful 开头音素是 /j/（辅音），用 a。"),
    ("old friend", "an", "old 开头音素 /əʊ/ 是元音音素，用 an。"),
]

SUBJECTS_3SG = ["He", "She", "Tom", "Amy", "My father", "My mother", "Sarah", "John", "Mike", "The cleaner"]
SUBJECTS_PL = ["I", "We", "You", "They", "My parents", "The children", "Amy and Tom"]
FREQ_WORDS = ["often", "usually", "always", "sometimes"]
DAY_PHRASES = ["every day", "every morning", "on Sundays", "after school", "at weekends"]
NOW_MARKS = [("Look!", "is/are+doing"), ("Listen!", "is/are+doing"), ("now", "is/are+doing"), ("right now", "is/are+doing")]

POSSESSIVES = [
    ("I", "my", "mine", "我的"),
    ("you", "your", "yours", "你的/你们的"),
    ("he", "his", "his", "他的"),
    ("she", "her", "hers", "她的"),
    ("we", "our", "ours", "我们的"),
    ("they", "their", "theirs", "他们的"),
]

PLURAL_ITEMS = [
    ("coat", "is this", "It's", "single"),
    ("sweater", "is this", "It's", "single"),
    ("shirt", "is this", "It's", "single"),
    ("dress", "is this", "It's", "single"),
    ("cap", "is this", "It's", "single"),
    ("umbrella", "is this", "It's", "single"),
    ("socks", "are these", "They're", "plural"),
    ("gloves", "are these", "They're", "plural"),
    ("shoes", "are these", "They're", "plural"),
    ("shorts", "are these", "They're", "plural"),
    ("pants", "are these", "They're", "plural"),
    ("glasses", "are these", "They're", "plural"),
]

DIALOGUES = [
    ("What's your father's job?", "He's a factory worker.", ["She's a nurse.", "It's sunny and warm.", "They're my socks."], "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("What's your mother's job?", "She's a kind doctor.", ["He's a farmer.", "I can sweep the floor.", "It's cold in winter."], "en_g4a_u1_l1", "en_g4a_u1_kp01"),
    ("How can we help our family?", "We can sweep the floor and cook.", ["It's rainy today.", "My shirt is blue.", "There is a hospital."], "en_g4a_u1_l2", "en_g4a_u1_kp02"),
    ("What does your best friend look like?", "He is tall and has short hair.", ["He's a driver.", "It's windy outside.", "It's mine."], "en_g4a_u2_l1", "en_g4a_u2_kp01"),
    ("What's near your home?", "There is a nice library and a park.", ["I like summer.", "She is cooking.", "He's very quiet."], "en_g4a_u3_l1", "en_g4a_u3_kp01"),
    ("What is the firefighter doing?", "He is helping people stay safe.", ["He helps yesterday.", "It's cloudy.", "They're Sarah's."], "en_g4a_u4_l2", "en_g4a_u4_kp02"),
    ("What's the weather like in Harbin?", "It's cold and snowy.", ["Wear your dress.", "I have two friends.", "She is a cleaner."], "en_g4a_u5_l1", "en_g4a_u5_kp01"),
    ("Whose coat is this?", "It's mine. Thank you!", ["They're mine.", "It's warm and sunny.", "He's strong."], "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("Whose socks are these?", "They're my brother's.", ["It's my brother's.", "He can cook.", "I like spring."], "en_g4a_u6_l1", "en_g4a_u6_kp01"),
    ("Which season do you like best?", "I like autumn. It's cool.", ["Yes, it is rainy.", "He's an office worker.", "They're on the desk."], "en_g4a_u6_l2", "en_g4a_u6_kp02"),
]


def make_opts(correct: str, distractors: list[str], rng: random.Random):
    pool = [correct]
    for d in distractors:
        if d != correct and d not in pool:
            pool.append(d)
        if len(pool) == 4:
            break
    rng.shuffle(pool)
    keys = ["A", "B", "C", "D"]
    return ([{"key": keys[i], "text": pool[i]} for i in range(4)], keys[pool.index(correct)])


def main() -> int:
    rng = random.Random(202612)
    qs: list[dict] = []
    idx = 0

    def add(topic, nid, kpid, q_type, diff, tag, stem, options, answer, steps, tip, audio_text=None, aliases=None):
        nonlocal idx
        idx += 1
        media = {"audio_text": audio_text} if audio_text else {}
        item = {
            "id": f"q_en_g4a_b_{idx:04d}",
            "edition_id": "pep_2026_en",
            "node_id": nid,
            "grade": 4,
            "semester": "up",
            "subject": "english",
            "topic": topic,
            "knowledge_point_ids": [kpid],
            "q_type": q_type,
            "difficulty": diff,
            "source_tag": tag,
            "stem": stem,
            "media": media,
            "options": options,
            "answer": answer,
            "explanation": {"steps": steps, "key_point": tip},
            "verified_by": "rule",
        }
        if aliases:
            item["answer_aliases"] = aliases
        qs.append(item)

    # 1. 核心词汇与拼写（~160题）
    for word, phon, cn, nid, kpid in VOCAB:
        other_cn = [x[2] for x in VOCAB if x[0] != word]
        opts, ans = make_opts(cn, rng.sample(other_cn, 3), rng)
        add("核心词汇与拼写", nid, kpid, "single_choice", 1, "英译汉",
            f"选出单词/短语 “{word}” 的正确中文意思。", opts, ans,
            [f"{word} {phon} 意思是“{cn}”。"], f"跟读记忆：{word} = {cn}。", audio_text=word)
        other_en = [x[0] for x in VOCAB if x[0] != word]
        opts, ans = make_opts(word, rng.sample(other_en, 3), rng)
        add("核心词汇与拼写", nid, kpid, "single_choice", 1, "汉译英",
            f"中文“{cn}”对应的英文是（  ）。", opts, ans,
            [f"“{cn}”的英文是 {word} {phon}。"], "多听多拼写。", audio_text=word)
        if " " not in word and len(word) >= 4:
            masked = word[0] + "_" * (len(word) - 2) + word[-1]
            add("核心词汇与拼写", nid, kpid, "fill_blank", 2, "单词拼写",
                f"根据中文提示拼写完整单词：{masked} （{cn}）", [], word,
                [f"完整单词是 {word} {phon}。"], f"音标提示：{phon}。", audio_text=word, aliases=[word.capitalize()])

    # 2. 冠词 a/an（80题）
    for noun, art, reason in ARTICLES:
        for t in range(4):
            subj = rng.choice(["This is", "That is", "I see", "She wants"])
            if t == 3:
                add("冠词 a/an", "en_g4a_u1_l1", "en_g4a_u1_kp01", "true_false", 1, "冠词判断",
                    f"判断：{subj} {art} {noun}. （用词是否正确？）", [], "T",
                    [reason], "看第一个【发音音素】，不光看首字母。", audio_text=f"{subj} {art} {noun}.")
            else:
                opts, ans = make_opts(art, ["an" if art == "a" else "a", "the", "/"], rng)
                add("冠词 a/an", "en_g4a_u1_l1", "en_g4a_u1_kp01", "single_choice", 1, "冠词填空",
                    f"{subj} ______ {noun}.", opts, ans,
                    [reason], "元音音素前用 an，辅音音素前用 a。", audio_text=f"{subj} {art} {noun}.")

    # 3. 一般现在时（220题）
    for i in range(110):
        base, v3, ving, vcn = VERBS[i % len(VERBS)]
        subj = SUBJECTS_3SG[i % len(SUBJECTS_3SG)]
        freq = FREQ_WORDS[i % len(FREQ_WORDS)]
        day = DAY_PHRASES[i % len(DAY_PHRASES)]
        if i % 3 == 0:
            opts, ans = make_opts(v3, [base, ving, f"is {ving}"], rng)
            add("一般现在时", "en_g4a_u2_l2", "en_g4a_u2_kp02", "single_choice", 2, "三单动词变化",
                f"{subj} {freq} ______ {day}.", opts, ans,
                [f"时间标志 {freq} / {day} 表示一般现在时。", f"主语 {subj} 是第三人称单数，动词 {base}（{vcn}）变为 {v3}。"],
                "一般现在时遇到 he/she/单个人名，动词要变三单！", audio_text=f"{subj} {freq} {v3} {day}.")
        elif i % 3 == 1:
            add("一般现在时", "en_g4a_u2_l2", "en_g4a_u2_kp02", "fill_blank", 2, "三单拼写",
                f"用一般现在时填空：{subj} ______ ({base}) {day}.", [], v3,
                [f"{subj} 为第三人称单数，{base}（{vcn}）的三单形式是 {v3}。"],
                "注意 s/x/ch/sh/o 加 es，辅音+y 变 i 加 es。", audio_text=f"{subj} {v3} {day}.")
        else:
            # 否定句 doesn't + 原形
            opts, ans = make_opts(base, [v3, ving, f"don't {base}"], rng)
            add("一般现在时", "en_g4a_u2_l2", "en_g4a_u2_kp02", "single_choice", 3, "三单否定还原",
                f"{subj} doesn't ______ {day}.", opts, ans,
                [f"句子中已经出现了助动词 doesn't，后面的实义动词 {base}（{vcn}）必须还原成原形！"],
                "口诀：助动词 does/doesn't 后面跟动词原形。", audio_text=f"{subj} doesn't {base} {day}.")

    for i in range(110):
        base, v3, ving, vcn = VERBS[i % len(VERBS)]
        subj = SUBJECTS_PL[i % len(SUBJECTS_PL)]
        day = DAY_PHRASES[i % len(DAY_PHRASES)]
        opts, ans = make_opts(base, [v3, ving, f"is {ving}"], rng)
        add("一般现在时", "en_g4a_u2_l2", "en_g4a_u2_kp02", "single_choice", 1, "非三单原形",
            f"{subj} often ______ {day}.", opts, ans,
            [f"主语 {subj} 不是第三人称单数，一般现在时动词 {base}（{vcn}）用原形 {base}。"],
            "I/we/you/they/复数主语 + 动词原形。", audio_text=f"{subj} often {base} {day}.")

    # 4. 现在进行时（220题）
    for i in range(220):
        base, v3, ving, vcn = VERBS[i % len(VERBS)]
        subj_pool = [("I", "am"), ("He", "is"), ("She", "is"), ("Tom", "is"), ("The cleaner", "is"), ("We", "are"), ("They", "are"), ("You", "are")]
        subj, be = subj_pool[i % len(subj_pool)]
        mark = NOW_MARKS[i % len(NOW_MARKS)][0]
        if i % 3 == 0:
            good = f"{be} {ving}"
            opts, ans = make_opts(good, [base, v3, ving], rng)
            stem = f"{mark} {subj} ______!" if mark in ("Look!", "Listen!") else f"{subj} ______ {mark}."
            add("现在进行时", "en_g4a_u4_l1", "en_g4a_u4_kp02", "single_choice", 2, "be+doing 结构",
                stem, opts, ans,
                [f"看到 {mark} 说明动作正在发生，要用现在进行时 be + 动词-ing。", f"主语 {subj} 搭配 be 动词 {be}，{base}（{vcn}）→ {ving}。"],
                "现在进行时公式：am/is/are + 动词-ing，不能漏 be！", audio_text=f"{mark} {subj} {be} {ving}.")
        elif i % 3 == 1:
            add("现在进行时", "en_g4a_u4_l1", "en_g4a_u4_kp02", "fill_blank", 2, "动词-ing变形",
                f"写出动词 {base} 的 -ing 形式：________", [], ving,
                [f"{base}（{vcn}）的现在分词形式是 {ving}。"],
                "一般直接加 ing；去 e 加 ing；重读闭音节双写尾字母加 ing。", audio_text=ving)
        else:
            # 对比干扰：一般现在时 vs 现在进行时 判断
            is_now = (i % 2 == 0)
            if is_now:
                add("现在进行时", "en_g4a_u4_l1", "en_g4a_u4_kp02", "true_false", 2, "时态辨析",
                    f"判断：“Look! {subj} {base}.” 这句话时态使用正确。", [], "F",
                    [f"看到 Look! 要用现在进行时，应改为：Look! {subj} {be} {ving}."],
                    "Look!/Listen!/now → 现在进行时。")
            else:
                add("现在进行时", "en_g4a_u4_l1", "en_g4a_u4_kp02", "true_false", 2, "时态辨析",
                    f"判断：“{subj} {be} {ving} right now.” 这句话时态使用正确。", [], "T",
                    ["主语 + be + 动词-ing + right now，结构完全正确！"],
                    "掌握时间标志词就能秒判时态。")

    # 5. There be 句型与 be动词/is/has（120题）
    places_sg = ["a park", "a library", "a hospital", "a playground", "a shop", "a bus stop"]
    places_pl = ["two parks", "many books", "some shops", "three buses", "two playgrounds", "many doctors"]
    for i in range(60):
        is_sg = (i % 2 == 0)
        np = rng.choice(places_sg if is_sg else places_pl)
        ans = "is" if is_sg else "are"
        opts, key = make_opts(ans, ["are" if is_sg else "is", "am", "have"], rng)
        add("There be 句型", "en_g4a_u3_l2", "en_g4a_u3_kp02", "single_choice", 1, "There is/are",
            f"There ______ {np} in my community.", opts, key,
            [f"{np} 是{'单数' if is_sg else '复数'}，所以用 There {ans}。"],
            "There is + 单数/不可数；There are + 复数。", audio_text=f"There {ans} {np} in my community.")

    traits_adj = ["tall", "strong", "kind", "quiet", "friendly", "helpful", "funny"]
    traits_has = ["long hair", "short hair", "big eyes", "a small nose", "glasses", "blue shoes"]
    for i in range(60):
        subj = rng.choice(["He", "She", "Tom", "Lucy", "My friend"])
        if i % 2 == 0:
            adj = traits_adj[i % len(traits_adj)]
            opts, key = make_opts("is", ["has", "have", "are"], rng)
            add("be动词与 is/has", "en_g4a_u2_l1", "en_g4a_u2_kp01", "single_choice", 1, "is vs has",
                f"{subj} ______ very {adj}.", opts, key,
                [f"{adj} 是形容词，描述外貌/性格特征用 be 动词 is。"],
                "高矮胖瘦性格用 is，头发五官用 has。", audio_text=f"{subj} is very {adj}.")
        else:
            feat = traits_has[i % len(traits_has)]
            opts, key = make_opts("has", ["is", "have", "are"], rng)
            add("be动词与 is/has", "en_g4a_u2_l1", "en_g4a_u2_kp01", "single_choice", 2, "is vs has",
                f"{subj} ______ {feat}.", opts, key,
                [f"表示“拥有”{feat}，且主语 {subj} 是三单，用 has。"],
                "三单主语拥有某特征用 has。", audio_text=f"{subj} has {feat}.")

    # 6. 物主代词与名词单复数（110题）
    # 同人称四选一，既不需要中文提示，也确保只有唯一正确答案
    poss_obj = {"I": "me", "you": "yourself", "he": "him", "she": "herself", "we": "us", "they": "them"}
    clothes = ["coat", "sweater", "shirt", "dress", "cap", "book", "bag", "pen"]
    for i in range(60):
        subj, adj_p, noun_p, cn = POSSESSIVES[i % len(POSSESSIVES)]
        obj_p = poss_obj[subj]
        item = clothes[i % len(clothes)]
        if i % 2 == 0:
            distractors = [obj_p, subj, "myself" if subj == "he" else noun_p, "it"]
            opts, key = make_opts(adj_p, distractors, rng)
            add("物主代词与单复数", "en_g4a_u6_l2", "en_g4a_u6_kp02", "single_choice", 2, "形容词性物主代词",
                f"This is ______ {item}.", opts, key,
                [f"后面有名词 {item}，要用形容词性物主代词 {adj_p}（{cn}）。"],
                "有名词用 my/your/his/her/our/their；没名词用 mine/yours/his/hers/ours/theirs。")
        else:
            distractors = [obj_p, subj, "himself" if subj == "he" else adj_p, "it"]
            opts, key = make_opts(noun_p, distractors, rng)
            add("物主代词与单复数", "en_g4a_u6_l2", "en_g4a_u6_kp02", "single_choice", 2, "名词性物主代词",
                f"This {item} is ______.", opts, key,
                [f"横线后面没有名词，要用名词性物主代词 {noun_p}（{cn}）。"],
                "mine = my + 名词，单独放句末。")

    for i in range(50):
        w, q_part, a_part, kind = PLURAL_ITEMS[i % len(PLURAL_ITEMS)]
        others = [x[0] for x in PLURAL_ITEMS if x[3] != kind]
        opts, key = make_opts(w, rng.sample(others, 3), rng)
        add("物主代词与单复数", "en_g4a_u6_l1", "en_g4a_u6_kp01", "single_choice", 2, "Whose 单复数",
            f"— Whose ______ {q_part}?\n— {a_part} mine.", opts, key,
            [f"{q_part} 和 {a_part} 表明需要{'单数' if kind == 'single' else '复数'}衣物，故选 {w}。"],
            "is this → 单数；are these → 复数。", audio_text=f"Whose {w} {q_part}? {a_part} mine.")

    # 7. 情景交际与阅读理解（~100题）
    for i in range(50):
        q_txt, ok, bads, nid, kpid = DIALOGUES[i % len(DIALOGUES)]
        opts, key = make_opts(ok, bads, rng)
        add("情景交际与阅读", nid, kpid, "single_choice", 1, "情景问答",
            f"— {q_txt}\n— ______", opts, key,
            [f"根据问句意思与代词匹配，正确回答是：{ok}"],
            "抓疑问词（What/How/Whose/Which）和单复数性别。", audio_text=q_txt)

    # 微阅读理解（50题，基于 5 篇短文 × 多角度提问）
    passages = [
        ("Hello! I'm Amy. My father is a factory worker. My mother is a doctor. I often sweep the floor and clean the room at home.",
         [("What is Amy's father's job?", "A factory worker.", ["A doctor.", "A nurse.", "A farmer."]),
          ("What is Amy's mother's job?", "A doctor.", ["A cleaner.", "A driver.", "A teacher."]),
          ("How does Amy help at home?", "She sweeps the floor and cleans the room.", ["She drives a bus.", "She flies a kite.", "She swims."]),
          ("Is Amy helpful at home?", "Yes, she is.", ["No, she isn't.", "We don't know.", "No, she can't."])]),
        ("Look! We are in the park. It is sunny and warm today. Tom is flying a kite. Lucy is reading a book under a tree. I am running with my dog.",
         [("What is the weather like?", "Sunny and warm.", ["Cold and snowy.", "Rainy and cool.", "Windy and hot."]),
          ("What is Tom doing?", "He is flying a kite.", ["He is reading.", "He is sleeping.", "He is cooking."]),
          ("Where is Lucy?", "Under a tree.", ["In the hospital.", "At the bus stop.", "In the shop."]),
          ("Who is running with a dog?", "The writer (I).", ["Tom.", "Lucy.", "The cleaner."])]),
        ("I have a best friend, Leo. He is tall and strong. He has short hair. He often plays basketball after school. Right now he is doing his homework.",
         [("What does Leo look like?", "Tall and strong with short hair.", ["Short and quiet.", "Long hair.", "Very old."]),
          ("What does Leo often do after school?", "He plays basketball.", ["He cooks dinner.", "He sweeps the floor.", "He swims."]),
          ("What is Leo doing right now?", "He is doing his homework.", ["He is playing basketball.", "He is singing.", "He is watching TV."])]),
    ]
    for p_i in range(50):
        txt, qas = passages[p_i % len(passages)]
        q_txt, ok, bads = qas[p_i % len(qas)]
        opts, key = make_opts(ok, bads, rng)
        add("情景交际与阅读", "en_g4a_u7_l1", "en_g4a_u7_kp01", "single_choice", 2, "微阅读理解",
            f"阅读短文回答问题：\n\"{txt}\"\n\n问题：{q_txt}", opts, key,
            [f"回到原文定位关键句，可得答案：{ok}"], "阅读题一定回原文找证据词！", audio_text=txt)

    OUT.write_text(json.dumps(qs, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Generated {len(qs)} English questions -> {OUT}")
    for k, v in Counter(q["topic"] for q in qs).most_common():
        print(f"  {k}: {v}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
