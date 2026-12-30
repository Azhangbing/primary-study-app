import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
  static const Color _hairline = Color(0xFFDDD7C8);
  static const Color _softRule = Color(0xFFE7E2D4);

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

  bool _isDue(WrongBookEntry e) =>
      !e.mastered &&
      (e.nextReviewAt == null || !e.nextReviewAt!.isAfter(DateTime.now()));

  String _fmtAnswer(QuestionItem q) {
    if (q.qType == 'true_false') {
      if (q.answer.toUpperCase() == 'T') return '正确（√）';
      if (q.answer.toUpperCase() == 'F') return '错误（×）';
    }
    return q.answer;
  }

  Future<void> _redoList(List<WrongBookEntry> list, String title) async {
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('目前没有待复习的错题。')),
      );
      return;
    }
    final subj = _subject == 'all' ? list.first.subject : _subject;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionPage(
          title: title,
          mode: 'wrong_redo',
          grade: 4,
          semester: 'up',
          subject: subj,
          questions: list.map((e) => e.snapshot).toList(),
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
  }

  Future<void> _redoDueBatch() async {
    final active = _entries.where((e) => !e.mastered).toList();
    final due = active.where(_isDue).toList();
    final pool = due.isNotEmpty ? due : active;
    final batch = pool.length > 10 ? pool.sublist(0, 10) : pool;
    final title = due.isNotEmpty
        ? '今日到期错题（${batch.length} 题）'
        : '错题小包重练（${batch.length} 题）';
    await _redoList(batch, title);
  }

  Future<void> _redoAllActive() async {
    final active = _entries.where((e) => !e.mastered).toList();
    await _redoList(active, '错题全部重做（${active.length} 题）');
  }

  @override
  Widget build(BuildContext context) {
    final active = _entries.where((e) => !e.mastered).toList();
    final activeCount = active.length;
    final dueCount = active.where(_isDue).length;
    final batchCount = (dueCount > 0 ? dueCount : activeCount).clamp(0, 10);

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
                    dueCount > 0 ? '今日到期 $dueCount · 总计 $activeCount' : '待复习 $activeCount',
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

          // 深焦糖酒红横幅 + 轻量化「今日到期小包重练」
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFA84426), Color(0xFF7D2130)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7D2130).withValues(alpha: 0.24),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const FoxMascot(mood: FoxMood.encourage, size: 46),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dueCount > 0 ? '清零今日到期错题' : '错题间隔复习',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              '每次最多练 10 题减压攻克 · 连对 2 次自动移出',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: activeCount > 0 ? _redoDueBatch : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.goldInk,
                            disabledBackgroundColor: Colors.white24,
                            disabledForegroundColor: Colors.white60,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            activeCount > 0
                                ? (dueCount > 0
                                    ? '今日到期重练（$batchCount 题）'
                                    : '轻量重练（$batchCount 题）')
                                : '暂无待复习错题',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      if (activeCount > 10) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _redoAllActive,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            '全部($activeCount)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 严格 全部 / 语文 / 数学 / 英语 筛选
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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

          // 方案 A：通栏暖纸细线错题本列表（无厚阴影卡片堆叠）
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
                    : Container(
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            top: BorderSide(color: _hairline, width: 0.9),
                          ),
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 28),
                          itemCount: _entries.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            thickness: 0.8,
                            color: _softRule,
                          ),
                          itemBuilder: (context, idx) =>
                              _buildWrongRow(_entries[idx]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildWrongRow(WrongBookEntry e) {
    final q = e.snapshot;
    final isDue = _isDue(e);
    final accent = e.mastered
        ? AppColors.sage
        : (isDue ? AppColors.bad : AppColors.textSecondary);

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Text(
          q.stem,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            height: 1.48,
            color: AppColors.textPrimary,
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
                '错 ${e.wrongCount} 次 · 连对 ${e.consecutiveCorrect}/2${e.mastered ? ' · 已掌握' : (isDue ? ' · 今日到期' : '')}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isDue ? FontWeight.w800 : FontWeight.w500,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
        children: [
          if (q.svgMarkup != null && q.svgMarkup!.isNotEmpty) ...[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 310),
                child: SvgPicture.string(q.svgMarkup!, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: e.mastered
                  ? const Color(0xFFEEF4F0)
                  : const Color(0xFFF6EFE0),
              border: Border(
                left: BorderSide(
                  color: e.mastered ? AppColors.sage : AppColors.warn,
                  width: 3,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '正确答案：${_fmtAnswer(q)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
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
                  for (final s in q.explanationSteps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '• $s',
                        style: const TextStyle(fontSize: 12.5, height: 1.52),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _redoList([e], '单题重做 · ${q.topic}'),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('重做此题'),
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                onPressed: () async {
                  await LocalDb.instance.toggleWrongMastered(
                    e.questionId,
                    !e.mastered,
                  );
                  await reload();
                  widget.onDataChanged();
                },
                icon: Icon(
                  e.mastered ? Icons.undo_rounded : Icons.check_circle_outline,
                  size: 17,
                ),
                label: Text(e.mastered ? '移回错题本' : '标记已掌握'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
