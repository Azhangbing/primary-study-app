import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/services/math_generator.dart';
import '../../models/study_models.dart';
import 'practice_session_page.dart';

class PracticeTab extends StatefulWidget {
  const PracticeTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<PracticeTab> createState() => PracticeTabState();
}

class PracticeTabState extends State<PracticeTab> {
  String _subject = 'all';
  int _difficulty = 0; // 0 = 全部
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
    if (mounted) {
      setState(() => _stats = s);
    }
  }

  Future<void> _startBankPractice({
    required String title,
    required String mode,
    String? subject,
    int? difficulty,
    int? limit,
  }) async {
    final qs = await LocalDb.instance.getQuestions(
      grade: 4,
      semester: 'up',
      subject: subject,
      difficulty: difficulty,
      limit: limit,
    );
    if (!mounted) return;
    if (qs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('该筛选条件下暂无题目，请放宽难度或科目再试。')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: title,
          mode: mode,
          grade: 4,
          semester: 'up',
          subject: subject ?? 'all',
          questions: qs,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  Future<void> _startGeneratedMath() async {
    final qs = MathGenerator.generateG4aSet(count: 8);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: '数学无限计算挑战（8题）',
          mode: 'generated',
          grade: 4,
          semester: 'up',
          subject: 'math',
          questions: qs,
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final acc = ((_stats['accuracy'] as double) * 100).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 概览卡片
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.primary, cs.primary.withValues(alpha: 0.78)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatMetric(label: '练习次数', value: '${_stats['sessions']}'),
              _StatMetric(label: '累计做题', value: '${_stats['total']}'),
              _StatMetric(label: '正确率', value: '$acc%'),
              _StatMetric(label: '待复习错题', value: '${_stats['active_wrong']}'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          '快捷练习',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickCard(
                icon: Icons.bolt_rounded,
                color: const Color(0xFF2563EB),
                title: '每日 10 题',
                subtitle: '三科混合巩固',
                onTap: () => _startBankPractice(
                  title: '每日 10 题',
                  mode: 'daily',
                  limit: 10,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickCard(
                icon: Icons.calculate_rounded,
                color: const Color(0xFF059669),
                title: '数学无限练',
                subtitle: '实时生成·自动验算',
                onTap: _startGeneratedMath,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          '按条件刷题（四年级上册）',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('选择科目', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('全部'),
                      selected: _subject == 'all',
                      onSelected: (_) => setState(() => _subject = 'all'),
                    ),
                    for (final s in SubjectType.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _subject == s.code,
                        onSelected: (_) => setState(() => _subject = s.code),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('选择难度', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in const [
                      (0, '全部'),
                      (1, '基础'),
                      (2, '提升'),
                      (3, '拓展'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _difficulty == entry.$1,
                        onSelected: (_) =>
                            setState(() => _difficulty = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    final subLabel = _subject == 'all'
                        ? '全科'
                        : SubjectType.fromCode(_subject).label;
                    _startBankPractice(
                      title: '四上$subLabel专项练习',
                      mode: 'mixed',
                      subject: _subject,
                      difficulty: _difficulty,
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('开始练习'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
              ],
            ),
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
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
      ],
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
