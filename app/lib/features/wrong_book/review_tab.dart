import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../models/study_models.dart';
import '../practice/practice_session_page.dart';

class ReviewTab extends StatefulWidget {
  const ReviewTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<ReviewTab> createState() => ReviewTabState();
}

class ReviewTabState extends State<ReviewTab> {
  String _subject = 'all';
  bool _includeMastered = false;
  List<WrongBookEntry> _entries = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final rows = await LocalDb.instance.getWrongBook(
      subject: _subject,
      includeMastered: _includeMastered,
    );
    if (mounted) {
      setState(() {
        _entries = rows;
        _loading = false;
      });
    }
  }

  Future<void> _redoWrong() async {
    final active = _entries.where((e) => !e.mastered).toList();
    if (active.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('目前没有待复习的错题。')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: '错题重做（${active.length} 题）',
          mode: 'wrong_redo',
          grade: 4,
          semester: 'up',
          subject: _subject,
          questions: active.map((e) => e.snapshot).toList(),
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeCount = _entries.where((e) => !e.mastered).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('全部'),
                        selected: _subject == 'all',
                        onSelected: (_) {
                          _subject = 'all';
                          reload();
                        },
                      ),
                      const SizedBox(width: 6),
                      for (final s in SubjectType.values) ...[
                        ChoiceChip(
                          label: Text(s.label),
                          selected: _subject == s.code,
                          onSelected: (_) {
                            _subject = s.code;
                            reload();
                          },
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ),
              FilterChip(
                label: const Text('含已掌握'),
                selected: _includeMastered,
                onSelected: (v) {
                  _includeMastered = v;
                  reload();
                },
              ),
            ],
          ),
        ),
        if (activeCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: FilledButton.icon(
              onPressed: _redoWrong,
              icon: const Icon(Icons.replay_rounded),
              label: Text('一键重做错题（$activeCount 题，连续答对2次自动移出）'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _entries.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded,
                              size: 56, color: Colors.green.shade400),
                          const SizedBox(height: 10),
                          const Text('太棒了，当前没有待复习的错题！'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                      itemCount: _entries.length,
                      itemBuilder: (context, idx) {
                        final e = _entries[idx];
                        final q = e.snapshot;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: cs.outlineVariant.withValues(alpha: 0.6),
                            ),
                          ),
                          child: ExpansionTile(
                            title: Text(
                              q.stem,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                            subtitle: Text(
                              '${SubjectType.fromCode(e.subject).label} · 错 ${e.wrongCount} 次 · 连对 ${e.consecutiveCorrect}/2${e.mastered ? ' · 已掌握' : ''}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: e.mastered
                                    ? Colors.green.shade700
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '正确答案：${q.answer}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    for (final s in q.explanationSteps)
                                      Text('• $s',
                                          style:
                                              const TextStyle(fontSize: 12.5)),
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        onPressed: () async {
                                          await LocalDb.instance
                                              .toggleWrongMastered(
                                            e.questionId,
                                            !e.mastered,
                                          );
                                          await reload();
                                          widget.onDataChanged();
                                        },
                                        icon: Icon(
                                          e.mastered
                                              ? Icons.undo_rounded
                                              : Icons.check_circle_outline,
                                          size: 18,
                                        ),
                                        label: Text(
                                          e.mastered ? '移回错题本' : '标记已掌握',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
