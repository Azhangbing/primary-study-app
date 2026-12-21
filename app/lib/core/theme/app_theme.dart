import 'package:flutter/material.dart';

class SubjectStyle {
  const SubjectStyle({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.primary,
    required this.softBg,
    required this.gradient,
    required this.icon,
    required this.editionLabel,
  });

  final String code;
  final String label;
  final String shortLabel;
  final Color primary;
  final Color softBg;
  final List<Color> gradient;
  final IconData icon;
  final String editionLabel;

  static const chinese = SubjectStyle(
    code: 'chinese',
    label: '语文',
    shortLabel: '语',
    primary: Color(0xFFE05A2B),
    softBg: Color(0xFFFFF1EB),
    gradient: [Color(0xFFF27D42), Color(0xFFD94A22)],
    icon: Icons.auto_stories_rounded,
    editionLabel: '统编版 · 2026新版',
  );

  static const math = SubjectStyle(
    code: 'math',
    label: '数学',
    shortLabel: '数',
    primary: Color(0xFF2563EB),
    softBg: Color(0xFFEEF4FF),
    gradient: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    icon: Icons.calculate_rounded,
    editionLabel: '人教版 · 2026新版',
  );

  static const english = SubjectStyle(
    code: 'english',
    label: '英语',
    shortLabel: '英',
    primary: Color(0xFF059669),
    softBg: Color(0xFFECFDF5),
    gradient: [Color(0xFF10B981), Color(0xFF047857)],
    icon: Icons.translate_rounded,
    editionLabel: '人教PEP · 2026新版',
  );

  static const all = SubjectStyle(
    code: 'all',
    label: '全科综合',
    shortLabel: '全',
    primary: Color(0xFF4F46E5),
    softBg: Color(0xFFEEF2FF),
    gradient: [Color(0xFF6366F1), Color(0xFF4338CA)],
    icon: Icons.dashboard_rounded,
    editionLabel: '语数英 · 2026新版',
  );

  static SubjectStyle of(String code) {
    switch (code) {
      case 'chinese':
        return chinese;
      case 'math':
        return math;
      case 'english':
        return english;
      default:
        return all;
    }
  }
}

class AppColors {
  static const Color canvas = Color(0xFFF4F6FB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color divider = Color(0xFFE8ECF4);

  static List<BoxShadow> softShadow({Color? color, double opacity = 0.06}) => [
        BoxShadow(
          color: (color ?? const Color(0xFF0F172A)).withValues(alpha: opacity),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: Brightness.light,
      surface: AppColors.canvas,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 8,
        indicatorColor: const Color(0xFFEEF4FF),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF2563EB) : AppColors.textSecondary,
          );
        }),
      ),
    );
  }
}

/// 统一的「年级 + 科目」高辨识度彩色标签，例如：四上 · 数学
class GradeSubjectBadge extends StatelessWidget {
  const GradeSubjectBadge({
    super.key,
    required this.grade,
    required this.semester,
    required this.subject,
    this.compact = false,
  });

  final int grade;
  final String semester;
  final String subject;
  final bool compact;

  static String gradeShort(int grade, String semester) {
    const nums = ['', '一', '二', '三', '四', '五', '六'];
    final g = (grade >= 1 && grade <= 6) ? nums[grade] : '$grade';
    return '$g${semester == 'down' ? '下' : '上'}';
  }

  static String gradeFull(int grade, String semester) {
    const nums = ['', '一', '二', '三', '四', '五', '六'];
    final g = (grade >= 1 && grade <= 6) ? nums[grade] : '$grade';
    return '$g年级${semester == 'down' ? '下册' : '上册'}';
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(subject);
    final label = '${gradeShort(grade, semester)} · ${style.label}';
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: style.softBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: style.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 12 : 13, color: style.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: style.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 年级/学期选择底部弹窗（1-6年级全貌一目了然，目前开放四年级上册）
class GradePickerSheet extends StatelessWidget {
  const GradePickerSheet({
    super.key,
    required this.currentGrade,
    required this.currentSemester,
  });

  final int currentGrade;
  final String currentSemester;

  static Future<void> show(
    BuildContext context, {
    required int currentGrade,
    required String currentSemester,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GradePickerSheet(
        currentGrade: currentGrade,
        currentSemester: currentSemester,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '选择年级与学期',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '当前已上线 2026 秋季新版「四年级上册」，其他年级持续建设中',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.0,
              ),
              itemCount: 12,
              itemBuilder: (context, idx) {
                final g = (idx ~/ 2) + 1;
                final sem = idx.isEven ? 'up' : 'down';
                final isAvailable = g == 4 && sem == 'up';
                final isSelected = g == currentGrade && sem == currentSemester;
                final label = GradeSubjectBadge.gradeShort(g, sem);

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: isAvailable
                      ? () => Navigator.of(context).pop()
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${GradeSubjectBadge.gradeFull(g, sem)}内容正在建设中，敬请期待！',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF2563EB)
                          : (isAvailable
                              ? const Color(0xFFEEF4FF)
                              : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(14),
                      border: isSelected
                          ? null
                          : Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${label}册',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : (isAvailable
                                    ? const Color(0xFF2563EB)
                                    : AppColors.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          isAvailable ? '已上线' : '筹备中',
                          style: TextStyle(
                            fontSize: 10,
                            color: isSelected
                                ? Colors.white70
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
