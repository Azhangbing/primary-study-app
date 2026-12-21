import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/db/local_db.dart';
import 'core/services/update_service.dart';
import 'core/theme/app_theme.dart';
import 'features/learn/learn_tab.dart';
import 'features/practice/practice_tab.dart';
import 'features/profile/profile_tab.dart';
import 'features/wrong_book/wrong_tab.dart';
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
  /// 全局默认学科严格从「语文」开始（语 → 数 → 英）
  String _selectedSubject = 'chinese';
  int _activeWrongCount = 0;

  final GlobalKey<LearnTabState> _learnKey = GlobalKey<LearnTabState>();
  final GlobalKey<PracticeTabState> _practiceKey = GlobalKey<PracticeTabState>();
  final GlobalKey<WrongTabState> _wrongKey = GlobalKey<WrongTabState>();
  final GlobalKey<ProfileTabState> _profileKey = GlobalKey<ProfileTabState>();

  @override
  void initState() {
    super.initState();
    _loadWrongBadge();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoCheckUpdate();
    });
  }

  Future<void> _loadWrongBadge() async {
    final stats = await LocalDb.instance.getStudyStats();
    if (mounted) {
      setState(() {
        _activeWrongCount = (stats['active_wrong'] as int?) ?? 0;
      });
    }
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
    _loadWrongBadge();
    _learnKey.currentState?.reload();
    _practiceKey.currentState?.reload();
    _wrongKey.currentState?.reload();
    _profileKey.currentState?.reload();
  }

  void _onSubjectChanged(String code) {
    if (_selectedSubject != code) {
      setState(() => _selectedSubject = code);
    }
  }

  void _openPracticeForSubject(String code) {
    setState(() {
      _selectedSubject = code;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(_selectedSubject);

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          LearnTab(
            key: _learnKey,
            selectedSubject: _selectedSubject,
            onSubjectChanged: _onSubjectChanged,
            onOpenPracticeForSubject: _openPracticeForSubject,
            onDataChanged: _refreshAll,
          ),
          PracticeTab(
            key: _practiceKey,
            selectedSubject: _selectedSubject,
            onSubjectChanged: _onSubjectChanged,
            onDataChanged: _refreshAll,
          ),
          WrongTab(
            key: _wrongKey,
            onDataChanged: _refreshAll,
          ),
          ProfileTab(
            key: _profileKey,
            onDataChanged: _refreshAll,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          backgroundColor: AppColors.surface,
          indicatorColor: style.softBg,
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) {
            setState(() => _tabIndex = idx);
            _refreshAll();
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded, color: style.primary),
              label: '学习',
            ),
            NavigationDestination(
              icon: const Icon(Icons.track_changes_outlined),
              selectedIcon:
                  Icon(Icons.track_changes_rounded, color: style.primary),
              label: '练习',
            ),
            NavigationDestination(
              icon: _WrongIcon(
                icon: Icons.bookmark_border_rounded,
                count: _activeWrongCount,
              ),
              selectedIcon: _WrongIcon(
                icon: Icons.bookmark_rounded,
                color: style.primary,
                count: _activeWrongCount,
              ),
              label: '错题',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: style.primary),
              label: '我的',
            ),
          ],
        ),
      ),
    );
  }
}

class _WrongIcon extends StatelessWidget {
  const _WrongIcon({
    required this.icon,
    required this.count,
    this.color,
  });

  final IconData icon;
  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) {
      return Icon(icon, color: color);
    }
    return Badge(
      backgroundColor: AppColors.bad,
      label: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
      ),
      child: Icon(icon, color: color),
    );
  }
}
