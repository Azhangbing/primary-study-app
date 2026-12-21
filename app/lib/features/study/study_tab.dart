import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import 'lesson_detail_page.dart';

class StudyTab extends StatefulWidget {
  const StudyTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<StudyTab> createState() => StudyTabState();
}

class StudyTabState extends State<StudyTab> {
  static const int _grade = 4;
  static const String _semester = 'up';

  String _selectedSubject = 'chinese';
  List<CurriculumNode> _nodes = const [];
  Map<String, int> _kpCounts = const {};
  Map<String, int> _qCounts = const {};
  Map<String, int> _subjectQCounts = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() => _loading = true);
    final nodes = await LocalDb.instance.getCurriculumNodes(
      grade: _grade,
      semester: _semester,
      subject: _selectedSubject,
    );
    final kpCounts = await LocalDb.instance.getKpCountByNode();
    final qCounts = await LocalDb.instance.getQuestionCountByNode();
    final subjectQCounts = await LocalDb.instance.getQuestionCountBySubject(
      grade: _grade,
      semester: _semester,
    );
    if (mounted) {
      setState(() {
        _nodes = nodes;
        _kpCounts = kpCounts;
        _qCounts = qCounts;
        _subjectQCounts = subjectQCounts;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(_selectedSubject);
    final units = _nodes.where((n) => n.nodeType == 'unit').toList();
    final lessonsTotal = _nodes.where((n) => n.nodeType == 'lesson').length;
    final subQuestions = _subjectQCounts[_selectedSubject] ?? 0;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 渐变年级 + 当前科目 Hero 横幅
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: style.gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppColors.softShadow(
                      color: style.primary,
                      opacity: 0.28,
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
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.school_rounded,
                                      size: 15, color: Colors.white),
                                  SizedBox(width: 5),
                                  Text(
                                    '四年级上册',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(Icons.keyboard_arrow_down_rounded,
                                      size: 16, color: Colors.white),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              style.editionLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(style.icon, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${style.label}知识图谱',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${units.length} 个单元 · $lessonsTotal 课 · $subQuestions 道精选练习题',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    '切换科目',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                // 3 张醒目彩色科目卡片
                Row(
                  children: [
                    for (final s in const [
                      SubjectStyle.chinese,
                      SubjectStyle.math,
                      SubjectStyle.english,
                    ])
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: s.code == 'english' ? 0 : 10,
                          ),
                          child: _SubjectSelectCard(
                            style: s,
                            selected: _selectedSubject == s.code,
                            questionCount: _subjectQCounts[s.code] ?? 0,
                            onTap: () {
                              setState(() => _selectedSubject = s.code);
                              reload();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 10),
                  child: Row(
                    children: [
                      Text(
                        '${style.label}单元目录',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      const GradeSubjectBadge(
                        grade: _grade,
                        semester: _semester,
                        subject: 'all',
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_loading)
          const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: SliverList.builder(
              itemCount: units.length,
              itemBuilder: (context, idx) {
                final unit = units[idx];
                final lessons =
                    _nodes.where((n) => n.parentId == unit.id).toList();
                final unitKpCount = lessons.fold<int>(
                  _kpCounts[unit.id] ?? 0,
                  (sum, l) => sum + (_kpCounts[l.id] ?? 0),
                );
                final unitQCount = lessons.fold<int>(
                  _qCounts[unit.id] ?? 0,
                  (sum, l) => sum + (_qCounts[l.id] ?? 0),
                );

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppColors.softShadow(opacity: 0.05),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        initiallyExpanded: idx == 0,
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: style.softBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '${idx + 1}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: style.primary,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          unit.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MiniStatChip(
                                text: '讲解 $unitKpCount',
                                color: style.primary,
                                bg: style.softBg,
                              ),
                              _MiniStatChip(
                                text: '题库 $unitQCount 题',
                                color: const Color(0xFF475569),
                                bg: const Color(0xFFF1F5F9),
                              ),
                            ],
                          ),
                        ),
                        children: [
                          const Divider(height: 1, color: AppColors.divider),
                          for (final lesson in lessons)
                            InkWell(
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        LessonDetailPage(node: lesson),
                                  ),
                                );
                                widget.onDataChanged();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      (_kpCounts[lesson.id] ?? 0) > 0
                                          ? Icons.menu_book_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      size: 20,
                                      color: (_kpCounts[lesson.id] ?? 0) > 0
                                          ? style.primary
                                          : Colors.grey.shade400,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            lesson.title,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          if (lesson.subtitle.isNotEmpty)
                                            Text(
                                              lesson.subtitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if ((_qCounts[lesson.id] ?? 0) > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: style.softBg,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${_qCounts[lesson.id]}题',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: style.primary,
                                          ),
                                        ),
                                      )
                                    else
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.grey.shade400,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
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

class _SubjectSelectCard extends StatelessWidget {
  const _SubjectSelectCard({
    required this.style,
    required this.selected,
    required this.questionCount,
    required this.onTap,
  });

  final SubjectStyle style;
  final bool selected;
  final int questionCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? style.primary : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: selected
              ? AppColors.softShadow(color: style.primary, opacity: 0.25)
              : AppColors.softShadow(opacity: 0.04),
          border: Border.all(
            color: selected ? style.primary : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.22)
                    : style.softBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                style.icon,
                color: selected ? Colors.white : style.primary,
                size: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              style.label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$questionCount 道题',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({
    required this.text,
    required this.color,
    required this.bg,
  });

  final String text;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
