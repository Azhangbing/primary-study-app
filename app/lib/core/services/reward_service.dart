import 'package:shared_preferences/shared_preferences.dart';

class DailyTaskItem {
  const DailyTaskItem({
    required this.id,
    required this.title,
    required this.reward,
    required this.done,
  });

  final String id;
  final String title;
  final int reward;
  final bool done;

  DailyTaskItem copyWith({bool? done}) => DailyTaskItem(
        id: id,
        title: title,
        reward: reward,
        done: done ?? this.done,
      );
}

class RewardService {
  RewardService._();
  static final RewardService instance = RewardService._();

  static const _starsKey = 'reward_total_stars';
  static const _streakKey = 'reward_streak_days';
  static const _streakDateKey = 'reward_streak_last_date';

  String _fmtDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<({int stars, int streak})> loadSummary() async {
    final prefs = await SharedPreferences.getInstance();
    final stars = prefs.getInt(_starsKey) ?? 0;
    final lastDate = prefs.getString(_streakDateKey);
    int streak = prefs.getInt(_streakKey) ?? 0;
    if (lastDate != null && streak > 0) {
      final today = _fmtDate(DateTime.now());
      final yesterday =
          _fmtDate(DateTime.now().subtract(const Duration(days: 1)));
      if (lastDate != today && lastDate != yesterday) {
        streak = 0;
      }
    }
    return (stars: stars, streak: streak);
  }

  /// 仅在真实完成课程学习或一组练习后调用，记录星星与连续学习天数。
  Future<({int stars, int streak})> recordLearningAction({
    required int starsEarned,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final curStars = prefs.getInt(_starsKey) ?? 0;
    final newStars = (curStars + starsEarned).clamp(0, 999999);
    await prefs.setInt(_starsKey, newStars);

    final today = _fmtDate(DateTime.now());
    final yesterday =
        _fmtDate(DateTime.now().subtract(const Duration(days: 1)));
    final lastDate = prefs.getString(_streakDateKey);
    int streak = prefs.getInt(_streakKey) ?? 0;

    if (lastDate != today) {
      if (lastDate == yesterday && streak > 0) {
        streak += 1;
      } else {
        streak = 1;
      }
      await prefs.setString(_streakDateKey, today);
      await prefs.setInt(_streakKey, streak);
    }
    return (stars: newStars, streak: streak);
  }

  Future<void> addStars(int amount) async {
    if (amount <= 0) return;
    await recordLearningAction(starsEarned: amount);
  }
}
