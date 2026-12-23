import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../../widgets/vertical_calc_box.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => HistoryTabState();
}

class HistoryTabState extends State<HistoryTab> {
  List<PracticeSession> _sessions = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final list = await LocalDb.instance.getSessions();
    if (mounted) {
      setState(() {
        _sessions = list;
        _loading = false;
      });
    }
  }

  String _fmtDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF4FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 48,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '还没有练习记录',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '去“练习”页面完成一组题目，每次得分和解析都会留在这里。',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: _sessions.length,
        itemBuilder: (context, idx) {
          final s = _sessions[idx];
          final acc = (s.accuracy * 100).round();
          final accColor = acc >= 80
              ? const Color(0xFF059669)
              : (acc >= 60 ? const Color(0xFFD97706) : const Color(0xFFDC2626));

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.paperShadow(opacity: 0.045),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    '$acc%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: accColor,
                    ),
                  ),
                ),
              ),
              title: Text(
                s.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradeSubjectBadge(
                      grade: s.grade,
                      semester: s.semester,
                      subject: s.subject,
                      compact: true,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fmtDate(s.startedAt)} · 对 ${s.correctCount}/${s.totalCount} · 用时 ${s.durationSec}s',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _HistoryDetailPage(session: s),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _HistoryDetailPage extends StatefulWidget {
  const _HistoryDetailPage({required this.session});
  final PracticeSession session;

  @override
  State<_HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<_HistoryDetailPage> {
  List<PracticeAttempt> _attempts = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await LocalDb.instance.getAttemptsBySession(widget.session.id);
    if (mounted) {
      setState(() {
        _attempts = rows;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.session.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _attempts.length,
              itemBuilder: (context, idx) {
                final a = _attempts[idx];
                final q = a.snapshot;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppColors.paperShadow(opacity: 0.045),
                    border: Border.all(
                      color: (a.isCorrect
                              ? const Color(0xFF059669)
                              : const Color(0xFFDC2626))
                          .withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            a.isCorrect
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            size: 19,
                            color: a.isCorrect
                                ? const Color(0xFF059669)
                                : const Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '第 ${idx + 1} 题',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 8),
                          GradeSubjectBadge(
                            grade: q.grade,
                            semester: q.semester,
                            subject: q.subject,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(q.stem, style: const TextStyle(height: 1.5)),
                      const SizedBox(height: 6),
                      Text(
                        '你的作答：${a.userAnswer}   |   参考答案：${q.answer}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (q.examPoint.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '考点：${q.examPoint}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.indigo,
                          ),
                        ),
                      ],
                      if (q.solveMethod.isNotEmpty)
                        Text(
                          '方法：${q.solveMethod}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.sage,
                            height: 1.4,
                          ),
                        ),
                      if (q.verticalCalc.isNotEmpty)
                        VerticalCalcBox(verticalText: q.verticalCalc),
                      if (q.explanationSteps.isNotEmpty) ...[
                        const Divider(height: 16, color: AppColors.divider),
                        for (final step in q.explanationSteps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '• $step',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
