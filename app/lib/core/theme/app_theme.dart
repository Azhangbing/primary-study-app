import 'package:flutter/material.dart';

class SubjectStyle {
  const SubjectStyle({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.primary,
    required this.softBg,
    required this.deep,
    required this.gradient,
    required this.icon,
    required this.editionLabel,
  });

  final String code;
  final String label;
  final String shortLabel;
  final Color primary;
  final Color softBg;
  final Color deep;
  final List<Color> gradient;
  final IconData icon;
  final String editionLabel;

  static const chinese = SubjectStyle(
    code: 'chinese',
    label: '语文',
    shortLabel: '语',
    primary: Color(0xFFC45334),
    softBg: Color(0xFFF4DBD0),
    deep: Color(0xFF8B321C),
    gradient: [Color(0xFFD66A48), Color(0xFFC45334)],
    icon: Icons.auto_stories_rounded,
    editionLabel: '统编版 · 2026新版',
  );

  static const math = SubjectStyle(
    code: 'math',
    label: '数学',
    shortLabel: '数',
    primary: Color(0xFF355FA8),
    softBg: Color(0xFFD5E2F1),
    deep: Color(0xFF244175),
    gradient: [Color(0xFF4B77C2), Color(0xFF355FA8)],
    icon: Icons.calculate_rounded,
    editionLabel: '人教版 · 2026新版',
  );

  static const english = SubjectStyle(
    code: 'english',
    label: '英语',
    shortLabel: '英',
    primary: Color(0xFF3A7D5C),
    softBg: Color(0xFFD4E8DC),
    deep: Color(0xFF23523B),
    gradient: [Color(0xFF4F9471), Color(0xFF3A7D5C)],
    icon: Icons.translate_rounded,
    editionLabel: '人教PEP · 2026新版',
  );

  static const all = SubjectStyle(
    code: 'all',
    label: '全科',
    shortLabel: '全',
    primary: Color(0xFF3B2D86),
    softBg: Color(0xFFE2D9F0),
    deep: Color(0xFF2A1F64),
    gradient: [Color(0xFF433297), Color(0xFF332578)],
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
  static const Color canvas = Color(0xFFF6F2E9);
  static const Color surface = Color(0xFFFFFCF6);
  static const Color surfaceAlt = Color(0xFFECE6DA);
  static const Color chipIdle = Color(0xFFF2ECE0);
  static const Color indigo = Color(0xFF3B2D86);
  static const Color indigoLight = Color(0xFF433297);
  static const Color indigoDeep = Color(0xFF332578);
  static const Color indigoSoft = Color(0xFFEAE4F6);
  static const Color gold = Color(0xFFE8B84B);
  static const Color goldPill = Color(0xFFF2CB63);
  static const Color goldSoft = Color(0xFFF7ECD0);
  static const Color goldInk = Color(0xFF27203A);
  static const Color sage = Color(0xFF3E7A56);
  static const Color terracotta = Color(0xFFC45334);
  static const Color textPrimary = Color(0xFF1F1B2E);
  static const Color textSecondary = Color(0xFF6B6577);
  static const Color border = Color(0xFFEFE9DC);
  static const Color divider = Color(0xFFEAE3D5);

  static List<BoxShadow> paperShadow({Color? color, double opacity = 0.06}) => [
        BoxShadow(
          color: (color ?? indigo).withValues(alpha: opacity),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static BoxDecoration paperCard({Border? border, double radius = 22}) =>
      BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: AppColors.border),
        boxShadow: paperShadow(opacity: 0.055),
      );
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.indigo,
      brightness: Brightness.light,
      surface: AppColors.canvas,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        indicatorColor: AppColors.indigoSoft,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.indigo : const Color(0xFF736D7E),
          );
        }),
      ),
    );
  }
}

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
        horizontal: compact ? 8 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: style.softBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 12 : 13, color: style.deep),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: style.deep,
            ),
          ),
        ],
      ),
    );
  }
}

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
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                  color: const Color(0xFFD6CFC2),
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
              '当前已上线：四年级上册（2026新版 · 统编语文 / 人教数学 / 人教PEP英语）',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                                '${GradeSubjectBadge.gradeFull(g, sem)}内容正在筹备中，敬请期待！',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.indigo
                          : (isAvailable
                              ? AppColors.indigoSoft
                              : AppColors.chipIdle),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$label册',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : (isAvailable
                                    ? AppColors.indigo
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
