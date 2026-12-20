import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/services/update_service.dart';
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
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF3B82F6),
        brightness: Brightness.light,
      ),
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

  final GlobalKey<StudyTabState> _studyKey = GlobalKey<StudyTabState>();
  final GlobalKey<PracticeTabState> _practiceKey = GlobalKey<PracticeTabState>();
  final GlobalKey<HistoryTabState> _historyKey = GlobalKey<HistoryTabState>();
  final GlobalKey<ReviewTabState> _reviewKey = GlobalKey<ReviewTabState>();

  @override
  void initState() {
    super.initState();
    // 启动后自动静默检查更新，如有新版本则弹窗提示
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

  void _refreshAll() {
    _studyKey.currentState?.reload();
    _practiceKey.currentState?.reload();
    _historyKey.currentState?.reload();
    _reviewKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['知识学习', '题库练习', '练习历史', '错题本'];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_tabIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: '学习',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note_rounded),
            label: '练习',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: '历史',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: '错题本',
          ),
        ],
      ),
    );
  }
}
