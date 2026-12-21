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
  static const _taskDateKey = 'reward_task_date';
  static const _doneIdsKey = 'reward_task_done_ids';

  static const List<DailyTaskItem> defaultTasks = [
    DailyTaskItem(id: 'lesson', title: '学完一节核心知识点', reward: 10, done: false),
    DailyTaskItem(id: 'practice', title: '完成 20 道专项练习', reward: 15, done: false),
    DailyTaskItem(id: 'read', title: '朗读课文或单词 5 分钟', reward: 5, done: false),
  ];

  String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<({int stars, List<DailyTaskItem> tasks})> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stars = prefs.getInt(_starsKey) ?? 0;
    final savedDate = prefs.getString(_taskDateKey);
    List<String> doneIds = const [];
    if (savedDate == _today()) {
      doneIds = prefs.getStringList(_doneIdsKey) ?? const [];
    } else {
      await prefs.setString(_taskDateKey, _today());
      await prefs.setStringList(_doneIdsKey, const []);
    }
    return (
      stars: stars,
      tasks: defaultTasks
          .map((t) => t.copyWith(done: doneIds.contains(t.id)))
          .toList(),
    );
  }

  Future<({int stars, List<DailyTaskItem> tasks})> toggleTask(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final cur = await load();
    final target = cur.tasks.firstWhere((t) => t.id == id);
    final newDone = !target.done;
    final updatedDoneIds = cur.tasks
        .where((t) => t.id == id ? newDone : t.done)
        .map((t) => t.id)
        .toList();
    final newStars = (cur.stars + (newDone ? target.reward : -target.reward))
        .clamp(0, 999999);
    await prefs.setString(_taskDateKey, _today());
    await prefs.setStringList(_doneIdsKey, updatedDoneIds);
    await prefs.setInt(_starsKey, newStars);
    return (
      stars: newStars,
      tasks: cur.tasks
          .map((t) => t.copyWith(done: updatedDoneIds.contains(t.id)))
          .toList(),
    );
  }

  Future<void> addStars(int amount) async {
    if (amount <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final cur = prefs.getInt(_starsKey) ?? 0;
    await prefs.setInt(_starsKey, cur + amount);
  }
}
