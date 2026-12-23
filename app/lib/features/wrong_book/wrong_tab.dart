import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../../widgets/vertical_calc_box.dart';
import '../practice/practice_session_page.dart';

class WrongTab extends StatefulWidget {
  const WrongTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<WrongTab> createState() => WrongTabState();
}

class WrongTabState extends State<WrongTab> {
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

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Text(
                  '错题本',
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
                    color: AppColors.badSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '待复习 $activeCount',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.bad,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 深焦糖酒红横幅 + 加油小狐狸
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFA84426), Color(0xFF7D2130)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7D2130).withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const FoxMascot(mood: FoxMood.encourage, size: 46),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '清零今日错题',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '连续答对 2 次自动移出错题本',
                          style: TextStyle(fontSize: 11.5, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: activeCount > 0 ? _redoWrong : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.goldInk,
                      disabledBackgroundColor: Colors.white24,
                      disabledForegroundColor: Colors.white60,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      '一键重练',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 严格 全部 / 语文 / 数学 / 英语 筛选
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                _subject = s.code;
                                reload();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _subject == s.code
                                      ? (s.code == 'all'
                                          ? AppColors.textPrimary
                                          : s.primary)
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _subject == s.code
                                        ? Colors.transparent
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  s.code == 'all' ? '全部' : s.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _subject == s.code
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('含已掌握', style: TextStyle(fontSize: 11.5)),
                  selected: _includeMastered,
                  onSelected: (v) {
                    _includeMastered = v;
                    reload();
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _entries.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FoxMascot(mood: FoxMood.happy, size: 78),
                            SizedBox(height: 12),
                            Text(
                              '太棒了，当前没有待复习的错题！',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: _entries.length,
                        itemBuilder: (context, idx) {
                          final e = _entries[idx];
                          final q = e.snapshot;
                          final isDue = !e.mastered &&
                              (e.nextReviewAt == null ||
                                  !e.nextReviewAt!.isAfter(DateTime.now()));
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: AppColors.paperCard(radius: 18),
                            child: Theme(
                              data: Theme.of(context)
                                  .copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                title: Text(
                                  q.stem,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      GradeSubjectBadge(
                                        grade: e.grade,
                                        semester: q.semester,
                                        subject: e.subject,
                                        compact: true,
                                      ),
                                      Text(
                                        '错 ${e.wrongCount} 次 · 连对 ${e.consecutiveCorrect}/2${e.mastered ? ' · 已掌握' : (isDue ? ' · 今日到期' : '')}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: isDue
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: e.mastered
                                              ? AppColors.sage
                                              : (isDue
                                                  ? AppColors.bad
                                                  : AppColors.textSecondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 0, 16, 12),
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
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (q.examPoint.isNotEmpty) ...[
                                          const SizedBox(height: 4),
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
                                          VerticalCalcBox(
                                            verticalText: q.verticalCalc,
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
                                        const SizedBox(height: 6),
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
      ),
    );
  }
}
