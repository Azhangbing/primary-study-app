import 'dart:math';

import '../../models/study_models.dart';

/// 离线参数化数学出题器（对齐 2026 新版四年级上册，8 大题型保证答案 100% 精确）。
class MathGenerator {
  static final Random _rng = Random();

  static List<QuestionItem> generateG4aSet({int count = 15, int? difficulty}) {
    final result = <QuestionItem>[];
    final builders = <QuestionItem Function(int idx)>[
      _mul3x2,
      _flatAngle,
      _rightAngle,
      _roundToTenThousand,
      _priceModel,
      _priceCountModel,
      _speedModel,
      _chickenRabbit,
    ];
    for (var i = 0; i < count; i++) {
      final b = builders[i % builders.length];
      final q = b(i);
      if (difficulty == null || difficulty == 0 || q.difficulty == difficulty) {
        result.add(q);
      } else {
        // 如果筛选了特定难度，优先返回匹配该难度的题型
        result.add(_byDifficulty(difficulty, i));
      }
    }
    result.shuffle(_rng);
    return result;
  }

  static QuestionItem _byDifficulty(int diff, int idx) {
    if (diff == 1) {
      return [_flatAngle, _rightAngle, _roundToTenThousand][_rng.nextInt(3)](idx);
    }
    if (diff == 3) {
      return _chickenRabbit(idx);
    }
    return [_mul3x2, _priceModel, _priceCountModel, _speedModel][_rng.nextInt(4)](idx);
  }

  static QuestionItem _mul3x2(int idx) {
    final a = 112 + _rng.nextInt(280);
    final b = 12 + _rng.nextInt(37);
    final ans = a * b;
    final ones = b % 10;
    final tens = (b ~/ 10) * 10;
    return QuestionItem(
      id: 'gen_mul_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u3_l1',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '三位数乘两位数',
      knowledgePointIds: const ['math_g4a_u3_kp01'],
      qType: 'fill_blank',
      difficulty: 2,
      sourceTag: '随机竖式计算·自动验算',
      stem: '竖式计算：$a × $b = ________',
      media: const {},
      options: const [],
      answer: '$ans',
      answerAliases: const [],
      explanation: {
        'steps': [
          '先算 $a × $ones = ${a * ones}',
          '再算 $a × $tens = ${a * tens}',
          '相加得 ${a * ones} + ${a * tens} = $ans',
        ],
        'key_point': '三位数乘两位数分步相乘，注意十位乘得的积末位对齐十位。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _flatAngle(int idx) {
    final a1 = 25 + _rng.nextInt(125);
    final a2 = 180 - a1;
    final opts = <int>{
      a2,
      (a2 + 10).clamp(1, 179),
      (a2 - 10).clamp(1, 179),
      (90 - a1).abs() == 0 ? 45 : (90 - a1).abs(),
    };
    while (opts.length < 4) {
      opts.add(20 + _rng.nextInt(140));
    }
    final optList = opts.toList()..shuffle(_rng);
    const keys = ['A', 'B', 'C', 'D'];
    final correctKey = keys[optList.indexOf(a2)];

    return QuestionItem(
      id: 'gen_ang_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u2_l1',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '角的度量与分类',
      knowledgePointIds: const ['math_g4a_u2_kp01'],
      qType: 'single_choice',
      difficulty: 1,
      sourceTag: '随机·平角互补',
      stem: '∠1 和 ∠2 拼成一个平角，已知 ∠1 = $a1°，那么 ∠2 是（  ）度。',
      media: const {},
      options: [
        for (var i = 0; i < 4; i++)
          QuestionOption(key: keys[i], text: '${optList[i]}°'),
      ],
      answer: correctKey,
      answerAliases: const [],
      explanation: {
        'steps': [
          '平角的度数是 180°。',
          '∠2 = 180° - $a1° = $a2°。',
        ],
        'key_point': '平角等于 180°。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _rightAngle(int idx) {
    final a1 = 15 + _rng.nextInt(60);
    final a2 = 90 - a1;
    final opts = <int>{a2, a2 + 10, (a2 - 10).clamp(5, 85), 180 - a1};
    while (opts.length < 4) {
      opts.add(10 + _rng.nextInt(70));
    }
    final optList = opts.toList()..shuffle(_rng);
    const keys = ['A', 'B', 'C', 'D'];
    return QuestionItem(
      id: 'gen_rang_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u2_l1',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '角的度量与分类',
      knowledgePointIds: const ['math_g4a_u2_kp01'],
      qType: 'single_choice',
      difficulty: 1,
      sourceTag: '随机·直角互余',
      stem: '∠1 和 ∠2 拼成一个直角，已知 ∠1 = $a1°，那么 ∠2 是（  ）度。',
      media: const {},
      options: [
        for (var i = 0; i < 4; i++)
          QuestionOption(key: keys[i], text: '${optList[i]}°'),
      ],
      answer: keys[optList.indexOf(a2)],
      answerAliases: const [],
      explanation: {
        'steps': ['直角的度数是 90°。', '∠2 = 90° - $a1° = $a2°。'],
        'key_point': '拼成直角用 90° 减去已知角。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _roundToTenThousand(int idx) {
    final wan = 2 + _rng.nextInt(8);
    final qian = _rng.nextInt(10);
    final rest = 100 + _rng.nextInt(899);
    final numVal = wan * 10000 + qian * 1000 + rest;
    final rounded = qian >= 5 ? wan + 1 : wan;
    return QuestionItem(
      id: 'gen_round_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u1_l2',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '近似数与比较',
      knowledgePointIds: const ['math_g4a_u1_kp02'],
      qType: 'fill_blank',
      difficulty: 1,
      sourceTag: '随机·四舍五入近似数',
      stem: '$numVal 省略万位后面的尾数约是 ________ 万。',
      media: const {},
      options: const [],
      answer: '$rounded',
      answerAliases: ['$rounded万'],
      explanation: {
        'steps': [
          '省略万位尾数只看千位数字：$qian。',
          qian >= 5 ? '$qian ≥ 5，向万位进 1，约是 $rounded 万。' : '$qian < 5，直接舍去尾数，约是 $rounded 万。',
        ],
        'key_point': '四舍五入求万位近似数只看千位。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _priceModel(int idx) {
    final unitPrice = 3 + _rng.nextInt(8);
    final packSize = [4, 5, 6, 8, 10][_rng.nextInt(5)];
    final packTotal = unitPrice * packSize;
    final buy = 2 + _rng.nextInt(7);
    final ans = unitPrice * buy;
    return QuestionItem(
      id: 'gen_price_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u4_l2',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '总价模型',
      knowledgePointIds: const ['math_g4a_u4_kp01'],
      qType: 'fill_blank',
      difficulty: 2,
      sourceTag: '2026新增单元·总价模型',
      stem: '一包铅笔有 $packSize 支，共卖 $packTotal 元。买 $buy 支同样的铅笔需要 ________ 元。',
      media: const {},
      options: const [],
      answer: '$ans',
      answerAliases: ['$ans元'],
      explanation: {
        'steps': [
          '先求单价：$packTotal ÷ $packSize = $unitPrice（元/支）。',
          '再求总价：$unitPrice × $buy = $ans（元）。',
        ],
        'key_point': '总价 = 单价 × 数量。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _priceCountModel(int idx) {
    final unitPrice = 6 + _rng.nextInt(12);
    final count = 4 + _rng.nextInt(9);
    final total = unitPrice * count;
    return QuestionItem(
      id: 'gen_pcnt_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u4_l2',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '总价模型',
      knowledgePointIds: const ['math_g4a_u4_kp01'],
      qType: 'fill_blank',
      difficulty: 2,
      sourceTag: '2026新增单元·求数量',
      stem: '每本练习册 $unitPrice 元，拿 $total 元最多可以买 ________ 本。',
      media: const {},
      options: const [],
      answer: '$count',
      answerAliases: ['$count本'],
      explanation: {
        'steps': ['数量 = 总价 ÷ 单价 = $total ÷ $unitPrice = $count（本）。'],
        'key_point': '已知总价和单价求数量用除法。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _speedModel(int idx) {
    final speed = [55, 60, 65, 70, 75, 80][_rng.nextInt(6)];
    final hours = 2 + _rng.nextInt(5);
    final ans = speed * hours;
    return QuestionItem(
      id: 'gen_speed_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u4_l3',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '路程模型',
      knowledgePointIds: const ['math_g4a_u4_kp02'],
      qType: 'fill_blank',
      difficulty: 2,
      sourceTag: '2026新增单元·路程模型',
      stem: '一辆汽车以 $speed 千米/时的速度行驶了 $hours 小时，一共行驶了 ________ 千米。',
      media: const {},
      options: const [],
      answer: '$ans',
      answerAliases: ['$ans千米'],
      explanation: {
        'steps': ['路程 = 速度 × 时间 = $speed × $hours = $ans（千米）。'],
        'key_point': '速度与时间单位一致时直接相乘。',
      },
      verifiedBy: 'rule',
    );
  }

  static QuestionItem _chickenRabbit(int idx) {
    final rabbits = 2 + _rng.nextInt(7);
    final chickens = 3 + _rng.nextInt(8);
    final heads = rabbits + chickens;
    final legs = rabbits * 4 + chickens * 2;
    return QuestionItem(
      id: 'gen_cr_${DateTime.now().microsecondsSinceEpoch}_$idx',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u8_l1',
      grade: 4,
      semester: 'up',
      subject: 'math',
      topic: '鸡兔同笼',
      knowledgePointIds: const ['math_g4a_u8_kp01'],
      qType: 'fill_blank',
      difficulty: 3,
      sourceTag: '假设法·鸡兔同笼',
      stem: '笼子里有鸡和兔共 $heads 个头，$legs 条腿，兔有 ________ 只。',
      media: const {},
      options: const [],
      answer: '$rabbits',
      answerAliases: ['$rabbits只'],
      explanation: {
        'steps': [
          '假设全是鸡：$heads × 2 = ${heads * 2}（条）腿。',
          '相差腿数：$legs - ${heads * 2} = ${legs - heads * 2}（条）。',
          '兔的数量：${legs - heads * 2} ÷ (4 - 2) = $rabbits（只）。',
        ],
        'key_point': '检验：$rabbits×4 + $chickens×2 = $legs（条）。',
      },
      verifiedBy: 'rule',
    );
  }
}
