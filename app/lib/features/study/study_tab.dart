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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void selectSubject(String code) {
    if (_selectedSubject != code) {
      setState(() => _selectedSubject = code);
      reload();
    }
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
    if (mounted) {
      setState(() {
        _nodes = nodes;
        _kpCounts = kpCounts;
        _qCounts = qCounts;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(_selectedSubject);
    final units = _nodes.where((n) => n.nodeType == 'unit').toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              // 三科分段切换
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    for (final s in const [
                      SubjectStyle.chinese,
                      SubjectStyle.math,
                      SubjectStyle.english,
                    ])
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => selectSubject(s.code),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _selectedSubject == s.code
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _selectedSubject == s.code
                                        ? s.primary
                                        : const Color(0xFFC5BDB0),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  s.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: _selectedSubject == s.code
                                        ? s.deep
                                        : AppColors.textSecondary,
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
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    style.editionLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '共 ${units.length} 个单元',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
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
                      decoration: AppColors.paperCard(radius: 20),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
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
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: style.deep,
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
                            subtitle: Text(
                              '讲解 $unitKpCount · 练习 $unitQCount 题',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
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
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: style.softBg,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            style.shortLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: style.deep,
                                            ),
                                          ),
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
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              if (lesson.subtitle.isNotEmpty)
                                                Text(
                                                  lesson.subtitle,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          (_qCounts[lesson.id] ?? 0) > 0
                                              ? '${_qCounts[lesson.id]}题 ›'
                                              : '讲解 ›',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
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
