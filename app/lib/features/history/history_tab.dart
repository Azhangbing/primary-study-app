import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../models/study_models.dart';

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
    final cs = Theme.of(context).colorScheme;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_sessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_rounded, size: 56, color: cs.outline),
            const SizedBox(height: 10),
            Text(
              '还没有练习记录',
              style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
            const Text('去“练习”页面完成一组题目，记录会保存在这里。'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _sessions.length,
        itemBuilder: (context, idx) {
          final s = _sessions[idx];
          final acc = (s.accuracy * 100).round();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: acc >= 80
                    ? Colors.green.withValues(alpha: 0.14)
                    : Colors.orange.withValues(alpha: 0.14),
                child: Text(
                  '$acc%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: acc >= 80 ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
              ),
              title: Text(
                s.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${_fmtDate(s.startedAt)} · 对 ${s.correctCount}/${s.totalCount} · 用时 ${s.durationSec}s',
                style: const TextStyle(fontSize: 12),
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
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.session.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _attempts.length,
              itemBuilder: (context, idx) {
                final a = _attempts[idx];
                final q = a.snapshot;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: (a.isCorrect ? Colors.green : Colors.red)
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              a.isCorrect
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              size: 18,
                              color: a.isCorrect ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '第 ${idx + 1} 题 · ${SubjectType.fromCode(q.subject).label}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(q.stem, style: const TextStyle(height: 1.5)),
                        const SizedBox(height: 6),
                        Text(
                          '你的作答：${a.userAnswer}    |    参考答案：${q.answer}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        if (q.explanationSteps.isNotEmpty) ...[
                          const Divider(height: 16),
                          for (final step in q.explanationSteps)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text('• $step',
                                  style: const TextStyle(fontSize: 12.5)),
                            ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
