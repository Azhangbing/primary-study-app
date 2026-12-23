import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/services/reward_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../study/lesson_detail_page.dart';

class LearnTab extends StatefulWidget {
  const LearnTab({
    super.key,
    required this.selectedSubject,
    required this.onSubjectChanged,
    required this.onOpenPracticeForSubject,
    required this.onDataChanged,
  });

  final String selectedSubject;
  final ValueChanged<String> onSubjectChanged;
  final ValueChanged<String> onOpenPracticeForSubject;
  final VoidCallback onDataChanged;

  @override
  State<LearnTab> createState() => LearnTabState();
}

class LearnTabState extends State<LearnTab> {
  static const int _grade = 4;
  static const String _semester = 'up';
  static const Color _tocHairline = Color(0xFFD9D4C7);
  static const Color _rowHairline = Color(0xFFE7E2D4);

  static const Map<String, List<({Color color, Color soft})>> _unitPalettes = {
    'chinese': [
      (color: Color(0xFF9B3926), soft: Color(0xFFF1DED8)),
      (color: Color(0xFF9A5A14), soft: Color(0xFFEFE3C8)),
      (color: Color(0xFF1E635C), soft: Color(0xFFD5E7E4)),
    ],
    'math': [
      (color: Color(0xFF23467D), soft: Color(0xFFDCE5F2)),
      (color: Color(0xFF4E3582), soft: Color(0xFFE6DDF0)),
      (color: Color(0xFF1D5C75), soft: Color(0xFFD7E7ED)),
    ],
    'english': [
      (color: Color(0xFF1F5B45), soft: Color(0xFFD9E8E1)),
      (color: Color(0xFF1F5278), soft: Color(0xFFD7E7ED)),
      (color: Color(0xFF4F3B78), soft: Color(0xFFE6DDF0)),
    ],
  };

  List<CurriculumNode> _nodes = const [];
  Map<String, int> _qCounts = const {};
  Map<String, int> _kpCounts = const {};
  Map<String, String> _kpTitlesByNode = const {};
  Map<String, ({String status, int stars, String lastViewedAt})> _progress =
      const {};
  CurriculumNode? _continueNode;
  int _stars = 0;
  int _streak = 0;
  final Map<String, int> _expandedUnitIdx = {
    'chinese': 0,
    'math': 0,
    'english': 0,
  };
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant LearnTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSubject != widget.selectedSubject) {
      reload();
    }
  }

  Future<void> reload() async {
    final subject = widget.selectedSubject;
    final reward = await RewardService.instance.loadSummary();
    final nodes = await LocalDb.instance.getCurriculumNodes(
      grade: _grade,
      semester: _semester,
      subject: subject,
    );
    final qCounts = await LocalDb.instance.getQuestionCountByNode();
    final kpCounts = await LocalDb.instance.getKpCountByNode();
    final progress = await LocalDb.instance.getLessonProgressMap();
    final lastLesson = await LocalDb.instance.getLastViewedLesson(
      grade: _grade,
      semester: _semester,
      subject: subject,
    );

    final lessons = nodes.where((n) => n.nodeType == 'lesson').toList();
    final kpTitles = <String, String>{};
    for (final l in lessons) {
      final kps = await LocalDb.instance.getKnowledgePointsByNode(l.id);
      if (kps.isNotEmpty) {
        kpTitles[l.id] = kps.first.title;
      }
    }

    CurriculumNode? fallback = lastLesson;
    if (fallback == null && lessons.isNotEmpty) {
      fallback = lessons.firstWhere(
        (l) => progress[l.id]?.status != 'done',
        orElse: () => lessons.first,
      );
    }

    if (mounted) {
      setState(() {
        _stars = reward.stars;
        _streak = reward.streak;
        _nodes = nodes;
        _qCounts = qCounts;
        _kpCounts = kpCounts;
        _progress = progress;
        _kpTitlesByNode = kpTitles;
        _continueNode = fallback;
        _loading = false;
      });
    }
  }

  String? _unitTitleFor(CurriculumNode node) {
    if (node.parentId == null) return null;
    for (final n in _nodes) {
      if (n.id == node.parentId) return n.title;
    }
    return null;
  }

  Future<void> _openLesson(CurriculumNode node) async {
    final openSpecial = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LessonDetailPage(
          node: node,
          unitTitle: _unitTitleFor(node),
        ),
      ),
    );
    await reload();
    widget.onDataChanged();
    if (openSpecial == true && mounted) {
      widget.onOpenPracticeForSubject(node.subject);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(widget.selectedSubject);
    final units = _nodes.where((n) => n.nodeType == 'unit').toList();
    final allLessons = _nodes.where((n) => n.nodeType == 'lesson').toList();
    final doneLessons =
        allLessons.where((l) => _progress[l.id]?.status == 'done').length;
    final totalQuestions =
        allLessons.fold<int>(0, (sum, l) => sum + (_qCounts[l.id] ?? 0));
    final overallPct = allLessons.isEmpty
        ? 0
        : (doneLessons / allLessons.length * 100).round();
    final palette =
        _unitPalettes[widget.selectedSubject] ?? _unitPalettes['chinese']!;
    final openIdx = _expandedUnitIdx[widget.selectedSubject] ?? 0;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.only(top: 10, bottom: 28),
          children: [
            // 顶部陪伴栏 + 语数英切换 + 继续学习主卡
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      const FoxMascot(mood: FoxMood.idle, size: 42),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => GradePickerSheet.show(
                            context,
                            currentGrade: _grade,
                            currentSemester: _semester,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '四年级上册',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                              Text(
                                style.editionLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _StatPill(
                        icon: Icons.local_fire_department_rounded,
                        text: '$_streak天',
                        bg: AppColors.streakSoft,
                        fg: AppColors.streak,
                      ),
                      const SizedBox(width: 6),
                      _StatPill(
                        icon: Icons.star_rounded,
                        text: '$_stars',
                        bg: AppColors.goldSoft,
                        fg: AppColors.warn,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 严格 语文 → 数学 → 英语 渐变切换栏
                  SubjectGradientSwitcher(
                    selectedCode: widget.selectedSubject,
                    onSelected: widget.onSubjectChanged,
                  ),
                  const SizedBox(height: 14),

                  // 深色宝石渐变「继续学习」主卡 + 探头小狐狸
                  if (_continueNode != null)
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: style.gradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: style.primary.withValues(alpha: 0.28),
                            blurRadius: 18,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          children: [
                            Positioned(
                              right: -22,
                              top: -22,
                              child: Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 28,
                              bottom: -24,
                              child: Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.22),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '继续学习 · 进度 $overallPct%',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              _continueNode!.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '知识点：${_kpTitlesByNode[_continueNode!.id] ?? _continueNode!.subtitle}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.white
                                                    .withValues(alpha: 0.88),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const FoxMascot(
                                        mood: FoxMood.happy,
                                        size: 54,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: overallPct / 100,
                                      minHeight: 7,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.24),
                                      valueColor: const AlwaysStoppedAnimation(
                                        AppColors.gold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${units.length} 单元 · ${allLessons.length} 课 · $totalQuestions 题',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.white
                                                .withValues(alpha: 0.85),
                                          ),
                                        ),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            _openLesson(_continueNode!),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.gold,
                                          foregroundColor: AppColors.goldInk,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 9,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                        ),
                                        child: const Text(
                                          '进入学习 →',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 方案 A：纸质教辅目录风（通栏暖纸底 + 无框细线课时行）
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Text(
                    '课程目录',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: style.primary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(height: 0.8, color: _tocHairline),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '已学 $doneLessons / ${allLessons.length} 课',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border.symmetric(
                    horizontal: BorderSide(color: _tocHairline, width: 0.9),
                  ),
                ),
                child: Column(
                  children: [
                    for (var idx = 0; idx < units.length; idx++) ...[
                      if (idx > 0)
                        const Divider(
                          height: 1,
                          thickness: 0.9,
                          color: _tocHairline,
                        ),
                      _buildUnitSection(
                        units[idx],
                        idx,
                        openIdx == idx,
                        palette[idx % palette.length],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitSection(
    CurriculumNode unit,
    int idx,
    bool expanded,
    ({Color color, Color soft}) p,
  ) {
    final lessons = _nodes.where((n) => n.parentId == unit.id).toList();
    final doneCount =
        lessons.where((l) => _progress[l.id]?.status == 'done').length;
    final unitQ = lessons.fold<int>(
      _qCounts[unit.id] ?? 0,
      (sum, l) => sum + (_qCounts[l.id] ?? 0),
    );
    final unitPct = lessons.isEmpty ? 0.0 : doneCount / lessons.length;

    return Column(
      children: [
        // 通栏单元标题条（左侧序号色块 + 细进度条 + 已学数）
        InkWell(
          onTap: () {
            setState(() {
              _expandedUnitIdx[widget.selectedSubject] = expanded ? -1 : idx;
            });
          },
          child: Container(
            decoration: BoxDecoration(
              color: expanded
                  ? p.soft.withValues(alpha: 0.36)
                  : Colors.transparent,
              border: Border(
                left: BorderSide(
                  color: expanded ? p.color : Colors.transparent,
                  width: 3.5,
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: expanded ? p.color : p.soft,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Center(
                    child: Text(
                      '${idx + 1}'.padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: expanded ? Colors.white : p.color,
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
                        unit.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          SizedBox(
                            width: 58,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: unitPct,
                                minHeight: 3.5,
                                backgroundColor: AppColors.surfaceAlt,
                                valueColor: AlwaysStoppedAnimation(p.color),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '已学 $doneCount/${lessons.length} 课 · $unitQ 题',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.chevron_right_rounded,
                  size: 20,
                  color: expanded ? p.color : AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        // 无外框细分隔线课时行
        if (expanded) ...[
          const Divider(height: 1, thickness: 0.8, color: _rowHairline),
          for (var i = 0; i < lessons.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 0.7,
                indent: 46,
                endIndent: 16,
                color: _rowHairline,
              ),
            _buildLessonRow(lessons[i], p),
          ],
        ],
      ],
    );
  }

  Widget _buildLessonRow(
    CurriculumNode lesson,
    ({Color color, Color soft}) p,
  ) {
    final prog = _progress[lesson.id];
    final status = prog?.status ?? 'todo';
    final qCount = _qCounts[lesson.id] ?? 0;
    final kpCount = _kpCounts[lesson.id] ?? 0;
    final kpTitle = _kpTitlesByNode[lesson.id] ??
        (lesson.subtitle.isNotEmpty ? lesson.subtitle : '点击查看本课精讲');

    final String statusLabel =
        status == 'done' ? '已学' : (status == 'doing' ? '在学' : '');
    final Color statusColor =
        status == 'done' ? AppColors.sage : p.color;

    return InkWell(
      onTap: () => _openLesson(lesson),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 12, 16, 12),
        child: Row(
          children: [
            // 极简圆点/圆环进度标记
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: status == 'done'
                    ? AppColors.sage
                    : (status == 'doing' ? p.color : Colors.transparent),
                border: status == 'todo'
                    ? Border.all(color: const Color(0xFFC5BEB0), width: 1.5)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          lesson.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.8,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (statusLabel.isNotEmpty) ...[
                        const SizedBox(width: 7),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2.5),
                  Text(
                    kpCount > 0 ? '知识点：$kpTitle' : lesson.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              qCount > 0 ? '$qCount题 ›' : '精讲 ›',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: qCount > 0 ? p.color : AppColors.warn,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.text,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
