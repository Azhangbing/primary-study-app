import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
  static const Color _hairline = Color(0xFFDDD7C8);
  static const Color _softRule = Color(0xFFE7E2D4);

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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FoxMascot(mood: FoxMood.idle, size: 74),
              SizedBox(height: 14),
              Text(
                '还没有练习记录',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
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
      child: ListView(
        padding: const EdgeInsets.only(top: 10, bottom: 28),
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border.symmetric(
                horizontal: BorderSide(color: _hairline, width: 0.9),
              ),
            ),
            child: Column(
              children: [
                for (var idx = 0; idx < _sessions.length; idx++) ...[
                  if (idx > 0)
                    const Divider(
                      height: 1,
                      thickness: 0.7,
                      indent: 72,
                      color: _softRule,
                    ),
                  _buildSessionRow(_sessions[idx]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionRow(PracticeSession s) {
    final acc = (s.accuracy * 100).round();
    final Color accColor = acc >= 80
        ? AppColors.sage
        : (acc >= 60 ? AppColors.warn : AppColors.bad);
    final Color accSoft = acc >= 80
        ? AppColors.sageSoft
        : (acc >= 60 ? AppColors.goldSoft : AppColors.badSoft);

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _HistoryDetailPage(session: s),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  '$acc%',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: accColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      GradeSubjectBadge(
                        grade: s.grade,
                        semester: s.semester,
                        subject: s.subject,
                        compact: true,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '对 ${s.correctCount}/${s.totalCount} · ${s.durationSec}s',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _fmtDate(s.startedAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF7B7D84),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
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
  static const Color _hairline = Color(0xFFDDD7C8);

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

  String _fmtAns(QuestionItem q, String raw) {
    if (q.qType == 'true_false') {
      if (raw.toUpperCase() == 'T') return '正确（√）';
      if (raw.toUpperCase() == 'F') return '错误（×）';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(widget.session.title, style: const TextStyle(fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: _attempts.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 28, color: _hairline),
              itemBuilder: (context, idx) {
                final a = _attempts[idx];
                final q = a.snapshot;
                final barColor = a.isCorrect ? AppColors.sage : AppColors.bad;
                final tint = a.isCorrect
                    ? const Color(0xFFEEF4F0)
                    : const Color(0xFFF6E9EB);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${idx + 1}'.padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: barColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          a.isCorrect
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 17,
                          color: barColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          a.isCorrect ? '答对' : '答错',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: barColor,
                          ),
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
                    Text(
                      q.stem,
                      style: const TextStyle(
                        fontSize: 14.5,
                        height: 1.6,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (q.svgMarkup != null && q.svgMarkup!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: SvgPicture.string(
                            q.svgMarkup!,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: tint,
                        border: Border(
                          left: BorderSide(color: barColor, width: 3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '你的作答：${_fmtAns(q, a.userAnswer)}   |   参考答案：${_fmtAns(q, q.answer)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (q.examPoint.isNotEmpty) ...[
                            const SizedBox(height: 5),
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
                                height: 1.45,
                              ),
                            ),
                          if (q.verticalCalc.isNotEmpty)
                            VerticalCalcBox(verticalText: q.verticalCalc),
                          if (q.explanationSteps.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            for (final step in q.explanationSteps)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(
                                  '• $step',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
