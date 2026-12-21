import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/services/math_generator.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import 'practice_session_page.dart';

class PracticeTab extends StatefulWidget {
  const PracticeTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<PracticeTab> createState() => PracticeTabState();
}

class PracticeTabState extends State<PracticeTab> {
  static const int _grade = 4;
  static const String _semester = 'up';

  String _subject = 'english';
  String _selectedTopic = '全部专题';
  int _difficulty = 0; // 0 = 全部
  int _targetCount = 20; // 0 = 全部
  Map<String, int> _subjectQCounts = const {};
  List<({String topic, int count})> _topics = const [];
  Map<String, dynamic> _stats = const {
    'sessions': 0,
    'total': 0,
    'correct': 0,
    'accuracy': 0.0,
    'active_wrong': 0,
  };

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final s = await LocalDb.instance.getStudyStats();
    final counts = await LocalDb.instance.getQuestionCountBySubject(
      grade: _grade,
      semester: _semester,
    );
    final topics = await LocalDb.instance.getTopicsBySubject(
      grade: _grade,
      semester: _semester,
      subject: _subject,
    );
    if (mounted) {
      setState(() {
        _stats = s;
        _subjectQCounts = counts;
        _topics = topics;
        if (_selectedTopic != '全部专题' &&
            !topics.any((t) => t.topic == _selectedTopic)) {
          _selectedTopic = '全部专题';
        }
      });
    }
  }

  Future<void> _selectSubject(String code) async {
    setState(() {
      _subject = code;
      _selectedTopic = '全部专题';
    });
    await reload();
  }

  Future<void> _startBankPractice({
    required String title,
    required String mode,
    required String subject,
    required String topic,
    required int difficulty,
    required int targetCount,
  }) async {
    final qs = await LocalDb.instance.getQuestions(
      grade: _grade,
      semester: _semester,
      subject: subject,
      topic: topic,
      difficulty: difficulty,
      limit: targetCount == 0 ? null : targetCount,
      shuffle: true,
    );

    final finalList = List<QuestionItem>.from(qs);

    // 数学专项或全科（未限定特定非数学专题）题数不足时，自动用离线参数化出题器补齐
    if (targetCount > 0 &&
        finalList.length < targetCount &&
        (subject == 'math' || (subject == 'all' && topic == '全部专题'))) {
      final need = targetCount - finalList.length;
      final extra = MathGenerator.generateG4aSet(
        count: need,
        difficulty: difficulty == 0 ? null : difficulty,
      );
      finalList.addAll(extra);
    }

    if (!mounted) return;
    if (finalList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('该筛选条件下暂无题目，请切换专题或难度再试。')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: title,
          mode: mode,
          grade: _grade,
          semester: _semester,
          subject: subject,
          questions: finalList,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final acc = ((_stats['accuracy'] as double) * 100).round();
    final totalBank = _subjectQCounts.values.fold<int>(0, (a, b) => a + b);
    final selectedStyle = SubjectStyle.of(_subject);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // 顶部统计与年级卡片
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: selectedStyle.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softShadow(
              color: selectedStyle.primary,
              opacity: 0.25,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => GradePickerSheet.show(
                      context,
                      currentGrade: _grade,
                      currentSemester: _semester,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.school_rounded,
                              size: 14, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            '四年级上册',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Icon(Icons.keyboard_arrow_down_rounded,
                              size: 15, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '总题库 $totalBank 道',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatMetric(label: '练习场次', value: '${_stats['sessions']}'),
                  _StatMetric(label: '累计做题', value: '${_stats['total']}'),
                  _StatMetric(label: '平均正确率', value: '$acc%'),
                  _StatMetric(label: '待复习错题', value: '${_stats['active_wrong']}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // 分类筛选与组卷练习（已移除原“一键开始”栏）
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softShadow(opacity: 0.05),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. 选择科目',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.55,
                children: [
                  for (final s in const [
                    SubjectStyle.chinese,
                    SubjectStyle.math,
                    SubjectStyle.english,
                    SubjectStyle.all,
                  ])
                    _MiniSubjectTile(
                      style: s,
                      count: s.code == 'all'
                          ? totalBank
                          : (_subjectQCounts[s.code] ?? 0),
                      selected: _subject == s.code,
                      onTap: () => _selectSubject(s.code),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    '2. 选择专题分类（${selectedStyle.label}）',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '共 ${_topics.length} 类',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PillChoice(
                    label: '全部专题',
                    selected: _selectedTopic == '全部专题',
                    color: selectedStyle.primary,
                    onTap: () => setState(() => _selectedTopic = '全部专题'),
                  ),
                  for (final t in _topics)
                    _PillChoice(
                      label: '${t.topic} (${t.count})',
                      selected: _selectedTopic == t.topic,
                      color: selectedStyle.primary,
                      onTap: () => setState(() => _selectedTopic = t.topic),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                '3. 选择难度',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in const [
                    (0, '全部难度'),
                    (1, '基础巩固'),
                    (2, '能力提升'),
                    (3, '思维拓展'),
                  ])
                    _PillChoice(
                      label: entry.$2,
                      selected: _difficulty == entry.$1,
                      color: selectedStyle.primary,
                      onTap: () => setState(() => _difficulty = entry.$1),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                '4. 每次练习题数',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in const [
                    (10, '10 题'),
                    (20, '20 题'),
                    (30, '30 题'),
                    (50, '50 题'),
                    (0, '全部'),
                  ])
                    _PillChoice(
                      label: entry.$2,
                      selected: _targetCount == entry.$1,
                      color: selectedStyle.primary,
                      onTap: () => setState(() => _targetCount = entry.$1),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () {
                    final topicText =
                        _selectedTopic == '全部专题' ? '综合' : _selectedTopic;
                    final countText =
                        _targetCount == 0 ? '全部' : '$_targetCount题';
                    _startBankPractice(
                      title: '四上·${selectedStyle.label}·$topicText（$countText）',
                      mode: 'topic',
                      subject: _subject,
                      topic: _selectedTopic,
                      difficulty: _difficulty,
                      targetCount: _targetCount,
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 24),
                  label: Text(
                    '开始练习：${_selectedTopic == '全部专题' ? selectedStyle.label : _selectedTopic}（${_targetCount == 0 ? '全部' : '$_targetCount 题'}）',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: selectedStyle.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
}

class _StatMetric extends StatelessWidget {
  const _StatMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

class _MiniSubjectTile extends StatelessWidget {
  const _MiniSubjectTile({
    required this.style,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final SubjectStyle style;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? style.softBg : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? style.primary : AppColors.divider,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(style.icon, color: style.primary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    style.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected ? style.primary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '$count 题',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: style.primary, size: 18),
          ],
        ),
      ),
    );
  }
}

class _PillChoice extends StatelessWidget {
  const _PillChoice({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
