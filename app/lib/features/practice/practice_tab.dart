import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/services/math_generator.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import 'practice_session_page.dart';

class _ExamSection {
  const _ExamSection({
    required this.id,
    required this.name,
    required this.weight,
    required this.iconChar,
    required this.bg,
    required this.fg,
    required this.topics,
  });

  final String id;
  final String name;
  final String weight;
  final String iconChar;
  final Color bg;
  final Color fg;
  final List<String> topics;
}

class PracticeTab extends StatefulWidget {
  const PracticeTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<PracticeTab> createState() => PracticeTabState();
}

class PracticeTabState extends State<PracticeTab> {
  static const int _grade = 4;
  static const String _semester = 'up';

  static const Map<String, List<_ExamSection>> _examSections = {
    'chinese': [
      _ExamSection(
        id: 'zh_acc',
        name: '积累与运用',
        weight: '期末约 40-45%',
        iconChar: '字',
        bg: Color(0xFFF4DBD0),
        fg: Color(0xFF8B321C),
        topics: ['字音字形', '多音字与词义', '修辞手法', '病句与语法', '古诗文与名句'],
      ),
      _ExamSection(
        id: 'zh_oral',
        name: '口语与综合',
        weight: '期末约 5-8%',
        iconChar: '说',
        bg: Color(0xFFF7ECD0),
        fg: Color(0xFF8A6114),
        topics: ['课文理解与阅读'],
      ),
      _ExamSection(
        id: 'zh_read',
        name: '阅读理解',
        weight: '期末约 20-25%',
        iconChar: '读',
        bg: Color(0xFFE2D9F0),
        fg: Color(0xFF3B2D86),
        topics: ['课文理解与阅读', '古诗文与名句'],
      ),
      _ExamSection(
        id: 'zh_write',
        name: '习作与说明',
        weight: '期末约 25-30%',
        iconChar: '写',
        bg: Color(0xFFD4E8DC),
        fg: Color(0xFF23523B),
        topics: ['说明方法与习作'],
      ),
    ],
    'math': [
      _ExamSection(
        id: 'm_fill',
        name: '基础填空',
        weight: '期末约 20-25%',
        iconChar: '填',
        bg: Color(0xFFD5E2F1),
        fg: Color(0xFF244175),
        topics: ['万以上数的认识', '近似数与比较'],
      ),
      _ExamSection(
        id: 'm_calc',
        name: '计算专练',
        weight: '期末约 25-30%',
        iconChar: '算',
        bg: Color(0xFFF4DBD0),
        fg: Color(0xFF8B321C),
        topics: ['三位数乘两位数', '积的变化规律'],
      ),
      _ExamSection(
        id: 'm_geo',
        name: '图形与统计',
        weight: '期末约 15-20%',
        iconChar: '图',
        bg: Color(0xFFD4E8DC),
        fg: Color(0xFF23523B),
        topics: ['角的度量与分类', '平行与四边形', '条形统计图'],
      ),
      _ExamSection(
        id: 'm_app',
        name: '解决问题',
        weight: '期末约 25-30%',
        iconChar: '解',
        bg: Color(0xFFE2D9F0),
        fg: Color(0xFF3B2D86),
        topics: ['加法模型', '总价模型', '路程模型', '位置与方向', '鸡兔同笼'],
      ),
    ],
    'english': [
      _ExamSection(
        id: 'en_listen',
        name: '听力训练',
        weight: '期末约 30-40%',
        iconChar: '听',
        bg: Color(0xFFD5E2F1),
        fg: Color(0xFF244175),
        topics: ['核心词汇与拼写', '情景交际与阅读'],
      ),
      _ExamSection(
        id: 'en_vocab',
        name: '语音与词汇',
        weight: '拼写与基础词',
        iconChar: '词',
        bg: Color(0xFFF7ECD0),
        fg: Color(0xFF8A6114),
        topics: ['核心词汇与拼写', '冠词 a/an'],
      ),
      _ExamSection(
        id: 'en_gram',
        name: '语法与时态',
        weight: '单选高频考点',
        iconChar: '时',
        bg: Color(0xFFD4E8DC),
        fg: Color(0xFF23523B),
        topics: ['一般现在时', '现在进行时', 'There be 句型', 'be动词与 is/has', '物主代词与单复数'],
      ),
      _ExamSection(
        id: 'en_read',
        name: '交际与阅读',
        weight: '问答与短文',
        iconChar: '读',
        bg: Color(0xFFE2D9F0),
        fg: Color(0xFF3B2D86),
        topics: ['情景交际与阅读'],
      ),
    ],
  };

  String _subject = 'english';
  String _mode = 'special'; // exam | special | unit
  String _selectedSectionId = 'en_gram';
  String _selectedSubTopic = '全部';
  String _selectedSpecial = '一般现在时';
  String? _selectedUnitId;
  int _difficulty = 0; // 0 = 全部
  int _targetCount = 20;

  List<({String topic, int count})> _topics = const [];
  List<CurriculumNode> _units = const [];
  Map<String, int> _qCountsByNode = const {};

  @override
  void initState() {
    super.initState();
    reload();
  }

  void openSpecial(String subjectCode, String topic) {
    setState(() {
      _subject = subjectCode;
      _mode = 'special';
      _selectedSpecial = topic;
      _selectedSectionId = _examSections[subjectCode]!.first.id;
      _selectedSubTopic = '全部';
    });
    reload();
  }

  Future<void> reload() async {
    final topics = await LocalDb.instance.getTopicsBySubject(
      grade: _grade,
      semester: _semester,
      subject: _subject,
    );
    final nodes = await LocalDb.instance.getCurriculumNodes(
      grade: _grade,
      semester: _semester,
      subject: _subject,
    );
    final qCounts = await LocalDb.instance.getQuestionCountByNode();
    final units = nodes.where((n) => n.nodeType == 'unit').toList();

    if (mounted) {
      setState(() {
        _topics = topics;
        _units = units;
        _qCountsByNode = {
          for (final u in units)
            u.id: nodes
                .where((n) => n.parentId == u.id)
                .fold<int>(qCounts[u.id] ?? 0, (s, l) => s + (qCounts[l.id] ?? 0)),
        };
        if (_selectedSpecial.isEmpty ||
            !topics.any((t) => t.topic == _selectedSpecial)) {
          _selectedSpecial = topics.isNotEmpty ? topics.first.topic : '';
        }
        if (_selectedUnitId == null || !units.any((u) => u.id == _selectedUnitId)) {
          _selectedUnitId = units.isNotEmpty ? units.first.id : null;
        }
        final secs = _examSections[_subject]!;
        if (!secs.any((s) => s.id == _selectedSectionId)) {
          _selectedSectionId = secs.first.id;
        }
      });
    }
  }

  void _switchSubject(String code) {
    setState(() {
      _subject = code;
      _selectedSectionId = _examSections[code]!.first.id;
      _selectedSubTopic = '全部';
      _selectedUnitId = null;
    });
    reload();
  }

  void _cycleDifficulty() {
    setState(() => _difficulty = (_difficulty + 1) % 4);
  }

  void _cycleCount() {
    const choices = [10, 20, 30, 50];
    final idx = choices.indexOf(_targetCount);
    setState(() => _targetCount = choices[(idx + 1) % choices.length]);
  }

  String get _diffLabel => const ['全部', '基础', '提升', '拓展'][_difficulty];

  _ExamSection get _activeSection {
    final secs = _examSections[_subject]!;
    return secs.firstWhere(
      (s) => s.id == _selectedSectionId,
      orElse: () => secs.first,
    );
  }

  int _topicCount(String topic) {
    for (final t in _topics) {
      if (t.topic == topic) return t.count;
    }
    return 0;
  }

  String get _launchLabel {
    if (_mode == 'special') {
      return _selectedSpecial.isEmpty
          ? SubjectStyle.of(_subject).label
          : _selectedSpecial;
    }
    if (_mode == 'exam') {
      return _selectedSubTopic == '全部'
          ? _activeSection.name
          : _selectedSubTopic;
    }
    final u = _units.where((e) => e.id == _selectedUnitId).toList();
    if (u.isNotEmpty) {
      return u.first.title.split(' ').first;
    }
    return '单元练习';
  }

  Future<void> _startPractice() async {
    List<QuestionItem> pool = [];
    String title = '';

    if (_mode == 'special') {
      pool = await LocalDb.instance.getQuestions(
        grade: _grade,
        semester: _semester,
        subject: _subject,
        topic: _selectedSpecial,
        difficulty: _difficulty,
        limit: _targetCount,
        shuffle: true,
      );
      title = '${SubjectStyle.of(_subject).label} · $_selectedSpecial';
    } else if (_mode == 'exam') {
      if (_selectedSubTopic != '全部') {
        pool = await LocalDb.instance.getQuestions(
          grade: _grade,
          semester: _semester,
          subject: _subject,
          topic: _selectedSubTopic,
          difficulty: _difficulty,
          limit: _targetCount,
          shuffle: true,
        );
        title = '${SubjectStyle.of(_subject).label} · $_selectedSubTopic';
      } else {
        final combined = <QuestionItem>[];
        for (final t in _activeSection.topics) {
          final rows = await LocalDb.instance.getQuestions(
            grade: _grade,
            semester: _semester,
            subject: _subject,
            topic: t,
            difficulty: _difficulty,
            shuffle: true,
          );
          combined.addAll(rows);
        }
        combined.shuffle();
        pool = combined.length > _targetCount
            ? combined.sublist(0, _targetCount)
            : combined;
        title = '${SubjectStyle.of(_subject).label} · ${_activeSection.name}';
      }
    } else {
      pool = await LocalDb.instance.getQuestions(
        grade: _grade,
        semester: _semester,
        subject: _subject,
        unitOrNodeId: _selectedUnitId,
        difficulty: _difficulty,
        limit: _targetCount,
        shuffle: true,
      );
      title = '${SubjectStyle.of(_subject).label} · $_launchLabel';
    }

    if (_subject == 'math' && pool.length < _targetCount) {
      pool = [
        ...pool,
        ...MathGenerator.generateG4aSet(
          count: _targetCount - pool.length,
          difficulty: _difficulty == 0 ? null : _difficulty,
        ),
      ];
    }

    if (!mounted) return;
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('该筛选条件下暂无题目，请放宽难度或切换专题再试。')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: title,
          mode: _mode,
          grade: _grade,
          semester: _semester,
          subject: _subject,
          questions: pool,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  Future<void> _startMockPaper() async {
    final qs = await LocalDb.instance.getQuestions(
      grade: _grade,
      semester: _semester,
      subject: _subject,
      limit: 30,
      shuffle: true,
    );
    if (!mounted || qs.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: '${SubjectStyle.of(_subject).label}期末仿真组卷（${qs.length}题）',
          mode: 'mock',
          grade: _grade,
          semester: _semester,
          subject: _subject,
          questions: qs,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(_subject);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              // 1. 极简三科分段栏
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    for (final s in const [
                      SubjectStyle.chinese,
                      SubjectStyle.math,
                      SubjectStyle.english,
                    ])
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _switchSubject(s.code),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _subject == s.code
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _subject == s.code
                                        ? s.primary
                                        : const Color(0xFFC5BDB0),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  s.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: _subject == s.code
                                        ? s.deep
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. 三模式切换：试卷题型 / 专项突破 / 单元同步
              Row(
                children: [
                  for (final entry in const [
                    ('exam', '试卷题型'),
                    ('special', '专项突破'),
                    ('unit', '单元同步'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 18),
                      child: InkWell(
                        onTap: () => setState(() => _mode = entry.$1),
                        child: Container(
                          padding: const EdgeInsets.only(bottom: 5),
                          decoration: BoxDecoration(
                            border: _mode == entry.$1
                                ? const Border(
                                    bottom: BorderSide(
                                      color: AppColors.indigo,
                                      width: 2.5,
                                    ),
                                  )
                                : null,
                          ),
                          child: Text(
                            entry.$2,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: _mode == entry.$1
                                  ? AppColors.indigo
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      style.editionLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. 主内容区
              if (_mode == 'special') _buildSpecialGrid(),
              if (_mode == 'exam') ...[
                _buildExamGrid(),
                const SizedBox(height: 12),
                _buildExamSubStrip(),
                const SizedBox(height: 12),
                _buildMockBanner(style),
              ],
              if (_mode == 'unit') _buildUnitList(style),
            ],
          ),
        ),

        // 4. 底部悬浮精简组卷栏
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            children: [
              _CompactChip(label: '$_diffLabel ▾', onTap: _cycleDifficulty),
              const SizedBox(width: 8),
              _CompactChip(label: '$_targetCount题 ▾', onTap: _cycleCount),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: _startPractice,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.goldInk,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    child: Text(
                      '开始 · $_launchLabel',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialGrid() {
    const palettes = [
      (Color(0xFFD4E8DC), Color(0xFF23523B)),
      (Color(0xFFD5E2F1), Color(0xFF244175)),
      (Color(0xFFF7ECD0), Color(0xFF8A6114)),
      (Color(0xFFE2D9F0), Color(0xFF3B2D86)),
      (Color(0xFFF4DBD0), Color(0xFF8B321C)),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.48,
      ),
      itemCount: _topics.length,
      itemBuilder: (context, idx) {
        final t = _topics[idx];
        final sel = _selectedSpecial == t.topic;
        final pal = palettes[idx % palettes.length];
        final shortIcon =
            t.topic.characters.isNotEmpty ? t.topic.characters.first : '练';

        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _selectedSpecial = t.topic),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: AppColors.paperCard(
              radius: 20,
              border: Border.all(
                color: sel ? AppColors.indigo : AppColors.border,
                width: sel ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: pal.$1,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          shortIcon,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: pal.$2,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (sel)
                      const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.indigo,
                        child: Icon(Icons.check_rounded,
                            size: 13, color: Colors.white),
                      )
                    else
                      Text(
                        '${t.count}题',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  t.topic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${t.count} 道专项题',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildExamGrid() {
    final secs = _examSections[_subject]!;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.42,
      ),
      itemCount: secs.length,
      itemBuilder: (context, idx) {
        final sec = secs[idx];
        final sel = sec.id == _selectedSectionId;
        final total = sec.topics.fold<int>(0, (s, t) => s + _topicCount(t));

        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() {
            _selectedSectionId = sec.id;
            _selectedSubTopic = '全部';
          }),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: AppColors.paperCard(
              radius: 20,
              border: Border.all(
                color: sel ? AppColors.indigo : AppColors.border,
                width: sel ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: sec.bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          sec.iconChar,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: sec.fg,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (sel)
                      const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.indigo,
                        child: Icon(Icons.check_rounded,
                            size: 13, color: Colors.white),
                      )
                    else
                      Text(
                        '$total题',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  sec.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  sec.weight,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildExamSubStrip() {
    final sec = _activeSection;
    final items = ['全部', ...sec.topics];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppColors.paperCard(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '细分考点 · ${sec.name}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              const Text(
                '左右滑动 ›',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in items)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() => _selectedSubTopic = t),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedSubTopic == t
                              ? AppColors.indigo
                              : AppColors.chipIdle,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          t,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _selectedSubTopic == t
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMockBanner(SubjectStyle style) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: _startMockPaper,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.indigoLight, AppColors.indigoDeep],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.description_outlined,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '期末仿真组卷（${style.label}）',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    '随机抽取 30 题模拟整卷训练',
                    style: TextStyle(fontSize: 11.5, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '去组卷',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitList(SubjectStyle style) {
    return Column(
      children: [
        for (var i = 0; i < _units.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _selectedUnitId = _units[i].id),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: AppColors.paperCard(
                radius: 20,
                border: Border.all(
                  color: _selectedUnitId == _units[i].id
                      ? AppColors.indigo
                      : AppColors.border,
                  width: _selectedUnitId == _units[i].id ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _selectedUnitId == _units[i].id
                          ? AppColors.indigo
                          : style.softBg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Center(
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _selectedUnitId == _units[i].id
                              ? Colors.white
                              : style.deep,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _units[i].title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (_units[i].subtitle.isNotEmpty)
                          Text(
                            _units[i].subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.chipIdle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_qCountsByNode[_units[i].id] ?? 0}题',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CompactChip extends StatelessWidget {
  const _CompactChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.chipIdle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
