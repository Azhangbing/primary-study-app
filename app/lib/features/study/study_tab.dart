import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../models/study_models.dart';
import 'lesson_detail_page.dart';

class StudyTab extends StatefulWidget {
  const StudyTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<StudyTab> createState() => StudyTabState();
}

class StudyTabState extends State<StudyTab> {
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

  Future<void> reload() async {
    setState(() => _loading = true);
    final nodes = await LocalDb.instance.getCurriculumNodes(
      grade: 4,
      semester: 'up',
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

  Color _subjectColor(String code) {
    switch (code) {
      case 'chinese':
        return const Color(0xFFD97706);
      case 'math':
        return const Color(0xFF2563EB);
      case 'english':
        return const Color(0xFF059669);
      default:
        return Colors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final units = _nodes.where((n) => n.nodeType == 'unit').toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          color: cs.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '四年级上册 · 2026新版',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '1-3/5-6 年级后续扩展',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final s in SubjectType.values)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: s == SubjectType.english ? 0 : 8,
                        ),
                        child: ChoiceChip(
                          label: SizedBox(
                            width: double.infinity,
                            child: Center(child: Text(s.label)),
                          ),
                          selected: _selectedSubject == s.code,
                          selectedColor:
                              _subjectColor(s.code).withValues(alpha: 0.16),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _selectedSubject == s.code
                                ? _subjectColor(s.code)
                                : cs.onSurface,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedSubject = s.code);
                            reload();
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: units.length,
                  itemBuilder: (context, idx) {
                    final unit = units[idx];
                    final lessons = _nodes
                        .where((n) => n.parentId == unit.id)
                        .toList();
                    final unitKpCount = lessons.fold<int>(
                      _kpCounts[unit.id] ?? 0,
                      (sum, l) => sum + (_kpCounts[l.id] ?? 0),
                    );
                    final unitQCount = lessons.fold<int>(
                      _qCounts[unit.id] ?? 0,
                      (sum, l) => sum + (_qCounts[l.id] ?? 0),
                    );

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: cs.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: idx == 0 || unitKpCount > 0,
                          leading: CircleAvatar(
                            backgroundColor: _subjectColor(_selectedSubject)
                                .withValues(alpha: 0.14),
                            child: Text(
                              '${idx + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _subjectColor(_selectedSubject),
                              ),
                            ),
                          ),
                          title: Text(
                            unit.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            '${unit.subtitle} · 讲解 $unitKpCount · 题目 $unitQCount',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          children: [
                            for (final lesson in lessons)
                              ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 2,
                                ),
                                leading: Icon(
                                  (_kpCounts[lesson.id] ?? 0) > 0
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 19,
                                  color: (_kpCounts[lesson.id] ?? 0) > 0
                                      ? _subjectColor(_selectedSubject)
                                      : cs.outline,
                                ),
                                title: Text(lesson.title),
                                subtitle: Text(
                                  lesson.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: (_qCounts[lesson.id] ?? 0) > 0
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: cs.surfaceContainerHighest,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${_qCounts[lesson.id]} 题',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      )
                                    : null,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          LessonDetailPage(node: lesson),
                                    ),
                                  );
                                  widget.onDataChanged();
                                },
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
