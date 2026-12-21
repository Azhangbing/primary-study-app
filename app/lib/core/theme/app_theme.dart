import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SubjectStyle {
  const SubjectStyle({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.primary,
    required this.softBg,
    required this.deep,
    required this.border,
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
  final Color border;
  final List<Color> gradient;
  final IconData icon;
  final String editionLabel;

  /// 语文：深绛朱砂
  static const chinese = SubjectStyle(
    code: 'chinese',
    label: '语文',
    shortLabel: '语',
    primary: Color(0xFF963422),
    softBg: Color(0xFFF1DED8),
    deep: Color(0xFF882E1E),
    border: Color(0xFFDFC0B6),
    gradient: [Color(0xFFB0432D), Color(0xFF882E1E)],
    icon: Icons.auto_stories_rounded,
    editionLabel: '统编版 · 2026新版',
  );

  /// 数学：深海藏蓝
  static const math = SubjectStyle(
    code: 'math',
    label: '数学',
    shortLabel: '数',
    primary: Color(0xFF1F4178),
    softBg: Color(0xFFDCE5F2),
    deep: Color(0xFF1C3664),
    border: Color(0xFFBDCDE3),
    gradient: [Color(0xFF2B508E), Color(0xFF1C3664)],
    icon: Icons.calculate_rounded,
    editionLabel: '人教版 · 2026新版',
  );

  /// 英语：深森墨绿
  static const english = SubjectStyle(
    code: 'english',
    label: '英语',
    shortLabel: '英',
    primary: Color(0xFF1C5741),
    softBg: Color(0xFFD9E8E1),
    deep: Color(0xFF194A38),
    border: Color(0xFFB8D1C6),
    gradient: [Color(0xFF266950), Color(0xFF194A38)],
    icon: Icons.translate_rounded,
    editionLabel: '人教PEP · 2026新版',
  );

  static const all = SubjectStyle(
    code: 'all',
    label: '全科',
    shortLabel: '全',
    primary: Color(0xFF3C347A),
    softBg: Color(0xFFE6DDF0),
    deep: Color(0xFF251F52),
    border: Color(0xFFCEC2DE),
    gradient: [Color(0xFF3C347A), Color(0xFF251F52)],
    icon: Icons.dashboard_rounded,
    editionLabel: '语数英 · 2026新版',
  );

  /// 全局统一严格排序：语文 → 数学 → 英语
  static const List<SubjectStyle> ordered = [chinese, math, english];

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
  static const Color canvas = Color(0xFFECEAE3);
  static const Color surface = Color(0xFFFAF9F5);
  static const Color surfaceAlt = Color(0xFFE2DFD5);
  static const Color chipIdle = Color(0xFFE5E1D7);
  static const Color indigo = Color(0xFF3C347A);
  static const Color indigoLight = Color(0xFF4E4594);
  static const Color indigoDeep = Color(0xFF251F52);
  static const Color indigoSoft = Color(0xFFE6DDF0);
  static const Color gold = Color(0xFFDFB44F);
  static const Color goldPill = Color(0xFFEEDEB8);
  static const Color goldSoft = Color(0xFFEFE3C8);
  static const Color goldBorder = Color(0xFFDDD0AF);
  static const Color goldInk = Color(0xFF251C0B);
  static const Color warn = Color(0xFF8B5710);
  static const Color sage = Color(0xFF1A6247);
  static const Color sageSoft = Color(0xFFD4E6DD);
  static const Color sageBorder = Color(0xFFB2CFC2);
  static const Color streak = Color(0xFF993C16);
  static const Color streakSoft = Color(0xFFEED8C8);
  static const Color streakBorder = Color(0xFFDFC4B0);
  static const Color bad = Color(0xFF9F2538);
  static const Color badSoft = Color(0xFFEED6D9);
  static const Color badBorder = Color(0xFFD8B2B8);
  static const Color terracotta = Color(0xFF963422);
  static const Color textPrimary = Color(0xFF1A1F2C);
  static const Color textSecondary = Color(0xFF535A6B);
  static const Color border = Color(0xFFD9D4C7);
  static const Color divider = Color(0xFFD9D4C7);

  /// 深色柔和专题图标色板
  static const List<({Color bg, Color fg})> topicPalette = [
    (bg: Color(0xFFF1DED8), fg: Color(0xFF8D3322)),
    (bg: Color(0xFFDCE5F2), fg: Color(0xFF23467D)),
    (bg: Color(0xFFD9E8E1), fg: Color(0xFF1F5C45)),
    (bg: Color(0xFFEFE3C8), fg: Color(0xFF7D4F12)),
    (bg: Color(0xFFE6DDF0), fg: Color(0xFF4A3478)),
    (bg: Color(0xFFD7E7ED), fg: Color(0xFF1B566E)),
    (bg: Color(0xFFEED8DC), fg: Color(0xFF8C2336)),
  ];

  static List<BoxShadow> paperShadow({Color? color, double opacity = 0.07}) => [
        BoxShadow(
          color: (color ?? textPrimary).withValues(alpha: opacity),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ];

  static BoxDecoration paperCard({
    Border? border,
    double radius = 20,
    Color? color,
  }) =>
      BoxDecoration(
        color: color ?? surface,
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: AppColors.border),
        boxShadow: paperShadow(opacity: 0.065),
      );
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: SubjectStyle.chinese.primary,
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
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
          );
        }),
      ),
    );
  }
}

enum FoxMood { idle, happy, encourage }

/// 升级版温润深色系小狐狸吉祥物（3 种陪伴表情）
class FoxMascot extends StatelessWidget {
  const FoxMascot({
    super.key,
    this.mood = FoxMood.idle,
    this.size = 44,
  });

  final FoxMood mood;
  final double size;

  String get _svg {
    String eyes =
        '<circle cx="24" cy="31" r="2.8" fill="#1A1F2C"/><circle cx="40" cy="31" r="2.8" fill="#1A1F2C"/>';
    String mouth =
        '<path d="M26 44 Q32 48 38 44" fill="none" stroke="#1A1F2C" stroke-width="2.2" stroke-linecap="round"/>';
    String extra = '';
    if (mood == FoxMood.happy) {
      eyes =
          '<path d="M20 32 Q24 27 28 32" fill="none" stroke="#1A1F2C" stroke-width="2.6" stroke-linecap="round"/>'
          '<path d="M36 32 Q40 27 44 32" fill="none" stroke="#1A1F2C" stroke-width="2.6" stroke-linecap="round"/>';
      mouth = '<path d="M25 43 Q32 51 39 43 Z" fill="#A8293C"/>';
      extra =
          '<circle cx="16.5" cy="38.5" r="3.4" fill="#E397A1" opacity="0.82"/>'
          '<circle cx="47.5" cy="38.5" r="3.4" fill="#E397A1" opacity="0.82"/>'
          '<path d="M53 11 L55 15 L59 17 L55 19 L53 23 L51 19 L47 17 L51 15 Z" fill="#DFB44F"/>';
    } else if (mood == FoxMood.encourage) {
      eyes =
          '<circle cx="24" cy="32" r="2.8" fill="#1A1F2C"/><circle cx="40" cy="32" r="2.8" fill="#1A1F2C"/>'
          '<path d="M19 26 L27 28" stroke="#1A1F2C" stroke-width="1.9" stroke-linecap="round"/>'
          '<path d="M45 26 L37 28" stroke="#1A1F2C" stroke-width="1.9" stroke-linecap="round"/>';
      mouth =
          '<path d="M27 45 Q32 43 37 45" fill="none" stroke="#1A1F2C" stroke-width="2.2" stroke-linecap="round"/>';
      extra =
          '<circle cx="49" cy="17" r="6" fill="#2B508E"/>'
          '<text x="49" y="20.5" text-anchor="middle" font-size="9" font-weight="bold" fill="#fff">!</text>';
    }
    return '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <polygon points="10,27 16,6 28,22" fill="#B85320"/>
  <polygon points="54,27 48,6 36,22" fill="#B85320"/>
  <polygon points="14,24 18,12 24,21" fill="#EBD09B" opacity="0.88"/>
  <polygon points="50,24 46,12 40,21" fill="#EBD09B" opacity="0.88"/>
  <ellipse cx="32" cy="36" rx="22" ry="19" fill="#CE6830"/>
  <path d="M12 37 C18 47, 26 53, 32 53 C38 53, 46 47, 52 37 C45 41, 38 41, 32 45 C26 41, 19 41, 12 37 Z" fill="#F8F1E4"/>
  $eyes
  <ellipse cx="32" cy="38.5" rx="3.4" ry="2.5" fill="#1A1F2C"/>
  $mouth
  $extra
</svg>
''';
  }

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size);
  }
}

/// 严格「语文 → 数学 → 英语」渐变切换栏
class SubjectGradientSwitcher extends StatelessWidget {
  const SubjectGradientSwitcher({
    super.key,
    required this.selectedCode,
    required this.onSelected,
  });

  final String selectedCode;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final s in SubjectStyle.ordered)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelected(s.code),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    gradient: selectedCode == s.code
                        ? LinearGradient(
                            colors: s.gradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: selectedCode == s.code
                        ? [
                            BoxShadow(
                              color: s.primary.withValues(alpha: 0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      s.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: selectedCode == s.code
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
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
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: style.softBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: style.border.withValues(alpha: 0.7)),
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
                  color: AppColors.border,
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
                      gradient: isSelected
                          ? const LinearGradient(
                              colors: [Color(0xFF3C347A), Color(0xFF251F52)],
                            )
                          : null,
                      color: isSelected
                          ? null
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
                            fontWeight: FontWeight.w800,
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
