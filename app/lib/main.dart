import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/db/local_db.dart';
import 'core/services/update_service.dart';
import 'core/theme/app_theme.dart';
import 'features/history/history_tab.dart';
import 'features/practice/practice_tab.dart';
import 'features/settings/settings_page.dart';
import 'features/study/study_tab.dart';
import 'features/wrong_book/review_tab.dart';
import 'widgets/update_dialog.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PrimaryStudyApp());
}

class PrimaryStudyApp extends StatelessWidget {
  const PrimaryStudyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  int _activeWrongCount = 0;

  final GlobalKey<StudyTabState> _studyKey = GlobalKey<StudyTabState>();
  final GlobalKey<PracticeTabState> _practiceKey = GlobalKey<PracticeTabState>();
  final GlobalKey<HistoryTabState> _historyKey = GlobalKey<HistoryTabState>();
  final GlobalKey<ReviewTabState> _reviewKey = GlobalKey<ReviewTabState>();

  @override
  void initState() {
    super.initState();
    _refreshBadge();
    // 启动后自动静默检查 Supabase 新版本，如有新版本则弹窗提示
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoCheckUpdate();
    });
  }

  Future<void> _autoCheckUpdate() async {
    final res = await UpdateService.instance.checkForUpdate();
    if (!mounted) return;
    if (res.hasUpdate && res.release != null) {
      await UpdateDialog.show(
        context,
        currentVersion: res.currentVersion,
        release: res.release!,
      );
    }
  }

  Future<void> _refreshBadge() async {
    final stats = await LocalDb.instance.getStudyStats();
    if (mounted) {
      setState(() => _activeWrongCount = (stats['active_wrong'] as int?) ?? 0);
    }
  }

  void _refreshAll() {
    _studyKey.currentState?.reload();
    _practiceKey.currentState?.reload();
    _historyKey.currentState?.reload();
    _reviewKey.currentState?.reload();
    _refreshBadge();
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['知识学习', '题库练习', '练习历史', '错题本'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        actions: [
          IconButton(
            tooltip: '设置与更新',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsPage(onDataChanged: _refreshAll),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          StudyTab(key: _studyKey, onDataChanged: _refreshAll),
          PracticeTab(key: _practiceKey, onDataChanged: _refreshAll),
          HistoryTab(key: _historyKey),
          ReviewTab(key: _reviewKey, onDataChanged: _refreshAll),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() => _tabIndex = idx);
          if (idx == 1) _practiceKey.currentState?.reload();
          if (idx == 2) _historyKey.currentState?.reload();
          if (idx == 3) _reviewKey.currentState?.reload();
          _refreshBadge();
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: '学习',
          ),
          const NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note_rounded),
            label: '练习',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: '历史',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _activeWrongCount > 0,
              label: Text('$_activeWrongCount'),
              child: const Icon(Icons.bookmark_border_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: _activeWrongCount > 0,
              label: Text('$_activeWrongCount'),
              child: const Icon(Icons.bookmark_rounded),
            ),
            label: '错题本',
          ),
        ],
      ),
    );
  }
}
