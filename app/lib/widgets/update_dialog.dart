import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/services/update_service.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.currentVersion,
    required this.release,
  });

  final String currentVersion;
  final ReleaseInfo release;

  static Future<void> show(
    BuildContext context, {
    required String currentVersion,
    required ReleaseInfo release,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !release.isForce,
      builder: (_) => UpdateDialog(
        currentVersion: currentVersion,
        release: release,
      ),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _downloading = false;
  double _progress = 0;
  String? _error;
  CancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });
    _cancelToken = CancelToken();

    try {
      final err = await UpdateService.instance.downloadAndInstallApk(
        widget.release,
        cancelToken: _cancelToken,
        onProgress: (p) {
          if (mounted) {
            setState(() => _progress = p);
          }
        },
      );
      if (mounted) {
        if (err != null) {
          setState(() {
            _downloading = false;
            _error = '拉起安装失败：$err，可点击下方用浏览器下载安装。';
          });
        } else {
          setState(() => _downloading = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = '下载出错：$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rel = widget.release;
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !rel.isForce && !_downloading,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.system_update_rounded, color: cs.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rel.isForce ? '发现重要更新' : '发现新版本',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'v${widget.currentVersion} → v${rel.versionName}',
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _TagChip(
                      label: rel.source == 'supabase' ? '云端通道' : 'GitHub Release',
                      color: cs.secondaryContainer,
                    ),
                    if (rel.fileSizeMb != null)
                      _TagChip(
                        label: '${rel.fileSizeMb!.toStringAsFixed(1)} MB',
                        color: cs.surfaceContainerHighest,
                      ),
                    if (rel.publishedAt != null)
                      _TagChip(
                        label: rel.publishedAt!,
                        color: cs.surfaceContainerHighest,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  '更新内容',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    rel.changelog,
                    style: const TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
                if (_downloading) ...[
                  const SizedBox(height: 16),
                  LinearProgressIndicator(value: _progress > 0 ? _progress : null),
                  const SizedBox(height: 6),
                  Text(
                    '正在下载安装包... ${(_progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 12, color: cs.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (!rel.isForce && !_downloading) ...[
            TextButton(
              onPressed: () async {
                await UpdateService.instance.skipVersion(rel.versionName);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('跳过此版'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('稍后再说'),
            ),
          ],
          if (_error != null)
            TextButton(
              onPressed: () => UpdateService.instance.openInBrowser(
                rel.releasePageUrl ?? rel.apkUrl,
              ),
              child: const Text('浏览器下载'),
            ),
          FilledButton.icon(
            onPressed: _downloading ? null : _startUpdate,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(_downloading ? '下载中...' : '立即更新'),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }
}
