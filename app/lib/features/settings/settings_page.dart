import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/db/local_db.dart';
import '../../core/services/app_prefs_service.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/update_dialog.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.onDataChanged});
  final VoidCallback onDataChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const Color _hairline = Color(0xFFDDD7C8);
  static const Color _softRule = Color(0xFFE7E2D4);

  String _versionText = '加载中...';
  bool _checkingUpdate = false;
  bool _exporting = false;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    AppPrefsService.instance.ensureLoaded();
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

  Future<void> _exportBackup() async {
    setState(() => _exporting = true);
    try {
      final jsonStr = await LocalDb.instance.exportLearningBackupJson();
      await Clipboard.setData(ClipboardData(text: jsonStr));

      String savedHint = '';
      try {
        final dir = await getApplicationDocumentsDirectory();
        final now = DateTime.now();
        final stamp =
            '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
        final file = File(p.join(dir.path, 'study_backup_$stamp.json'));
        await file.writeAsString(jsonStr);
        savedHint = '\n本地备份文件：${file.path}';
      } catch (_) {}

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            '学习档案已导出',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
          ),
          content: Text(
            '已将完整的练习历史、错题本、课时进度与星星连胜复制到剪贴板。\n\n换机或重装前，可直接粘贴发给微信文件传输助手保存。$savedHint',
            style: const TextStyle(fontSize: 13.5, height: 1.6),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: FilledButton.styleFrom(backgroundColor: AppColors.indigo),
              child: const Text('知道了'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _importBackup() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          '导入学习档案恢复',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '请粘贴此前导出的学习档案 JSON 文本（仅合并个人历史、错题与进度，不影响内置题库）：',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 6,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: '{"backup_version": 1, ...}',
                filled: true,
                fillColor: AppColors.canvas.withValues(alpha: 0.45),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _hairline),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  if (clip?.text != null) {
                    controller.text = clip!.text!;
                  }
                },
                icon: const Icon(Icons.paste_rounded, size: 16),
                label: const Text('从剪贴板粘贴'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.indigo),
            child: const Text('开始恢复'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      controller.dispose();
      return;
    }

    final text = controller.text.trim();
    controller.dispose();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先粘贴备份内容')),
      );
      return;
    }

    setState(() => _importing = true);
    try {
      final res = await LocalDb.instance.importLearningBackupJson(text);
      widget.onDataChanged();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '恢复成功：${res.sessions} 条练习记录、${res.wrongCount} 道错题、${res.lessons} 节课时进度',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('恢复失败：${e.toString().replaceFirst('FormatException: ', '')}')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppColors.textSecondary,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _paperGroup(List<Widget> children) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(color: _hairline, width: 0.9),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 0.7,
                indent: 52,
                color: _softRule,
              ),
            children[i],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('设置与偏好')),
      body: ListenableBuilder(
        listenable: AppPrefsService.instance,
        builder: (context, _) {
          final prefs = AppPrefsService.instance;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _sectionLabel('阅读与朗读体验'),
              _paperGroup([
                SwitchListTile(
                  secondary: const Icon(
                    Icons.format_size_rounded,
                    color: AppColors.indigo,
                  ),
                  title: const Text(
                    '精讲护眼大字模式',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    prefs.largeFont ? '已开启大字（1.15×），保护视力更易读' : '当前标准字号（1.0×）',
                    style: const TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: AppColors.indigo,
                  value: prefs.largeFont,
                  onChanged: prefs.setLargeFont,
                ),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.speed_rounded,
                    color: AppColors.sage,
                  ),
                  title: const Text(
                    '英语慢速清晰朗读',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    prefs.slowEnglish
                        ? '当前慢速（0.75×），更适合听辨单词与短句'
                        : '当前标准语速（1.0×）',
                    style: const TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: AppColors.sage,
                  value: prefs.slowEnglish,
                  onChanged: prefs.setSlowEnglish,
                ),
              ]),

              _sectionLabel('本地学习档案（100% 仅存本机）'),
              _paperGroup([
                ListTile(
                  leading: const Icon(
                    Icons.file_upload_outlined,
                    color: AppColors.indigo,
                  ),
                  title: const Text(
                    '导出学习档案备份',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    '复制练习历史、错题本与课时进度 JSON，换机不丢记录',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: _exporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _exporting ? null : _exportBackup,
                ),
                ListTile(
                  leading: const Icon(
                    Icons.file_download_outlined,
                    color: AppColors.sage,
                  ),
                  title: const Text(
                    '导入学习档案恢复',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    '粘贴此前导出的学习档案 JSON，合并恢复记录',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: _importing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _importing ? null : _importBackup,
                ),
              ]),

              _sectionLabel('版本与教材信息'),
              _paperGroup([
                ListTile(
                  leading: const Icon(
                    Icons.system_update_rounded,
                    color: AppColors.terracotta,
                  ),
                  title: const Text(
                    '检查新版本',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '当前版本 $_versionText',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: _checkingUpdate
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _checkingUpdate ? null : _checkUpdate,
                ),
                const ListTile(
                  leading: Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.textSecondary,
                  ),
                  title: Text(
                    '同步教材与题库',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '2026新版四年级上册 · 统编版语文 / 人教版数学 / 人教版PEP英语（全部精讲与题库已内置本机，离线畅学）',
                    style: TextStyle(fontSize: 12, height: 1.45),
                  ),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }
}
