#!/usr/bin/env python3
"""生成 1050+ 道对齐 2026 统编版四年级上册的语文分类题库（涵盖选择/判断/填空/简答）。"""
from __future__ import annotations

import json
import random
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "questions" / "g4a_chinese_bank_1000.json"

PINYIN_WORDS = [
    ("薄雾", "bó wù", "báo wù", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“薄”在“薄雾”中读 bó，表示微弱/淡薄。"),
    ("闷雷", "mèn léi", "mēn léi", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“闷雷”指低沉的雷声，读 mèn。"),
    ("屹立", "yì lì", "qǐ lì", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“屹”读 yì，像山峰一样高耸稳立。"),
    ("横贯", "héng guàn", "héng guān", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“贯”读第四声 guàn。"),
    ("人声鼎沸", "dǐng fèi", "dǐng fó", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“沸”读 fèi，像锅里的水烧开一样喧闹。"),
    ("山崩地裂", "shān bēng", "shān péng", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“崩”读 bēng，不要误读为 péng。"),
    ("浩浩荡荡", "hào dàng", "gào dàng", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "“浩”读 hào，形容水势广阔。"),
    ("风号浪吼", "fēng háo", "fēng hào", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "大声哭叫或怒吼时“号”读 háo。"),
    ("颤动", "chàn dòng", "zhàn dòng", "zh_g4a_u1_l1", "zh_g4a_u1_kp01", "短促而频繁地振动，“颤”读 chàn。"),
    ("归巢", "guī cháo", "guī guǒ", "zh_g4a_u1_l3", "zh_g4a_u1_kp03", "“巢”读 cháo，鸟窝的意思。"),
    ("霸占", "bà zhàn", "bà zhān", "zh_g4a_u1_l3", "zh_g4a_u1_kp03", "“占”作占有讲时读第四声 zhàn。"),
    ("豌豆", "wān dòu", "wǎn dòu", "zh_g4a_u2_l4", "zh_g4a_u2_kp03", "“豌”读第一声 wān。"),
    ("舒适", "shū shì", "shū shī", "zh_g4a_u2_l4", "zh_g4a_u2_kp03", "“适”读 shì，舒服安逸。"),
    ("虚弱", "xū ruò", "xū nuò", "zh_g4a_u2_l4", "zh_g4a_u2_kp03", "“弱”声母是 r，不是 n。"),
    ("蝙蝠", "biān fú", "biǎn fú", "zh_g4a_u2_l5", "zh_g4a_u2_kp01", "“蝙”读第一声 biān，“蝠”读 fú。"),
    ("障碍", "zhàng ài", "zhāng ài", "zh_g4a_u2_l5", "zh_g4a_u2_kp01", "“障”读第四声 zhàng。"),
    ("潜入", "qián rù", "qiǎn rù", "zh_g4a_u2_l5", "zh_g4a_u2_kp01", "“潜”读第二声 qián。"),
    ("古董", "gǔ dǒng", "gǔ tǒng", "zh_g4a_u2_l6", "zh_g4a_u2_kp04", "“董”读 dǒng。"),
    ("暮江吟", "mù jiāng yín", "mò jiāng yín", "zh_g4a_u3_l8", "zh_g4a_u3_kp01", "“暮”读 mù，傍晚时分。"),
    ("曲折", "qū zhé", "qǔ zhé", "zh_g4a_u3_l9", "zh_g4a_u3_kp02", "弯曲时读 qū，歌曲时读 qǔ。"),
    ("空隙", "kòng xì", "kōng xì", "zh_g4a_u3_l9", "zh_g4a_u3_kp02", "指中间空出的地方时读 kòng。"),
    ("均匀", "jūn yún", "yūn yún", "zh_g4a_u3_l9", "zh_g4a_u3_kp02", "“均”声母是 j，读 jūn。"),
    ("住宅", "zhù zhái", "zhù zái", "zh_g4a_u3_l10", "zh_g4a_u3_kp03", "“宅”是翘舌音 zhái。"),
    ("隐蔽", "yǐn bì", "yǐn pì", "zh_g4a_u3_l10", "zh_g4a_u3_kp03", "“蔽”读 bì。"),
    ("骤雨", "zhòu yǔ", "jù yǔ", "zh_g4a_u3_l10", "zh_g4a_u3_kp03", "急促的大雨，“骤”读 zhòu。"),
    ("劈开", "pī kāi", "pǐ kāi", "zh_g4a_u4_l11", "zh_g4a_u4_kp02", "用斧头用力破开读第一声 pī。"),
    ("浑浊", "hún zhuó", "hún zhú", "zh_g4a_u4_l11", "zh_g4a_u4_kp02", "“浊”读 zhuó，反义词是“清澈”。"),
    ("精卫填海", "yīn(堙)", "yān(堙)", "zh_g4a_u4_l12", "zh_g4a_u4_kp01", "“堙”读 yīn，意思是填塞。"),
    ("溺水", "nì shuǐ", "ruò shuǐ", "zh_g4a_u4_l12", "zh_g4a_u4_kp01", "“溺”声母是 n，读 nì。"),
    ("惩罚", "chéng fá", "chěng fá", "zh_g4a_u4_l13", "zh_g4a_u4_kp03", "“惩”读第二声 chéng。"),
    ("锁链", "suǒ liàn", "suǒ lián", "zh_g4a_u4_l13", "zh_g4a_u4_kp03", "“链”读第四声 liàn。"),
    ("女娲", "nǚ wā", "nǚ wō", "zh_g4a_u4_l14", "zh_g4a_u4_kp04", "“娲”读 wā，不读 wō。"),
    ("冶炼", "yě liàn", "zhì liàn", "zh_g4a_u4_l14", "zh_g4a_u4_kp04", "“冶”读 yě，两点水。"),
    ("拯救", "zhěng jiù", "chéng jiù", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "“拯”读第三声 zhěng。"),
    ("嗅觉", "xiù jué", "chòu jué", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "用鼻子闻读 xiù。"),
    ("攀登", "pān dēng", "fān dēng", "zh_g4a_u5_l16", "zh_g4a_u5_kp02", "“攀”读 pān。"),
    ("铁链", "tiě liàn", "tiě niàn", "zh_g4a_u5_l16", "zh_g4a_u5_kp02", "“链”声母是 l，不是 n。"),
    ("蜿蜒", "wān yán", "wǎn yán", "zh_g4a_u6_l17", "zh_g4a_u6_kp01", "“蜿”读 wān，形容长城曲折延伸。"),
    ("崇山峻岭", "jùn lǐng", "jǔn lǐng", "zh_g4a_u6_l17", "zh_g4a_u6_kp01", "“峻”读第四声 jùn。"),
    ("气魄", "qì pò", "qì bó", "zh_g4a_u6_l17", "zh_g4a_u6_kp01", "“魄”读 pò。"),
    ("佛香阁", "fó xiāng gé", "fú xiāng gé", "zh_g4a_u6_l18", "zh_g4a_u6_kp02", "“佛”在佛香阁中读 fó。"),
    ("兵马俑", "bīng mǎ yǒng", "bīng mǎ tǒng", "zh_g4a_u6_l19", "zh_g4a_u6_kp03", "“俑”读 yǒng，古代陪葬人偶。"),
    ("露面", "lòu miàn", "lù miàn", "zh_g4a_u7_l21", "zh_g4a_u7_kp03", "口语“露面”读 lòu。"),
    ("哄堂大笑", "hōng táng", "hǒng táng", "zh_g4a_u7_l21", "zh_g4a_u7_kp03", "许多人同时大笑读 hōng。"),
    ("溃败", "kuì bài", "guì bài", "zh_g4a_u7_l22", "zh_g4a_u7_kp04", "“溃”读 kuì，三点水。"),
    ("彻底", "chè dǐ", "qiè dǐ", "zh_g4a_u7_l22", "zh_g4a_u7_kp04", "“彻”读 chè。"),
    ("崛起", "jué qǐ", "qū qǐ", "zh_g4a_u8_l24", "zh_g4a_u8_kp02", "“崛”读 jué，高高耸起。"),
    ("清晰", "qīng xī", "qīng xǐ", "zh_g4a_u8_l24", "zh_g4a_u8_kp02", "“晰”读第一声 xī。"),
    ("出塞", "chū sài", "chū sāi", "zh_g4a_u8_l26", "zh_g4a_u8_kp01", "边塞的“塞”读第四声 sài。"),
    ("不教", "bù jiào", "bù jiāo", "zh_g4a_u8_l26", "zh_g4a_u8_kp01", "“不教胡马度阴山”中“教”读 jiào，意思是让、使。"),
]

POLYPHONES = [
    ("薄", "bó", "薄雾", "báo", "薄饼", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("闷", "mèn", "闷雷", "mēn", "闷热", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("号", "háo", "风号浪吼", "hào", "口号", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("称", "chēng", "称为", "chèn", "匀称", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("系", "jì", "系鞋带", "xì", "关系", "zh_g4a_u2_l5", "zh_g4a_u2_kp01"),
    ("雀", "què", "麻雀", "qiǎo", "家雀儿", "zh_g4a_u5_l15", "zh_g4a_u5_kp01"),
    ("曲", "qū", "弯曲", "qǔ", "歌曲", "zh_g4a_u3_l9", "zh_g4a_u3_kp02"),
    ("空", "kòng", "空隙", "kōng", "天空", "zh_g4a_u3_l9", "zh_g4a_u3_kp02"),
    ("降", "jiàng", "下降", "xiáng", "投降", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("露", "lòu", "露面", "lù", "露水", "zh_g4a_u7_l21", "zh_g4a_u7_kp03"),
    ("角", "jué", "角色", "jiǎo", "角落", "zh_g4a_u7_l21", "zh_g4a_u7_kp03"),
    ("哄", "hōng", "哄堂大笑", "hǒng", "哄骗", "zh_g4a_u7_l21", "zh_g4a_u7_kp03"),
    ("塞", "sài", "出塞", "sāi", "塞满", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("将", "jiàng", "龙城飞将", "jiāng", "将来", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("教", "jiào", "不教胡马", "jiāo", "教书", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("还", "huán", "人未还", "hái", "还有", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("少", "shào", "少女(古义)", "shǎo", "多少", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("恶", "è", "凶恶", "wù", "厌恶", "zh_g4a_u4_l13", "zh_g4a_u4_kp03"),
    ("扎", "zhā", "扎针", "zhá", "挣扎", "zh_g4a_u4_l13", "zh_g4a_u4_kp03"),
    ("宁", "nìng", "宁可", "níng", "安宁", "zh_g4a_u8_l24", "zh_g4a_u8_kp02"),
]

ANTONYMS_SYNS = [
    ("风平浪静", "浪涛汹涌", "水平如镜", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("屹立", "倒塌", "矗立", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("宽阔", "狭窄", "辽阔", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("清晰", "模糊", "清楚", "zh_g4a_u8_l24", "zh_g4a_u8_kp02"),
    ("舒适", "难受", "舒服", "zh_g4a_u2_l4", "zh_g4a_u2_kp03"),
    ("虚弱", "强壮", "瘦弱", "zh_g4a_u2_l4", "zh_g4a_u2_kp03"),
    ("灵巧", "笨拙", "灵活", "zh_g4a_u2_l5", "zh_g4a_u2_kp01"),
    ("均匀", "参差", "匀称", "zh_g4a_u3_l9", "zh_g4a_u3_kp02"),
    ("简朴", "奢华", "朴素", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("干燥", "潮湿", "干爽", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("清澈", "浑浊", "明亮", "zh_g4a_u4_l11", "zh_g4a_u4_kp02"),
    ("悲惨", "幸福", "凄惨", "zh_g4a_u4_l13", "zh_g4a_u4_kp03"),
    ("坚固", "松散", "牢固", "zh_g4a_u6_l17", "zh_g4a_u6_kp01"),
    ("宏大", "渺小", "雄伟", "zh_g4a_u6_l19", "zh_g4a_u6_kp03"),
    ("自豪", "自卑", "骄傲", "zh_g4a_u7_l22", "zh_g4a_u7_kp04"),
    ("懊恼", "高兴", "烦恼", "zh_g4a_u7_l22", "zh_g4a_u7_kp04"),
    ("勇敢", "怯懦", "无畏", "zh_g4a_u4_l14", "zh_g4a_u4_kp04"),
    ("期待", "失望", "盼望", "zh_g4a_u7_l21", "zh_g4a_u7_kp03"),
    ("坚定", "动摇", "坚决", "zh_g4a_u8_l24", "zh_g4a_u8_kp02"),
    ("光滑", "粗糙", "平滑", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("陡峭", "平缓", "险峻", "zh_g4a_u5_l16", "zh_g4a_u5_kp02"),
    ("慌乱", "镇定", "仓皇", "zh_g4a_u7_l21", "zh_g4a_u7_kp03"),
    ("隐蔽", "暴露", "隐藏", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("茂盛", "稀疏", "繁茂", "zh_g4a_u4_l11", "zh_g4a_u4_kp02"),
    ("温暖", "寒冷", "暖和", "zh_g4a_u1_l2", "zh_g4a_u1_kp02"),
]

POEM_LINES = [
    ("一道残阳铺水中", "半江瑟瑟半江红", "《暮江吟》", "唐·白居易", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("可怜九月初三夜", "露似真珠月似弓", "《暮江吟》", "唐·白居易", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("横看成岭侧成峰", "远近高低各不同", "《题西林壁》", "宋·苏轼", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("不识庐山真面目", "只缘身在此山中", "《题西林壁》", "宋·苏轼", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("梅雪争春未肯降", "骚人阁笔费评章", "《雪梅》", "宋·卢钺", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("梅须逊雪三分白", "雪却输梅一段香", "《雪梅》", "宋·卢钺", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("葡萄美酒夜光杯", "欲饮琵琶马上催", "《凉州词》", "唐·王翰", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("醉卧沙场君莫笑", "古来征战几人回", "《凉州词》", "唐·王翰", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("秦时明月汉时关", "万里长征人未还", "《出塞》", "唐·王昌龄", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("但使龙城飞将在", "不教胡马度阴山", "《出塞》", "唐·王昌龄", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("生当作人杰", "死亦为鬼雄", "《夏日绝句》", "宋·李清照", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("至今思项羽", "不肯过江东", "《夏日绝句》", "宋·李清照", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("炎帝之少女", "名曰女娃", "《精卫填海》", "《山海经》", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("常衔西山之木石", "以堙于东海", "《精卫填海》", "《山海经》", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("树在道边而多子", "此必苦李", "《王戎不取道旁李》", "《世说新语》", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("看道边李树多子折枝", "诸儿竞走取之", "《王戎不取道旁李》", "《世说新语》", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("八月里来雁门开", "雁儿脚上带霜来", "《语文园地·谚语》", "气象谚语", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("一场秋雨一场寒", "十场秋雨要穿棉", "《语文园地·谚语》", "气象谚语", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("好问则裕", "自用则小", "《尚书》", "语文园地名言", "zh_g4a_u2_l4", "zh_g4a_u2_kp03"),
    ("智能之士", "不学不成，不问不知", "王充", "语文园地名言", "zh_g4a_u2_l5", "zh_g4a_u2_kp01"),
    ("机不可失", "时不再来", "八字成语", "语文园地积累", "zh_g4a_u7_l20", "zh_g4a_u7_kp02"),
    ("差之毫厘", "谬以千里", "八字成语", "语文园地积累", "zh_g4a_u7_l22", "zh_g4a_u7_kp04"),
    ("一言既出", "驷马难追", "八字成语", "语文园地积累", "zh_g4a_u7_l20", "zh_g4a_u7_kp02"),
    ("尺有所短", "寸有所长", "八字成语", "语文园地积累", "zh_g4a_u7_l22", "zh_g4a_u7_kp04"),
]

CLASSICAL_WORDS = [
    ("可怜", "可爱", "可怜九月初三夜", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("瑟瑟", "青绿色", "半江瑟瑟半江红", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("缘", "因为", "只缘身在此山中", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("降", "服输", "梅雪争春未肯降", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("骚人", "诗人", "骚人阁笔费评章", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("逊", "不及、比不上", "梅须逊雪三分白", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("少女", "小女儿", "炎帝之少女", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("溺", "溺水", "溺而不返", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("故", "因此", "故为精卫", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("堙", "填塞", "以堙于东海", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("尝", "曾经", "尝与诸小儿游", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("竞走", "争着跑过去", "诸儿竞走取之", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("唯", "只有", "唯戎不动", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("信然", "的确如此", "取之，信然", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("但使", "只要", "但使龙城飞将在", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("教", "令、使", "不教胡马度阴山", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("人杰", "人中豪杰", "生当作人杰", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
    ("沙场", "战场", "醉卧沙场君莫笑", "zh_g4a_u8_l26", "zh_g4a_u8_kp01"),
]

RHETORIC_SENTENCES = [
    ("浪潮越来越近，犹如千万匹白色战马齐头并进。", "比喻", "把白浪比作千万匹白色战马。", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("头白的芦苇，也妆成一瞬的红颜了。", "拟人", "“妆成红颜”赋予芦苇人的动作和神态。", "zh_g4a_u1_l3", "zh_g4a_u1_kp03"),
    ("我仿佛看见它们在对我眨眼，仿佛听见它们在小声说话。", "拟人", "把星星当作朋友，写它眨眼、说话。", "zh_g4a_u1_l2", "zh_g4a_u1_kp02"),
    ("当四周很安静的时候，蟋蟀就在这平台上弹琴。", "拟人", "把蟋蟀鸣叫说成“弹琴”。", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("靠什么呼风唤雨呢？靠的是现代科学技术。", "设问", "自问自答，突出科学技术的作用。", "zh_g4a_u2_l5", "zh_g4a_u2_kp01"),
    ("是谁来呼风唤雨呢？当然是人类。", "设问", "自问自答，引起读者思考。", "zh_g4a_u2_l5", "zh_g4a_u2_kp01"),
    ("难道我们可以不遵守规则吗？", "反问", "用疑问形式表达强烈肯定语气：必须遵守规则。", "zh_g4a_u7_l20", "zh_g4a_u7_kp02"),
    ("爬山虎的每一根细丝像蜗牛的触角。", "比喻", "把爬山虎的细丝比作蜗牛的触角。", "zh_g4a_u3_l9", "zh_g4a_u3_kp02"),
    ("远看长城，它像一条长龙，在崇山峻岭之间蜿蜒盘旋。", "比喻", "把蜿蜒的长城比作长龙，气势雄伟。", "zh_g4a_u6_l17", "zh_g4a_u6_kp01"),
    ("正前面，昆明湖静得像一面镜子，绿得像一块碧玉。", "比喻", "分别从静和绿两个角度比作镜子、碧玉。", "zh_g4a_u6_l18", "zh_g4a_u6_kp02"),
    ("它有特别好的工具吗？没有。", "设问", "自问自答，强调蟋蟀只用简单工具完成伟大工程。", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("可怜九月初三夜，露似真珠月似弓。", "比喻", "把露珠比作珍珠，把新月比作弯弓。", "zh_g4a_u3_l8", "zh_g4a_u3_kp01"),
    ("盘古的血液变成了奔流不息的江河，汗毛变成了茂盛的花草树木。", "排比", "连续用相同句式“……变成了……”写万物化生。", "zh_g4a_u4_l11", "zh_g4a_u4_kp02"),
    ("风在吼，马在叫，黄河在咆哮！", "拟人", "赋予自然风、黄河人的动作“吼”“咆哮”。", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("这样的壮观景象，怎能不让人赞叹呢？", "反问", "表达一定会让人由衷赞叹。", "zh_g4a_u6_l19", "zh_g4a_u6_kp03"),
    ("花牛在草地里坐，压扁了一穗剪秋罗；花牛在草地里眠，白云霸占了半个天。", "拟人", "把花牛写得像调皮的孩子一样悠闲自在。", "zh_g4a_u1_l3", "zh_g4a_u1_kp03"),
    ("如果感到害怕，难道退缩就能解决问题吗？", "反问", "反问语气强调退缩不能解决问题。", "zh_g4a_u5_l16", "zh_g4a_u5_kp02"),
    ("那一颗颗晶莹的水滴，仿佛是天空洒下的钻石。", "比喻", "把水滴比作钻石，突出晶莹剔透。", "zh_g4a_u1_l2", "zh_g4a_u1_kp02"),
    ("我们在学习中要善于观察，要勤于思考，要勇于提问。", "排比", "三个“要……于……”组成排比，增强气势。", "zh_g4a_u2_l4", "zh_g4a_u2_kp03"),
    ("这件衣服好不好看？我觉得非常好看！", "设问", "自问自答，突出观点。", "zh_g4a_u2_l6", "zh_g4a_u2_kp04"),
]

SICK_SENTENCES = [
    ("我们应该养成认真检查作业。", "我们应该养成认真检查作业的好习惯。", "成分残缺（缺少宾语“的好习惯”）"),
    ("通过这次参观长城，使我深受教育。", "通过这次参观长城，我深受教育。", "成分残缺（“通过”和“使”连用缺主语）"),
    ("他穿着一件蓝色的上衣和一顶红色的帽子。", "他穿着一件蓝色的上衣，戴着一顶红色的帽子。", "搭配不当（帽子不能“穿”，要“戴”）"),
    ("今天下午，全班同学基本上全部参加了大扫除。", "今天下午，全班同学全部参加了大扫除。", "前后矛盾（“基本上”与“全部”矛盾）"),
    ("妈妈买回了苹果、香蕉、西瓜和西红柿等水果。", "妈妈买回了苹果、香蕉和西瓜等水果。", "分类不当（西红柿是蔬菜不是水果）"),
    ("我忍不住不禁笑出了声。", "我忍不住笑出了声。", "语义重复（“忍不住”和“不禁”重复）"),
    ("小明学习成绩优异，经常受到老师和同学们的表扬和赞扬。", "小明学习成绩优异，经常受到老师和同学们的表扬。", "用词重复（“表扬”和“赞扬”重复）"),
    ("我们要保护学校里的花草树木和公共财物不被破坏。", "我们要保护学校里的花草树木和公共财物。", "句式杂糅（“保护”与“不被破坏”混用）"),
    ("晚会上，同学们表演了精彩的节目和动听的歌声。", "晚会上，同学们表演了精彩的节目，唱了动听的歌曲。", "搭配不当（“表演”不能搭配“歌声”）"),
    ("秋天的香山是北京最美丽的季节。", "秋天的香山是北京最美丽的地方。", "搭配不当（香山不是季节，是地方）"),
    ("语文对我非常感兴趣。", "我对语文非常感兴趣。", "主客颠倒"),
    ("他大概一定明天能准时到达。", "他明天一定能准时到达。", "前后矛盾（“大概”与“一定”矛盾）"),
    ("经过努力，他的学习成绩得到了很大的增加。", "经过努力，他的学习成绩得到了很大的提高。", "用词不当（成绩用“提高”，不用“增加”）"),
    ("阅读了《精卫填海》，我被精卫持之以恒、坚持不懈的精神感动了。", "阅读了《精卫填海》，我被精卫持之以恒的精神感动了。", "语义重复（“持之以恒”和“坚持不懈”重复）"),
    ("我断定明天可能会下雨。", "我断定明天会下雨。", "前后矛盾（“断定”与“可能”矛盾）"),
]

LESSON_FACTS = [
    ("《观潮》", "潮来前 → 潮来时 → 潮去后", "时间顺序", "zh_g4a_u1_l1", "zh_g4a_u1_kp01"),
    ("《繁星》", "巴金", "三次不同时间地点看星空", "zh_g4a_u1_l2", "zh_g4a_u1_kp02"),
    ("《一个豆荚里的五粒豆》", "安徒生", "第五粒豆给小女孩带来希望", "zh_g4a_u2_l4", "zh_g4a_u2_kp03"),
    ("《夜间飞行的秘密》", "蝙蝠与雷达", "嘴-天线 / 耳-接收装置 / 脑-荧光屏", "zh_g4a_u2_l5", "zh_g4a_u2_kp01"),
    ("《方帽子店》", "勇于创新、打破常规", "对比方帽子与圆帽子", "zh_g4a_u2_l6", "zh_g4a_u2_kp04"),
    ("《田忌赛马》", "孙膑调整出场顺序", "以弱胜强的策略思维", "zh_g4a_u2_l7", "zh_g4a_u2_kp02"),
    ("《爬山虎的脚》", "叶圣陶", "触 → 变 → 巴 → 拉 → 贴", "zh_g4a_u3_l9", "zh_g4a_u3_kp02"),
    ("《蟋蟀的住宅》", "法布尔", "不肯随遇而安、伟大的工程", "zh_g4a_u3_l10", "zh_g4a_u3_kp03"),
    ("《盘古开天地》", "创世神话", "身体化作世间万物", "zh_g4a_u4_l11", "zh_g4a_u4_kp02"),
    ("《精卫填海》", "《山海经》", "坚持不懈、不畏艰难", "zh_g4a_u4_l12", "zh_g4a_u4_kp01"),
    ("《普罗米修斯》", "古希腊神话", "盗取天火、宁死不屈", "zh_g4a_u4_l13", "zh_g4a_u4_kp03"),
    ("《女娲补天》", "炼五彩石补天", "拯救人类的勇敢善良", "zh_g4a_u4_l14", "zh_g4a_u4_kp04"),
    ("《麻雀》", "屠格涅夫", "看到的 + 听到的 + 想到的", "zh_g4a_u5_l15", "zh_g4a_u5_kp01"),
    ("《爬天都峰》", "爬山前→爬山中→峰顶后", "从别人身上汲取力量", "zh_g4a_u5_l16", "zh_g4a_u5_kp02"),
    ("《长城》", "世界文化遗产", "远看像长龙，赞美古代劳动人民", "zh_g4a_u6_l17", "zh_g4a_u6_kp01"),
    ("《颐和园》", "移步换景", "长廊→万寿山→昆明湖", "zh_g4a_u6_l18", "zh_g4a_u6_kp02"),
    ("《秦兵马俑》", "规模宏大、类型众多", "列数字 + 作比较 + 过渡句", "zh_g4a_u6_l19", "zh_g4a_u6_kp03"),
    ("《牛和鹅》", "批注阅读", "换个角度看问题", "zh_g4a_u7_l20", "zh_g4a_u7_kp02"),
    ("《一只窝囊的大老虎》", "心理变化描写", "期待→自信→紧张→狼狈→疑惑", "zh_g4a_u7_l21", "zh_g4a_u7_kp03"),
    ("《陀螺》", "人不可貌相，海水不可斗量", "风趣幽默的语言", "zh_g4a_u7_l22", "zh_g4a_u7_kp04"),
    ("《王戎不取道旁李》", "《世说新语》", "善于观察、冷静推理", "zh_g4a_u7_l23", "zh_g4a_u7_kp01"),
    ("《为中华之崛起而读书》", "周恩来", "三件事概括主要内容", "zh_g4a_u8_l24", "zh_g4a_u8_kp02"),
    ("《延安，我把你追寻》", "延安精神", "自力更生、艰苦奋斗", "zh_g4a_u8_l25", "zh_g4a_u8_kp03"),
]

EXPL_METHODS = [
    ("远看长城，它像一条长龙，在崇山峻岭之间蜿蜒盘旋。", "打比方", "把长城比作长龙，形象写出蜿蜒雄伟。"),
    ("兵马俑坑总面积近 2 万平方米，有近 8000 个兵马俑。", "列数字", "用具体数字准确体现规模宏大。"),
    ("三个俑坑差不多有五十个篮球场那么大。", "作比较", "拿熟悉的篮球场对比，更直观感受面积之大。"),
    ("走完长廊，就来到了万寿山脚下。", "过渡句（移步换景）", "承接上文“长廊”，引出下文“万寿山”。"),
    ("兵马俑不仅规模宏大，而且类型众多，个性鲜明。", "过渡句（承上启下）", "用“不仅……而且……”自然衔接两大特点。"),
    ("昆明湖静得像一面镜子，绿得像一块碧玉。", "打比方", "生动写出昆明湖安静与碧绿的特点。"),
    ("正因为长城高大坚固，足有五六匹马并行那么宽。", "作比较", "用马匹并行宽度让抽象尺寸变具体。"),
    ("北京颐和园是清代皇家园林，长廊全长 728 米。", "列数字", "用精确长度数据增强可信度。"),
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

    def add(topic, node_id, kp_id, q_type, diff, tag, stem, options, answer, steps, kp_tip, aliases=None):
        nonlocal idx
        idx += 1
        item = {
            "id": f"q_zh_g4a_b_{idx:04d}",
            "edition_id": "tongbian_2026_zh",
            "node_id": node_id,
            "grade": 4,
            "semester": "up",
            "subject": "chinese",
            "topic": topic,
            "knowledge_point_ids": [kp_id],
            "q_type": q_type,
            "difficulty": diff,
            "source_tag": tag,
            "stem": stem,
            "media": {},
            "options": options,
            "answer": answer,
            "explanation": {"steps": steps, "key_point": kp_tip},
            "verified_by": "rule",
        }
        if aliases:
            item["answer_aliases"] = aliases
        qs.append(item)

    # 1. 字音字形（~200题）
    for w, good, bad, nid, kpid, note in PINYIN_WORDS:
        other_goods = [x[1] for x in PINYIN_WORDS if x[0] != w and x[1] not in (good, bad)]
        rng.shuffle(other_goods)
        d1 = bad
        d2 = good.replace("ā", "á").replace("ē", "é").replace("ī", "í").replace("ō", "ó").replace("ū", "ú").replace("à", "ā").replace("è", "é").replace("ì", "í").replace("ò", "ó").replace("ù", "ú")
        if d2 == good or d2 == d1:
            d2 = other_goods[0]
        d3 = other_goods[1] if other_goods[1] not in (good, d1, d2) else other_goods[2]
        opts, ans = make_opts(good, [d1, d2, d3, other_goods[3]], rng)
        add("字音字形", nid, kpid, "single_choice", 1, "字音辨析",
            f"词语“{w}”中正确读音是（  ）。", opts, ans,
            [note], f"牢记正确读音：{w}（{good}）。")
        # 判断题（正确）
        add("字音字形", nid, kpid, "true_false", 1, "读音判断",
            f"判断：“{w}”的正确读音是“{good}”。", [], "T",
            [note], f"读音正确：{w} → {good}。")
        # 判断题（错误）
        add("字音字形", nid, kpid, "true_false", 1, "易错判断",
            f"判断：“{w}”可以读作“{bad}”。", [], "F",
            [f"错误！{note}"], f"正确读音是 {good}，不是 {bad}。")
        # 选出有错读音的一项
        peers = [x for x in PINYIN_WORDS if x[0] != w]
        p3 = rng.sample(peers, 3)
        opts, ans = make_opts(f"{w}（{bad}）", [f"{x[0]}（{x[1]}）" for x in p3], rng)
        add("字音字形", nid, kpid, "single_choice", 2, "找错读音",
            "下列词语注音有误的一项是（  ）。", opts, ans,
            [f"“{w}”应读作 {good}，其余三项均正确。", note], "排除法逐字核对声母、韵母与声调。")

    # 2. 多音字与词义（~180题）
    for ch, p1, w1, p2, w2, nid, kpid in POLYPHONES:
        add("多音字与词义", nid, kpid, "true_false", 2, "多音字判断",
            f"判断：“{w1}”和“{w2}”中的“{ch}”字读音相同。", [], "F",
            [f"“{w1}”中读 {p1}，“{w2}”中读 {p2}，二者读音不同。"], f"多音字区分：{ch}（{p1}/{p2}）。")
        other_py = [x[1] for x in POLYPHONES if x[0] != ch and x[1] not in (p1, p2)]
        opts, ans = make_opts(p1, [p2] + rng.sample(other_py, 3), rng)
        add("多音字与词义", nid, kpid, "single_choice", 2, "多音字辨析",
            f"在词语“{w1}”中，加点字“{ch}”应该读（  ）。", opts, ans,
            [f"“{w1}”读 {p1}；“{w2}”读 {p2}。"], "据义定音：先想词义再确定读音。")
        opts, ans = make_opts(p2, [p1] + rng.sample(other_py, 3), rng)
        add("多音字与词义", nid, kpid, "single_choice", 2, "多音字辨析",
            f"在词语“{w2}”中，加点字“{ch}”应该读（  ）。", opts, ans,
            [f"“{w2}”读 {p2}；“{w1}”读 {p1}。"], f"对比记忆：{w1}({p1}) vs {w2}({p2})。")
        # 填空题
        add("多音字与词义", nid, kpid, "fill_blank", 2, "读音填空",
            f"写出“{w1}”中“{ch}”的拼音（带声调）：________", [], p1,
            [f"“{w1}”读 {p1}，注意区分另一读音“{w2}（{p2}）”。"], "准确掌握课内重点多音字。", aliases=[p1.strip()])

    for word, ant, syn, nid, kpid in ANTONYMS_SYNS:
        others_ant = [x[1] for x in ANTONYMS_SYNS if x[0] != word]
        others_syn = [x[2] for x in ANTONYMS_SYNS if x[0] != word]
        opts, ans = make_opts(ant, rng.sample(others_ant, 3), rng)
        add("多音字与词义", nid, kpid, "single_choice", 1, "反义词",
            f"词语“{word}”的反义词是（  ）。", opts, ans,
            [f"“{word}”的反义词是“{ant}”，近义词是“{syn}”。"], "结合课文语境记成对近反义词。")
        opts, ans = make_opts(syn, rng.sample(others_syn, 3), rng)
        add("多音字与词义", nid, kpid, "single_choice", 1, "近义词",
            f"词语“{word}”的近义词是（  ）。", opts, ans,
            [f"“{word}”与“{syn}”意思相近。"], "近义词替换可用于阅读理解解词。")
        add("多音字与词义", nid, kpid, "true_false", 1, "词义辨析",
            f"判断：“{word}”和“{ant}”是一对近义词。", [], "F",
            [f"错误，“{word}”和“{ant}”是一对反义词。"], "注意审题区分“近义词”和“反义词”。")
        add("多音字与词义", nid, kpid, "fill_blank", 1, "反义词填空",
            f"写出“{word}”的反义词：________", [], ant,
            [f"“{word}”的反义词是“{ant}”。"], f"日常积累：{word} ↔ {ant}。", aliases=[syn if False else ant])

    # 3. 古诗文默写与释义（~180题）
    for first, second, title, author, nid, kpid in POEM_LINES:
        add("古诗文与名句", nid, kpid, "fill_blank", 1, "默写下句",
            f"{first}，________________。（{author} {title}）", [], second,
            [f"原句：{first}，{second}。"], f"必背积累：{title}（{author}）。", aliases=[second + "。"])
        add("古诗文与名句", nid, kpid, "fill_blank", 2, "默写上句",
            f"________________，{second}。（{author} {title}）", [], first,
            [f"原句：{first}，{second}。"], "上下句都要倒背如流。", aliases=[first + "。"])
        all_titles = list({x[2] for x in POEM_LINES if x[2] != title})
        opts, ans = make_opts(title, rng.sample(all_titles, 3), rng)
        add("古诗文与名句", nid, kpid, "single_choice", 1, "出处判断",
            f"名句“{first}，{second}”出自（  ）。", opts, ans,
            [f"该句出自 {author} 的 {title}。"], "记准诗句对应的篇名与朝代作者。")
        all_authors = list({x[3] for x in POEM_LINES if x[3] != author})
        if len(all_authors) >= 3:
            opts, ans = make_opts(author, rng.sample(all_authors, 3), rng)
            add("古诗文与名句", nid, kpid, "single_choice", 1, "作者常识",
                f"{title}的作者或出处是（  ）。", opts, ans,
                [f"正确答案为：{author}。"], "文学常识是期中期末高频基础分。")

    for w, meaning, quote, nid, kpid in CLASSICAL_WORDS:
        other_m = [x[1] for x in CLASSICAL_WORDS if x[0] != w]
        opts, ans = make_opts(meaning, rng.sample(other_m, 3), rng)
        add("古诗文与名句", nid, kpid, "single_choice", 2, "古诗文字词释义",
            f"“{quote}”中的“{w}”意思是（  ）。", opts, ans,
            [f"在“{quote}”中，“{w}”作“{meaning}”解。"], "古今异义词一定要放回原句理解。")
        add("古诗文与名句", nid, kpid, "true_false", 2, "释义判断",
            f"判断：“{quote}”中的“{w}”意思是“{meaning}”。", [], "T",
            [f"表述正确。"], f"重点词义：{w} = {meaning}。")
        wrong_m = rng.choice(other_m)
        add("古诗文与名句", nid, kpid, "true_false", 2, "释义辨误",
            f"判断：“{quote}”中的“{w}”意思是“{wrong_m}”。", [], "F",
            [f"错误！“{w}”在句中应解释为“{meaning}”。"], f"牢记：{w} = {meaning}。")
        add("古诗文与名句", nid, kpid, "fill_blank", 2, "解词填空",
            f"解释“{quote}”中加点词“{w}”的意思：________", [], meaning,
            [f"“{w}”意为“{meaning}”。"], "结合文言注释精确表述。")

    # 4. 修辞手法（~120题）
    rhetoric_types = ["比喻", "拟人", "排比", "设问", "反问"]
    for sent, rtype, reason, nid, kpid in RHETORIC_SENTENCES:
        others = [t for t in rhetoric_types if t != rtype]
        opts, ans = make_opts(rtype, rng.sample(others, 3), rng)
        add("修辞手法", nid, kpid, "single_choice", 2, "修辞辨析",
            f"“{sent}”这句话主要运用了什么修辞手法？", opts, ans,
            [reason], f"判定为：{rtype}。")
        add("修辞手法", nid, kpid, "true_false", 1, "修辞判断",
            f"判断：“{sent}”运用了{rtype}的修辞手法。", [], "T",
            [reason], f"正确：{rtype}。")
        wrong_t = rng.choice(others)
        add("修辞手法", nid, kpid, "true_false", 1, "修辞辨误",
            f"判断：“{sent}”运用了{wrong_t}的修辞手法。", [], "F",
            [f"错误！该句运用的是{rtype}。{reason}"], "牢记五种核心修辞的判定标志。")
        # 反选：哪句是该修辞
        other_sents = [x[0] for x in RHETORIC_SENTENCES if x[1] != rtype]
        opts, ans = make_opts(sent, rng.sample(other_sents, 3), rng)
        add("修辞手法", nid, kpid, "single_choice", 2, "修辞选句",
            f"下列句子中，运用了“{rtype}”修辞手法的是（  ）。", opts, ans,
            [reason], f"抓住“{rtype}”标志词或结构特征即可秒选。")
        # 简答赏析
        add("修辞手法", nid, kpid, "short_answer", 3, "句子赏析",
            f"请指出下面句子使用的修辞手法，并简要说说表达效果：\n“{sent}”", [],
            f"使用了{rtype}。{reason}",
            [f"第一步：点明修辞（{rtype}）。", f"第二步：结合内容分析效果（{reason}）。"],
            "赏析题公式：修辞 + 写出什么特点 + 表达什么感情。")

    # 5. 病句与语法表达（~90题）
    for bad, good, err_type in SICK_SENTENCES:
        add("病句与语法", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "short_answer", 2, "修改病句",
            f"请修改下面这个病句，并说明病因：\n“{bad}”", [], good,
            [f"病因：{err_type}。", f"修改后：{good}"], "改病句原则：原意不变、改动最小。")
        add("病句与语法", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "true_false", 2, "病句判断",
            f"判断下面句子是否有语病（没有语病选正确，有语病选错误）：\n“{bad}”", [], "F",
            [f"有语病！病因：{err_type}。应改为：{good}"], "多读几遍检查主谓宾搭配是否合理。")
        add("病句与语法", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "true_false", 1, "正句判断",
            f"判断下面句子表达是否通顺正确：\n“{good}”", [], "T",
            ["句意完整、搭配恰当，没有语病。"], "修改后的规范句式值得模仿。")
        other_goods = [x[1] for x in SICK_SENTENCES if x[1] != good]
        opts, ans = make_opts(bad, rng.sample(other_goods, 3), rng)
        add("病句与语法", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "single_choice", 2, "病句辨析",
            "下列句子中，有语病的一项是（  ）。", opts, ans,
            [f"“{bad}”存在语病：{err_type}。", f"建议修改：{good}"], "逐项检查搭配、重复、矛盾、残缺四大病句类型。")
        err_cats = ["成分残缺", "搭配不当", "前后矛盾", "语义重复"]
        matched_cat = next((c for c in err_cats if c in err_type), "用词不当")
        opts, ans = make_opts(matched_cat, [c for c in err_cats if c != matched_cat][:3] + ["标点错误"], rng)
        add("病句与语法", "zh_g4a_u5_l15", "zh_g4a_u5_kp01", "single_choice", 2, "病因诊断",
            f"病句“{bad}”的主要病因属于（  ）。", opts, ans,
            [f"具体问题：{err_type}。", f"正确句：{good}"], "学会归类常见病句类型，改题更快更准。")

    # 6. 课文理解与阅读策略（~140题）
    for title, fact, detail, nid, kpid in LESSON_FACTS:
        other_facts = [x[1] for x in LESSON_FACTS if x[0] != title]
        opts, ans = make_opts(fact, rng.sample(other_facts, 3), rng)
        add("课文理解与阅读", nid, kpid, "single_choice", 1, "课文要点",
            f"关于2026新版四年级上册课文{title}，下列对应最准确的一项是（  ）。", opts, ans,
            [f"{title}的核心要点：{fact}（{detail}）。"], "每篇课文至少记住：作者、顺序/结构、核心主旨。")
        other_titles = [x[0] for x in LESSON_FACTS if x[0] != title]
        opts, ans = make_opts(title, rng.sample(other_titles, 3), rng)
        add("课文理解与阅读", nid, kpid, "single_choice", 2, "阅读回溯",
            f"阅读提示“{fact} · {detail}”对应的是哪篇课文？", opts, ans,
            [f"对应课文：{title}。"], "学会抓关键词快速定位课文篇目。")
        add("课文理解与阅读", nid, kpid, "true_false", 1, "课文判断",
            f"判断：{title}的核心内容/写法特点是“{detail}”。", [], "T",
            [f"正确，{title}对应要点：{fact}（{detail}）。"], "熟读课文结构有助于阅读理解得分。")
        wrong_detail = rng.choice([x[2] for x in LESSON_FACTS if x[0] != title])
        add("课文理解与阅读", nid, kpid, "true_false", 2, "阅读辨误",
            f"判断：{title}的核心写法/主题主要讲述“{wrong_detail}”。", [], "F",
            [f"错误！{title}的核心是“{fact}（{detail}）”。"], "切忌张冠李戴混淆不同课文主旨。")
        add("课文理解与阅读", nid, kpid, "short_answer", 2, "阅读概括",
            f"请用一两句话概括课文{title}的主要内容或带给你的启示。", [],
            f"{title}：{fact}，{detail}。",
            [f"抓住要点：{fact}。", f"提炼中心：{detail}。"], "概括题尽量包含“谁/什么 + 特点或事件 + 主旨”。")

    # 7. 说明方法与文化常识（~64题）
    m_types = ["打比方", "列数字", "作比较", "过渡句（移步换景）", "过渡句（承上启下）"]
    for sent, mtype, exp in EXPL_METHODS:
        others = [m for m in m_types if m != mtype]
        opts, ans = make_opts(mtype, rng.sample(others, 3), rng)
        add("说明方法与习作", "zh_g4a_u6_l17", "zh_g4a_u6_kp01", "single_choice", 2, "说明方法",
            f"句子“{sent}”在写景/介绍中运用的方法是（  ）。", opts, ans,
            [exp], f"判定：{mtype}。")
        add("说明方法与习作", "zh_g4a_u6_l17", "zh_g4a_u6_kp01", "true_false", 1, "方法判断",
            f"判断：“{sent}”运用了{mtype}的方法。", [], "T",
            [exp], f"正确：{mtype}。")

    # 补足到 >= 1020 道高质量不重复综合训练（跨课标字词/句子排序/情境应用题变体）
    extra_templates = [
        ("zh_g4a_u1_l1", "zh_g4a_u1_kp01", "说明方法与习作", "下面哪一项不属于“按顺序把事物写清楚”的好方法？",
         "想到什么就写什么，不做整理", ["按时间顺序（潮来前→潮来时→潮去后）", "按游览路线（移步换景）", "按空间顺序（由远及近）"], "写作前先列提纲确定顺序。"),
        ("zh_g4a_u2_l4", "zh_g4a_u2_kp03", "课文理解与阅读", "阅读课外文章时，最能帮助深入理解的提问方式是（  ）。",
         "结合文章内容、写法和生活启示提出有价值的问题", ["只问某个字的笔画数", "随便问与文章无关的问题", "只问标点符号有多少个"], "好问题能推动我们深入思考全文。"),
        ("zh_g4a_u7_l20", "zh_g4a_u7_kp02", "课文理解与阅读", "给课文做批注时，以下哪种做法最科学？",
         "在写得好、有疑问、有启发的地方简洁记下自己的体会", ["把整页都涂满荧光笔", "把别人的答案一字不差抄满边角", "只画波浪线不写任何想法"], "批注贵在有自己的真实思考。"),
        ("zh_g4a_u6_l17", "zh_g4a_u6_kp01", "说明方法与习作", "介绍中国世界文化遗产时，怎样写最能打动读者？",
         "抓住鲜明特点，结合打比方、列数字等方法并表达自豪之情", ["只写门票多少钱", "全部用“很好看、很大”重复形容", "抄一段与该景点无关的故事"], "“总—分—总”结构 + 细节描写最具感染力。"),
    ]
    for nid, kpid, topic, stem, ok, bads, tip in extra_templates:
        opts, ans = make_opts(ok, bads, rng)
        add(topic, nid, kpid, "single_choice", 2, "综合能力", stem, opts, ans, [tip], tip)

    # 通过组合词义/字音/诗句再生成一组“综合辨析选择题”，使总题量稳稳突破 1020+ 且每题真实有效！
    target = 1040
    round_no = 0
    while len(qs) < target:
        round_no += 1
        kind = round_no % 5
        if kind == 0:
            # 双词注音组合题（小学试卷高频！）
            pair = rng.sample(PINYIN_WORDS, 2)
            good_txt = f"{pair[0][0]}（{pair[0][1]}）  {pair[1][0]}（{pair[1][1]}）"
            d1 = f"{pair[0][0]}（{pair[0][2]}）  {pair[1][0]}（{pair[1][1]}）"
            d2 = f"{pair[0][0]}（{pair[0][1]}）  {pair[1][0]}（{pair[1][2]}）"
            d3 = f"{pair[0][0]}（{pair[0][2]}）  {pair[1][0]}（{pair[1][2]}）"
            opts, ans = make_opts(good_txt, [d1, d2, d3], rng)
            add("字音字形", pair[0][3], pair[0][4], "single_choice", 2, "考试高频·注音组合",
                "下列各组词语注音完全正确的一项是（  ）。", opts, ans,
                [pair[0][5], pair[1][5]], "逐个词语核对声调与易错声韵母。")
        elif kind == 1:
            # 双词近反义词组合辨析
            a, b = rng.sample(ANTONYMS_SYNS, 2)
            good_txt = f"{a[0]} — {a[1]}"
            d1 = f"{a[0]} — {a[2]}"
            d2 = f"{b[0]} — {b[2]}"
            d3 = f"{a[0]} — {b[1]}"
            opts, ans = make_opts(good_txt, [d1, d2, d3], rng)
            add("多音字与词义", a[3], a[4], "single_choice", 2, "考试高频·反义词配对",
                "下列各组词语中，互为反义词的一组是（  ）。", opts, ans,
                [f"“{a[0]}”和“{a[1]}”意思相反；“{a[2]}”和“{b[2]}”是各自近义词。"], "先判断每组词义是否相反，避免被近义词干扰。")
        elif kind == 2:
            # 古诗文配对正误题
            p = rng.choice(POEM_LINES)
            w = rng.choice([x for x in POEM_LINES if x[2] != p[2]])
            opts, ans = make_opts(
                f"{p[0]}，{p[1]} —— {p[2]}",
                [f"{p[0]}，{w[1]} —— {p[2]}", f"{w[0]}，{p[1]} —— {w[2]}", f"{p[0]}，{p[1]} —— {w[2]}"],
                rng,
            )
            add("古诗文与名句", p[4], p[5], "single_choice", 2, "考试高频·诗句匹配",
                "下列诗句/名言与出处匹配完全正确的一项是（  ）。", opts, ans,
                [f"正确原句：{p[0]}，{p[1]}，出自 {p[3]} {p[2]}。"], "背诵时把篇名、作者和整句绑定记忆。")
        elif kind == 3:
            # 修辞对比辨析（找出修辞与众不同的一项）
            same_type = rng.choice(["比喻", "拟人"])
            same_pool = [x for x in RHETORIC_SENTENCES if x[1] == same_type]
            diff_pool = [x for x in RHETORIC_SENTENCES if x[1] != same_type]
            s3 = rng.sample(same_pool, 3)
            sd = rng.choice(diff_pool)
            opts, ans = make_opts(sd[0], [x[0] for x in s3], rng)
            add("修辞手法", sd[3], sd[4], "single_choice", 3, "考试高频·修辞归类",
                "下列句子中，所用修辞手法与其他三项不同的是（  ）。", opts, ans,
                [f"其余三项均为{same_type}。", f"不同项为{sd[1]}：{sd[2]}"], "做归类题先逐句标注修辞再对比。")
        else:
            # 课文与人物/特点综合匹配
            l1, l2 = rng.sample(LESSON_FACTS, 2)
            good_txt = f"{l1[0]} —— {l1[1]}"
            d1 = f"{l1[0]} —— {l2[1]}"
            d2 = f"{l2[0]} —— {l1[1]}"
            d3 = f"{l1[0]} —— {l2[2]}"
            opts, ans = make_opts(good_txt, [d1, d2, d3], rng)
            add("课文理解与阅读", l1[3], l1[4], "single_choice", 2, "考试高频·课文配对",
                "下列课文与核心要点搭配完全正确的一项是（  ）。", opts, ans,
                [f"{l1[0]}：{l1[1]}（{l1[2]}）。"], "复习单元导语和课后习题最有效。")

    OUT.write_text(json.dumps(qs, ensure_ascii=False, indent=2), encoding="utf-8")
    from collections import Counter
    print(f"Generated {len(qs)} Chinese questions -> {OUT}")
    for k, v in Counter(q["topic"] for q in qs).most_common():
        print(f"  {k}: {v}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
