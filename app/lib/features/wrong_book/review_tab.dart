import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/theme/app_theme.dart';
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
    final activeCount = _entries.where((e) => !e.mastered).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in const [
                        SubjectStyle.all,
                        SubjectStyle.chinese,
                        SubjectStyle.math,
                        SubjectStyle.english,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              _subject = s.code;
                              reload();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _subject == s.code
                                    ? s.primary
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _subject == s.code
                                      ? s.primary
                                      : AppColors.divider,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    s.icon,
                                    size: 14,
                                    color: _subject == s.code
                                        ? Colors.white
                                        : s.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    s.code == 'all' ? '全部' : s.label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: _subject == s.code
                                          ? Colors.white
                                          : AppColors.textPrimary,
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
              ),
              FilterChip(
                label: const Text('含已掌握', style: TextStyle(fontSize: 12)),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: _redoWrong,
                icon: const Icon(Icons.replay_rounded),
                label: Text(
                  '一键重做错题（$activeCount 题 · 连续答对2次自动移出）',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE05A2B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _entries.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: const BoxDecoration(
                                color: Color(0xFFECFDF5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                size: 48,
                                color: Color(0xFF059669),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '太棒了，当前没有待复习的错题！',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      itemCount: _entries.length,
                      itemBuilder: (context, idx) {
                        final e = _entries[idx];
                        final q = e.snapshot;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: AppColors.paperShadow(opacity: 0.045),
                          ),
                          child: Theme(
                            data: Theme.of(context)
                                .copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              title: Text(
                                q.stem,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    GradeSubjectBadge(
                                      grade: e.grade,
                                      semester: q.semester,
                                      subject: e.subject,
                                      compact: true,
                                    ),
                                    Text(
                                      '错 ${e.wrongCount} 次 · 连对 ${e.consecutiveCorrect}/2${e.mastered ? ' · 已掌握' : ''}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: e.mastered
                                            ? const Color(0xFF059669)
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Divider(
                                        height: 12,
                                        color: AppColors.divider,
                                      ),
                                      Text(
                                        '正确答案：${q.answer}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      for (final s in q.explanationSteps)
                                        Text(
                                          '• $s',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            height: 1.5,
                                          ),
                                        ),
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
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
