import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/reward_service.dart';
import '../../core/theme/app_theme.dart';
import '../settings/settings_page.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.onOpenCourseSubject,
    required this.onOpenPracticeSpecial,
    required this.onOpenWrongBook,
    required this.onDataChanged,
  });

  final void Function(String subjectCode) onOpenCourseSubject;
  final void Function(String subjectCode, String topic) onOpenPracticeSpecial;
  final VoidCallback onOpenWrongBook;
  final VoidCallback onDataChanged;

  @override
  State<HomeTab> createState() => HomeTabState();
}

class HomeTabState extends State<HomeTab> {
  static const String _foxSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <polygon points="10,28 16,6 28,22" fill="#D97236"/>
  <polygon points="54,28 48,6 36,22" fill="#D97236"/>
  <ellipse cx="32" cy="36" rx="22" ry="19" fill="#DF7C3E"/>
  <path d="M12 37 C18 47, 26 53, 32 53 C38 53, 46 47, 52 37 C45 41, 38 41, 32 45 C26 41, 19 41, 12 37 Z" fill="#FFF7EC"/>
  <circle cx="24" cy="32" r="2.8" fill="#1F1B2E"/>
  <circle cx="40" cy="32" r="2.8" fill="#1F1B2E"/>
  <ellipse cx="32" cy="39" rx="3.4" ry="2.6" fill="#1F1B2E"/>
  <path d="M26 45 Q32 49 38 45" fill="none" stroke="#1F1B2E" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _decorPieSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">
  <circle cx="60" cy="60" r="56" fill="none" stroke="rgba(255,255,255,0.10)" stroke-width="1.5"/>
  <circle cx="60" cy="60" r="42" fill="#5B4BB0" fill-opacity="0.55"/>
  <path d="M60 60 L60 18 A42 42 0 0 1 102 60 Z" fill="#E8B84B"/>
</svg>
''';

  int _stars = 0;
  int _wrongCount = 0;
  List<DailyTaskItem> _tasks = RewardService.defaultTasks;
  Map<String, int> _qCounts = const {};

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final reward = await RewardService.instance.load();
    final stats = await LocalDb.instance.getStudyStats();
    final qCounts = await LocalDb.instance.getQuestionCountBySubject(
      grade: 4,
      semester: 'up',
    );
    if (mounted) {
      setState(() {
        _stars = reward.stars;
        _tasks = reward.tasks;
        _wrongCount = (stats['active_wrong'] as int?) ?? 0;
        _qCounts = qCounts;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _tasks.where((t) => t.done).length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // 顶部可爱头像 + 问候 + 星星奖励
          Row(
            children: [
              SvgPicture.string(_foxSvg, width: 48, height: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '你好，小朋友',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: () => GradePickerSheet.show(
                        context,
                        currentGrade: 4,
                        currentSemester: 'up',
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '四年级上册 · 人教版 · 今天也要加油',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.goldPill,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppColors.paperShadow(
                    color: AppColors.gold,
                    opacity: 0.35,
                  ),
                ),
                child: Text(
                  '星星 $_stars',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldInk,
                  ),
                ),
              ),
              IconButton(
                tooltip: '设置与更新',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.settings_outlined,
                  color: AppColors.textSecondary,
                  size: 21,
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SettingsPage(onDataChanged: widget.onDataChanged),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 深靛紫推荐精讲主卡片
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.indigoLight, AppColors.indigoDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: AppColors.paperShadow(
                color: AppColors.indigo,
                opacity: 0.28,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                children: [
                  Positioned(
                    right: -12,
                    top: 16,
                    child: SvgPicture.string(_decorPieSvg, width: 132, height: 132),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                '推荐专项',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              '2026新版 · 四年级上册',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '一般现在时专题',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '英语 · 核心时态 · 配套 ${_qCounts['english'] ?? 1016} 道英语题库',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.84),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            onPressed: () => widget.onOpenPracticeSpecial(
                              'english',
                              '一般现在时',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: AppColors.goldInk,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text(
                              '进入练习',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // 我的学科（四格柔和圆角方块）
          const Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '我的学科',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Spacer(),
              Text(
                '点击直达',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SubjectSquare(
                  char: '语',
                  label: '语文',
                  sub: '${_qCounts['chinese'] ?? 0} 题',
                  bg: SubjectStyle.chinese.softBg,
                  onTap: () => widget.onOpenCourseSubject('chinese'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubjectSquare(
                  char: '数',
                  label: '数学',
                  sub: '${_qCounts['math'] ?? 0} 题',
                  bg: SubjectStyle.math.softBg,
                  onTap: () => widget.onOpenCourseSubject('math'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubjectSquare(
                  char: '英',
                  label: '英语',
                  sub: '${_qCounts['english'] ?? 0} 题',
                  bg: SubjectStyle.english.softBg,
                  onTap: () => widget.onOpenCourseSubject('english'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubjectSquare(
                  char: '错',
                  label: '错题本',
                  sub: '待复习 $_wrongCount',
                  bg: const Color(0xFFE2D9F0),
                  badge: _wrongCount > 0 ? _wrongCount : null,
                  onTap: widget.onOpenWrongBook,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // 今日任务（可点击打卡加星星）
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppColors.paperCard(radius: 24),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      '今日任务',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$doneCount / ${_tasks.length}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _tasks.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final res =
                          await RewardService.instance.toggleTask(_tasks[i].id);
                      if (mounted) {
                        setState(() {
                          _stars = res.stars;
                          _tasks = res.tasks;
                        });
                      }
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _tasks[i].done
                                ? AppColors.sage
                                : Colors.transparent,
                            border: _tasks[i].done
                                ? null
                                : Border.all(
                                    color: const Color(0xFFD5CEC0),
                                    width: 1.8,
                                  ),
                          ),
                          child: _tasks[i].done
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _tasks[i].title,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: _tasks[i].done
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                              decoration: _tasks[i].done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '+${_tasks[i].reward} 星',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF3D3220),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectSquare extends StatelessWidget {
  const _SubjectSquare({
    required this.char,
    required this.label,
    required this.sub,
    required this.bg,
    required this.onTap,
    this.badge,
  });

  final String char;
  final String label;
  final String sub;
  final Color bg;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Text(
                      char,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                if (badge != null)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.terracotta,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$badge',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
