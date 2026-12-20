import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/config/app_config.dart';
import '../../core/services/supabase_sync_service.dart';
import '../../core/services/update_service.dart';
import '../../widgets/update_dialog.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _versionText = '加载中...';
  bool _checkingUpdate = false;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _versionText = 'v${info.version} (Build ${info.buildNumber})');
    }
  }

  Future<void> _checkUpdate() async {
    setState(() => _checkingUpdate = true);
    final res = await UpdateService.instance.checkForUpdate(ignoreSkipped: true);
    if (!mounted) return;
    setState(() => _checkingUpdate = false);

    if (res.hasUpdate && res.release != null) {
      await UpdateDialog.show(
        context,
        currentVersion: res.currentVersion,
        release: res.release!,
      );
    } else if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('检查更新提示：${res.error}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('当前已是最新版本（v${res.currentVersion}）')),
      );
    }
  }

  Future<void> _syncCloud() async {
    setState(() => _syncing = true);
    final res = await SupabaseSyncService.instance.syncAll();
    if (!mounted) return;
    setState(() => _syncing = false);
    if (res.success) {
      widget.onDataChanged();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置与更新')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('当前版本'),
            subtitle: Text(_versionText),
          ),
          ListTile(
            leading: const Icon(Icons.system_update_rounded),
            title: const Text('检查新版本'),
            subtitle: const Text('自动检测 Supabase 与 GitHub Releases 发布'),
            trailing: _checkingUpdate
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: _checkingUpdate ? null : _checkUpdate,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.cloud_sync_rounded),
            title: const Text('云端双向同步（题库与学习记录）'),
            subtitle: Text(
              AppConfig.hasSupabase
                  ? '已连接 Supabase 云端，支持拉取新题库并备份历史/错题'
                  : '离线模式（打包时注入 SUPABASE_URL 可启用云端同步）',
            ),
            trailing: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: _syncing ? null : _syncCloud,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.code_rounded),
            title: const Text('发布仓库'),
            subtitle: const Text(AppConfig.githubReleasesPage),
            onTap: () => UpdateService.instance.openInBrowser(
              AppConfig.githubReleasesPage,
            ),
          ),
          const ListTile(
            leading: Icon(Icons.menu_book_rounded),
            title: Text('教材版本'),
            subtitle: Text('统编版语文 · 人教版数学 · 人教版PEP英语（2026新版四年级上册）'),
          ),
        ],
      ),
    );
  }
}
