import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/db/local_db.dart';
import '../../core/services/reward_service.dart';
import '../../core/theme/app_theme.dart';
import '../history/history_tab.dart';
import '../settings/settings_page.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<ProfileTab> createState() => ProfileTabState();
}

class ProfileTabState extends State<ProfileTab> {
  static const int _grade = 4;
  static const String _semester = 'up';

  int _stars = 0;
  int _streak = 0;
  Map<String, dynamic> _stats = const {'total': 0, 'accuracy': 0.0};
  Map<String, ({int qTotal, int attempts, int correct, int doneLessons, int totalLessons})>
      _overview = const {};
  String _versionText = 'v0.9.0';
  int _totalQuestions = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final reward = await RewardService.instance.loadSummary();
    final stats = await LocalDb.instance.getStudyStats();
    final overview = await LocalDb.instance.getSubjectOverview(
      grade: _grade,
      semester: _semester,
    );
    final info = await PackageInfo.fromPlatform();
    final totalQ = overview.values.fold<int>(0, (sum, v) => sum + v.qTotal);

    if (mounted) {
      setState(() {
        _stars = reward.stars;
        _streak = reward.streak;
        _stats = stats;
        _overview = overview;
        _versionText = 'v${info.version}';
        _totalQuestions = totalQ;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final acc = ((_stats['accuracy'] as double) * 100).round();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // 深靛紫学情头卡 + 开心小狐狸
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3C347A), Color(0xFF251F52)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.indigoDeep.withValues(alpha: 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Center(
                      child: FoxMascot(mood: FoxMood.happy, size: 48),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '我的学情 · 四年级上册',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '学习记录 100% 仅保存在手机本地',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3 个深色调激励统计块
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    value: '$_streak 天',
                    label: '连续学习',
                    bg: AppColors.streakSoft,
                    border: AppColors.streakBorder,
                    fg: AppColors.streak,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    value: '$acc%',
                    label: '总正确率',
                    bg: AppColors.sageSoft,
                    border: AppColors.sageBorder,
                    fg: AppColors.sage,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    value: '$_stars',
                    label: '累计星星',
                    bg: AppColors.goldSoft,
                    border: AppColors.goldBorder,
                    fg: AppColors.warn,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 严格 语 / 数 / 英 掌握概览（统一暖纸细线风）
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '三科掌握概览（语 / 数 / 英）',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < SubjectStyle.ordered.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _buildSubjectBar(SubjectStyle.ordered[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 练习历史 & 设置入口（统一暖纸细线风）
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.history_rounded,
                      color: AppColors.indigo,
                    ),
                    title: const Text(
                      '练习历史记录',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '累计作答 ${_stats['total']} 题，点击查看解析回放',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('练习历史')),
                            body: const HistoryTab(),
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppColors.divider),
                  ListTile(
                    leading: const Icon(
                      Icons.system_update_rounded,
                      color: AppColors.textSecondary,
                    ),
                    title: const Text(
                      '设置、偏好与档案备份',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '大字模式 · 英语慢速 · 换机备份 · $_versionText',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              SettingsPage(onDataChanged: widget.onDataChanged),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppColors.divider),
                  ListTile(
                    leading: const Icon(
                      Icons.library_books_rounded,
                      color: AppColors.sage,
                    ),
                    title: const Text(
                      '题库状态',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    trailing: Text(
                      '内置 $_totalQuestions 题',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.sage,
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
  }

  Widget _buildSubjectBar(SubjectStyle s) {
    final o = _overview[s.code];
    final qTotal = o?.qTotal ?? 0;
    final doneL = o?.doneLessons ?? 0;
    final totalL = o?.totalLessons ?? 0;
    final att = o?.attempts ?? 0;
    final ok = o?.correct ?? 0;
    final pct = att > 0
        ? (ok / att)
        : (totalL > 0 ? doneL / totalL : 0.0);
    final pctText = att > 0 ? '正确率 ${(pct * 100).round()}%' : '已学 $doneL/$totalL 课';

    return Column(
      children: [
        Row(
          children: [
            Text(
              s.label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: s.primary,
              ),
            ),
            const Spacer(),
            Text(
              '$pctText · $qTotal 题',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: AppColors.surfaceAlt,
            valueColor: AlwaysStoppedAnimation(s.primary),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.bg,
    required this.border,
    required this.fg,
  });

  final String value;
  final String label;
  final Color bg;
  final Color border;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: AppColors.paperCard(
        color: bg,
        border: Border.all(color: border),
        radius: 18,
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
