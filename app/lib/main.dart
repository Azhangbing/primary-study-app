import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/services/update_service.dart';
import 'core/theme/app_theme.dart';
import 'features/growth/growth_tab.dart';
import 'features/home/home_tab.dart';
import 'features/practice/practice_tab.dart';
import 'features/study/study_tab.dart';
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

  final GlobalKey<HomeTabState> _homeKey = GlobalKey<HomeTabState>();
  final GlobalKey<StudyTabState> _studyKey = GlobalKey<StudyTabState>();
  final GlobalKey<PracticeTabState> _practiceKey = GlobalKey<PracticeTabState>();
  final GlobalKey<GrowthTabState> _growthKey = GlobalKey<GrowthTabState>();

  @override
  void initState() {
    super.initState();
    // 启动后自动静默检查 Supabase 新版本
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
    _homeKey.currentState?.reload();
    _studyKey.currentState?.reload();
    _practiceKey.currentState?.reload();
    _growthKey.currentState?.reload();
  }

  void _openCourseSubject(String subjectCode) {
    setState(() => _tabIndex = 1);
    _studyKey.currentState?.selectSubject(subjectCode);
  }

  void _openPracticeSpecial(String subjectCode, String topic) {
    setState(() => _tabIndex = 2);
    _practiceKey.currentState?.openSpecial(subjectCode, topic);
  }

  void _openWrongBook() {
    setState(() => _tabIndex = 3);
    _growthKey.currentState?.openMode(1);
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['', '课程', '练习', '成长'];

    return Scaffold(
      appBar: _tabIndex == 0
          ? null
          : AppBar(
              title: Text(titles[_tabIndex]),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => GradePickerSheet.show(
                        context,
                        currentGrade: 4,
                        currentSemester: 'up',
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.indigoSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '四年级上册 ▾',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.indigo,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeTab(
            key: _homeKey,
            onOpenCourseSubject: _openCourseSubject,
            onOpenPracticeSpecial: _openPracticeSpecial,
            onOpenWrongBook: _openWrongBook,
            onDataChanged: _refreshAll,
          ),
          StudyTab(key: _studyKey, onDataChanged: _refreshAll),
          PracticeTab(key: _practiceKey, onDataChanged: _refreshAll),
          GrowthTab(key: _growthKey, onDataChanged: _refreshAll),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFEAE4D8))),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) {
            setState(() => _tabIndex = idx);
            if (idx == 0) _homeKey.currentState?.reload();
            if (idx == 1) _studyKey.currentState?.reload();
            if (idx == 2) _practiceKey.currentState?.reload();
            if (idx == 3) _growthKey.currentState?.reload();
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: AppColors.indigo),
              label: '首页',
            ),
            NavigationDestination(
              icon: Icon(Icons.play_circle_outline_rounded),
              selectedIcon:
                  Icon(Icons.play_circle_rounded, color: AppColors.indigo),
              label: '课程',
            ),
            NavigationDestination(
              icon: Icon(Icons.edit_outlined),
              selectedIcon: Icon(Icons.edit_rounded, color: AppColors.indigo),
              label: '练习',
            ),
            NavigationDestination(
              icon: Icon(Icons.star_border_rounded),
              selectedIcon: Icon(Icons.star_rounded, color: AppColors.indigo),
              label: '成长',
            ),
          ],
        ),
      ),
    );
  }
}
