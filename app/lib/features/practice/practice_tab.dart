import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/services/math_generator.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import 'practice_session_page.dart';

class _ExamSection {
  const _ExamSection({
    required this.name,
    required this.iconChar,
    required this.weight,
    required this.desc,
    required this.bg,
    required this.fg,
    required this.topics,
  });

  final String name;
  final String iconChar;
  final String weight;
  final String desc;
  final Color bg;
  final Color fg;
  final List<String> topics;
}

class PracticeTab extends StatefulWidget {
  const PracticeTab({
    super.key,
    required this.selectedSubject,
    required this.onSubjectChanged,
    required this.onDataChanged,
  });

  final String selectedSubject;
  final ValueChanged<String> onSubjectChanged;
  final VoidCallback onDataChanged;

  @override
  State<PracticeTab> createState() => PracticeTabState();
}

class PracticeTabState extends State<PracticeTab> {
  static const int _grade = 4;
  static const String _semester = 'up';

  static const Map<String, ({String icon, String tag})> _topicMeta = {
    // 语文
    '字音字形': (icon: '字', tag: '高频基础'),
    '古诗文与名句': (icon: '诗', tag: '必考默写'),
    '多音字与词义': (icon: '词', tag: '积累运用'),
    '课文理解与阅读': (icon: '读', tag: '阅读核心'),
    '修辞手法': (icon: '修', tag: '赏析考点'),
    '病句与语法': (icon: '句', tag: '综合辨析'),
    '说明方法与习作': (icon: '写', tag: '表达专项'),
    // 数学
    '三位数乘两位数': (icon: '乘', tag: '计算核心'),
    '多位数简便运算': (icon: '简', tag: '巧算拓展'),
    '角的度量与分类': (icon: '角', tag: '几何基础'),
    '总价模型': (icon: '价', tag: '数量关系'),
    '路程模型': (icon: '路', tag: '数量关系'),
    '近似数与比较': (icon: '约', tag: '数感基础'),
    '鸡兔同笼': (icon: '趣', tag: '思维拓展'),
    '平行与四边形': (icon: '形', tag: '图形性质'),
    '加法模型': (icon: '加', tag: '基础应用'),
    '条形统计图': (icon: '统', tag: '数据分析'),
    '积的变化规律': (icon: '律', tag: '计算技巧'),
    '万以上数的认识': (icon: '数', tag: '数与代数'),
    '位置与方向': (icon: '位', tag: '空间观念'),
    // 英语
    '现在进行时': (icon: 'ing', tag: '核心时态'),
    '一般现在时': (icon: '时', tag: '核心时态'),
    '核心词汇与拼写': (icon: '词', tag: '词汇基础'),
    '物主代词与单复数': (icon: '代', tag: '语法高频'),
    '情景交际与阅读': (icon: '读', tag: '理解应用'),
    '冠词 a/an': (icon: 'a', tag: '易错考点'),
    'be动词与 is/has': (icon: 'be', tag: '句型基础'),
    'There be 句型': (icon: '句', tag: '重点句型'),
  };

  static const Map<String, List<_ExamSection>> _examSections = {
    'chinese': [
      _ExamSection(
        name: '积累与运用',
        iconChar: '字',
        weight: '期末约 40–45%',
        desc: '字音字形 / 多音字 / 修辞 / 病句 / 古诗文',
        bg: Color(0xFFF1DED8),
        fg: Color(0xFF8D3322),
        topics: ['字音字形', '多音字与词义', '修辞手法', '病句与语法', '古诗文与名句'],
      ),
      _ExamSection(
        name: '阅读理解',
        iconChar: '读',
        weight: '期末约 20–25%',
        desc: '课文脉络 / 赏析品读 / 古诗理解',
        bg: Color(0xFFE6DDF0),
        fg: Color(0xFF4A3478),
        topics: ['课文理解与阅读', '古诗文与名句'],
      ),
      _ExamSection(
        name: '口语与综合',
        iconChar: '说',
        weight: '期末约 5–8%',
        desc: '情境表达与课内综合理解',
        bg: Color(0xFFEFE3C8),
        fg: Color(0xFF7D4F12),
        topics: ['课文理解与阅读'],
      ),
      _ExamSection(
        name: '习作与说明',
        iconChar: '写',
        weight: '期末约 25–30%',
        desc: '说明方法判断与段落结构',
        bg: Color(0xFFD9E8E1),
        fg: Color(0xFF1F5C45),
        topics: ['说明方法与习作'],
      ),
    ],
    'math': [
      _ExamSection(
        name: '计算专练',
        iconChar: '算',
        weight: '期末约 25–30%',
        desc: '三位数乘两位数 / 积的变化 / 简便运算',
        bg: Color(0xFFF1DED8),
        fg: Color(0xFF8D3322),
        topics: ['三位数乘两位数', '多位数简便运算', '积的变化规律'],
      ),
      _ExamSection(
        name: '解决问题',
        iconChar: '解',
        weight: '期末约 25–30%',
        desc: '加法 / 总价 / 路程 / 鸡兔同笼',
        bg: Color(0xFFE6DDF0),
        fg: Color(0xFF4A3478),
        topics: ['加法模型', '总价模型', '路程模型', '位置与方向', '鸡兔同笼'],
      ),
      _ExamSection(
        name: '基础填空',
        iconChar: '填',
        weight: '期末约 20–25%',
        desc: '万以上数的读写 / 近似数与比较',
        bg: Color(0xFFDCE5F2),
        fg: Color(0xFF23467D),
        topics: ['万以上数的认识', '近似数与比较'],
      ),
      _ExamSection(
        name: '图形与统计',
        iconChar: '图',
        weight: '期末约 15–20%',
        desc: '角的度量 / 平行与四边形 / 统计图',
        bg: Color(0xFFD9E8E1),
        fg: Color(0xFF1F5C45),
        topics: ['角的度量与分类', '平行与四边形', '条形统计图'],
      ),
    ],
    'english': [
      _ExamSection(
        name: '听力训练',
        iconChar: '听',
        weight: '期末约 30–40%',
        desc: '核心词汇听辨 / 情景问答（配朗读）',
        bg: Color(0xFFDCE5F2),
        fg: Color(0xFF23467D),
        topics: ['核心词汇与拼写', '情景交际与阅读'],
      ),
      _ExamSection(
        name: '语法与时态',
        iconChar: '时',
        weight: '单选高频考点',
        desc: '一般现在时 / 现在进行时 / There be',
        bg: Color(0xFFD9E8E1),
        fg: Color(0xFF1F5C45),
        topics: ['一般现在时', '现在进行时', 'There be 句型', 'be动词与 is/has', '物主代词与单复数'],
      ),
      _ExamSection(
        name: '语音与词汇',
        iconChar: '词',
        weight: '拼写与冠词',
        desc: '重点词拼写 / a 与 an 辨析',
        bg: Color(0xFFEFE3C8),
        fg: Color(0xFF7D4F12),
        topics: ['核心词汇与拼写', '冠词 a/an'],
      ),
      _ExamSection(
        name: '交际与阅读',
        iconChar: '读',
        weight: '问答与短文',
        desc: '对话补全与短文细节判断',
        bg: Color(0xFFE6DDF0),
        fg: Color(0xFF4A3478),
        topics: ['情景交际与阅读'],
      ),
    ],
  };

  static const List<Color> _unitBarColors = [
    Color(0xFF9B3926),
    Color(0xFF23467D),
    Color(0xFF1F5B45),
    Color(0xFF9A5A14),
    Color(0xFF4E3582),
    Color(0xFF1D5C75),
  ];

  String _tab = 'topics'; // topics | exam | unit
  List<({String topic, int count})> _topics = const [];
  Map<String, ({int attempts, int correct})> _topicStats = const {};
  List<CurriculumNode> _allNodes = const [];
  List<CurriculumNode> _units = const [];
  Map<String, int> _qCountsByNode = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant PracticeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSubject != widget.selectedSubject) {
      reload();
    }
  }

  Future<void> reload() async {
    final subject = widget.selectedSubject;
    final topics = await LocalDb.instance.getTopicsBySubject(
      grade: _grade,
      semester: _semester,
      subject: subject,
    );
    final topicStats = await LocalDb.instance.getTopicStatsBySubject(
      grade: _grade,
      semester: _semester,
      subject: subject,
    );
    final nodes = await LocalDb.instance.getCurriculumNodes(
      grade: _grade,
      semester: _semester,
      subject: subject,
    );
    final qCounts = await LocalDb.instance.getQuestionCountByNode();

    if (mounted) {
      setState(() {
        _topics = topics;
        _topicStats = topicStats;
        _allNodes = nodes;
        _units = nodes.where((n) => n.nodeType == 'unit').toList();
        _qCountsByNode = qCounts;
        _loading = false;
      });
    }
  }

  int _unitQuestionCount(String unitId) {
    final children = _allNodes.where((n) => n.parentId == unitId);
    return children.fold<int>(
      _qCountsByNode[unitId] ?? 0,
      (sum, l) => sum + (_qCountsByNode[l.id] ?? 0),
    );
  }

  Future<void> _launchSheet({
    required String title,
    required String mode,
    List<String>? topics,
    String? unitId,
    int defaultCount = 20,
    bool defaultBulkOnly = false,
  }) async {
    final style = SubjectStyle.of(widget.selectedSubject);
    bool curatedFirst = true;
    bool bulkOnly = defaultBulkOnly;
    int selectedCount = defaultCount;
    int difficulty = 0;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text(
                            '关闭',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '题目来源',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _SheetOptionChip(
                          label: '精选题优先',
                          selected: curatedFirst && !bulkOnly,
                          style: style,
                          onTap: () => setSheetState(() {
                            curatedFirst = true;
                            bulkOnly = false;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _SheetOptionChip(
                          label: '全题库随机',
                          selected: !curatedFirst && !bulkOnly,
                          style: style,
                          onTap: () => setSheetState(() {
                            curatedFirst = false;
                            bulkOnly = false;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _SheetOptionChip(
                          label: '速练池',
                          selected: bulkOnly,
                          style: style,
                          onTap: () => setSheetState(() {
                            bulkOnly = true;
                            curatedFirst = false;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '本次题量',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final c in const [10, 20, 30, 0])
                          _SheetOptionChip(
                            label: c == 0 ? '全部' : '$c题',
                            selected: selectedCount == c,
                            solid: true,
                            style: style,
                            onTap: () => setSheetState(() => selectedCount = c),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '难度筛选',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry in const [
                          (0, '全部'),
                          (1, '基础'),
                          (2, '提升'),
                          (3, '拔高'),
                        ])
                          _SheetOptionChip(
                            label: entry.$2,
                            selected: difficulty == entry.$1,
                            style: style,
                            onTap: () =>
                                setSheetState(() => difficulty = entry.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: style.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          selectedCount == 0
                              ? '开始练习（全部题目）'
                              : '开始练习（$selectedCount 题）',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    List<QuestionItem> qs = await LocalDb.instance.getQuestionsSmart(
      grade: _grade,
      semester: _semester,
      subject: widget.selectedSubject,
      topics: topics,
      unitOrNodeId: unitId,
      difficulty: difficulty,
      curatedFirst: curatedFirst,
      bulkOnly: bulkOnly,
      limit: selectedCount == 0 ? null : selectedCount,
    );

    // 若数学题库不足目标数量，自动用离线数学出题器补齐
    if (widget.selectedSubject == 'math' &&
        selectedCount > 0 &&
        qs.length < selectedCount &&
        topics == null &&
        unitId == null) {
      qs = [
        ...qs,
        ...MathGenerator.generateG4aSet(count: selectedCount - qs.length),
      ];
    }

    if (qs.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('当前筛选条件下暂无题目，请放宽难度试试')),
        );
      }
      return;
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: title,
          mode: mode,
          grade: _grade,
          semester: _semester,
          subject: widget.selectedSubject,
          questions: qs,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  Future<void> _startEnglishBlindListening() async {
    final qs = await LocalDb.instance.getAudioQuestions(
      grade: _grade,
      semester: _semester,
      subject: 'english',
      limit: 15,
    );
    if (qs.isEmpty || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('当前暂无带音频的英语听力题')),
        );
      }
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: '英语盲听专练（${qs.length}题）',
          mode: 'listening',
          grade: _grade,
          semester: _semester,
          subject: 'english',
          questions: qs,
          blindListening: true,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  Future<void> _startMockPaper() async {
    final style = SubjectStyle.of(widget.selectedSubject);
    final qs = await LocalDb.instance.getQuestionsSmart(
      grade: _grade,
      semester: _semester,
      subject: widget.selectedSubject,
      curatedFirst: true,
      limit: 25,
    );
    if (qs.isEmpty || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: '${style.label}期末模拟小卷（${qs.length}题）',
          mode: 'mock_exam',
          grade: _grade,
          semester: _semester,
          subject: widget.selectedSubject,
          questions: qs,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(widget.selectedSubject);
    final examSections =
        _examSections[widget.selectedSubject] ?? const <_ExamSection>[];

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Row(
              children: [
                const Text(
                  '专项练习',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: style.softBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_topics.length} 大权威专题',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: style.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            SubjectGradientSwitcher(
              selectedCode: widget.selectedSubject,
              onSelected: widget.onSubjectChanged,
            ),
            const SizedBox(height: 12),

            // 英语专属一键「盲听专练」入口（盘活 864 条自带音频的听力题）
            if (widget.selectedSubject == 'english') ...[
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _startEnglishBlindListening,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: SubjectStyle.english.gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.headphones_rounded,
                        color: AppColors.gold,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '英语盲听专练（先听后看）',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '作答前隐藏题干 · 支持 0.75× 慢速清晰重播',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          '去听练 →',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.goldInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 练习维度切换：知识点专项（默认） / 试卷题型 / 单元与模拟
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  for (final item in const [
                    ('topics', '知识点专项'),
                    ('exam', '试卷题型'),
                    ('unit', '单元与模拟'),
                  ])
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _tab = item.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _tab == item.$1
                                ? style.softBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              item.$2,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: _tab == item.$1
                                    ? style.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_tab == 'topics')
              _buildTopicsList(style)
            else if (_tab == 'exam')
              _buildExamGrid(examSections)
            else
              _buildUnitAndMock(style),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicsList(SubjectStyle style) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _topics.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 0.7,
                indent: 66,
                color: Color(0xFFE7E2D4),
              ),
            Builder(
              builder: (_) {
                final t = _topics[i];
                final pal =
                    AppColors.topicPalette[i % AppColors.topicPalette.length];
                final meta = _topicMeta[t.topic] ??
                    (icon: style.shortLabel, tag: '核心专题');
                final stat = _topicStats[t.topic];
                final att = stat?.attempts ?? 0;
                final pct = att == 0 ? 0.0 : (stat!.correct / att);
                final statusLabel = att == 0
                    ? '未练 · ${t.count}题'
                    : '掌握 ${(pct * 100).round()}% · ${t.count}题';

                return InkWell(
                  onTap: () => _launchSheet(
                    title: '${style.label} · ${t.topic}',
                    mode: 'topic',
                    topics: [t.topic],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: pal.bg,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(
                            child: Text(
                              meta.icon,
                              style: TextStyle(
                                fontSize: meta.icon.length > 1 ? 12 : 14.5,
                                fontWeight: FontWeight.w900,
                                color: pal.fg,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      t.topic,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pal.bg,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      meta.tag,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: pal.fg,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: LinearProgressIndicator(
                                        value: pct,
                                        minHeight: 4.5,
                                        backgroundColor: AppColors.surfaceAlt,
                                        valueColor:
                                            AlwaysStoppedAnimation(pal.fg),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    statusLabel,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExamGrid(List<_ExamSection> sections) {
    final topicCountMap = {for (final t in _topics) t.topic: t.count};

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.96,
      ),
      itemCount: sections.length,
      itemBuilder: (context, idx) {
        final s = sections[idx];
        final cnt =
            s.topics.fold<int>(0, (sum, tp) => sum + (topicCountMap[tp] ?? 0));
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (widget.selectedSubject == 'english' && s.name == '听力训练') {
              _startEnglishBlindListening();
            } else {
              _launchSheet(
                title:
                    '${SubjectStyle.of(widget.selectedSubject).label} · ${s.name}',
                mode: 'exam_section',
                topics: s.topics,
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: s.bg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          s.iconChar,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: s.fg,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$cnt题',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: s.fg,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  s.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: s.bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    s.weight,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: s.fg,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(
                    s.desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUnitAndMock(SubjectStyle style) {
    final quickHint = widget.selectedSubject == 'math'
        ? '口算笔算、数位与估算快速刷熟练度'
        : widget.selectedSubject == 'chinese'
            ? '字音字形与名句快速辨析'
            : '核心词汇与基础语法快选';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 期末模拟小卷渐变主卡
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _startMockPaper,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: style.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: style.primary.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '期末模拟小卷',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '精选 25 道综合题组卷，交卷自动评分并收入错题本',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '限时评分',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 复古暗金 5 分钟基础速练卡（独立走速练池）
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _launchSheet(
            title: '${style.label} · 基础速练（5 分钟）',
            mode: 'quick_drill',
            defaultCount: 10,
            defaultBulkOnly: true,
          ),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: AppColors.paperCard(
              color: AppColors.goldSoft,
              border: Border.all(color: const Color(0xFFDAC8A0)),
              radius: 18,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '基础速练（5 分钟）',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF5E3B0A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        quickHint,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF7A4F12),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '速练池',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            '按单元同步练习',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        for (var i = 0; i < _units.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Builder(
            builder: (_) {
              final u = _units[i];
              final barColor = _unitBarColors[i % _unitBarColors.length];
              final cnt = _unitQuestionCount(u.id);
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _launchSheet(
                  title: u.title,
                  mode: 'unit',
                  unitId: u.id,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: AppColors.paperCard(radius: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 5,
                        height: 30,
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          u.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        cnt > 0 ? '$cnt 题 ›' : '练习 ›',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: barColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _SheetOptionChip extends StatelessWidget {
  const _SheetOptionChip({
    required this.label,
    required this.selected,
    required this.style,
    required this.onTap,
    this.solid = false,
  });

  final String label;
  final bool selected;
  final SubjectStyle style;
  final VoidCallback onTap;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (solid ? style.primary : style.softBg)
        : Colors.transparent;
    final fg = selected
        ? (solid ? Colors.white : style.primary)
        : AppColors.textSecondary;
    final bd = selected
        ? (solid ? Colors.transparent : style.border)
        : AppColors.border;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: bd),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
      ),
    );
  }
}
