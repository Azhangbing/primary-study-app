import 'package:flutter/material.dart';

import '../../core/db/local_db.dart';
import '../../core/services/reward_service.dart';
import '../../core/theme/app_theme.dart';
import '../history/history_tab.dart';
import '../wrong_book/review_tab.dart';

class GrowthTab extends StatefulWidget {
  const GrowthTab({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<GrowthTab> createState() => GrowthTabState();
}

class GrowthTabState extends State<GrowthTab> {
  int _mode = 0; // 0 = 练习历史, 1 = 错题本
  int _stars = 0;
  Map<String, dynamic> _stats = const {
    'total': 0,
    'accuracy': 0.0,
    'active_wrong': 0,
  };

  final GlobalKey<HistoryTabState> _historyKey = GlobalKey<HistoryTabState>();
  final GlobalKey<ReviewTabState> _reviewKey = GlobalKey<ReviewTabState>();

  @override
  void initState() {
    super.initState();
    reload();
  }

  void openMode(int mode) {
    setState(() => _mode = mode);
    reload();
  }

  Future<void> reload() async {
    final reward = await RewardService.instance.load();
    final stats = await LocalDb.instance.getStudyStats();
    _historyKey.currentState?.reload();
    _reviewKey.currentState?.reload();
    if (mounted) {
      setState(() {
        _stars = reward.stars;
        _stats = stats;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final acc = ((_stats['accuracy'] as double) * 100).round();
    final wrongCnt = (_stats['active_wrong'] as int?) ?? 0;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppColors.paperCard(radius: 22),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '累计获得激励',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '⭐ $_stars 颗星',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _MiniMetric(label: '做题', value: '${_stats['total']}'),
                    const SizedBox(width: 20),
                    _MiniMetric(
                      label: '正确率',
                      value: '$acc%',
                      color: AppColors.sage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _mode = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _mode == 0 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '练习历史',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _mode == 0
                                    ? AppColors.indigo
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _mode = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _mode == 1 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '错题本（$wrongCnt）',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _mode == 1
                                    ? AppColors.terracotta
                                    : AppColors.textSecondary,
                              ),
                            ),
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
        Expanded(
          child: IndexedStack(
            index: _mode,
            children: [
              HistoryTab(key: _historyKey),
              ReviewTab(key: _reviewKey, onDataChanged: widget.onDataChanged),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    this.color = AppColors.indigo,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
