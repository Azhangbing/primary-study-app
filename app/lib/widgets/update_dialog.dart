import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/services/update_service.dart';
import '../core/theme/app_theme.dart';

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
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _error;
  CancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  String _fmtMb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  List<String> _changelogLines(String raw) {
    return raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.replaceFirst(RegExp(r'^(\d+[.、]\s*|[-•]\s*)'), ''))
        .toList();
  }

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _receivedBytes = 0;
      _totalBytes = 0;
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
        onByteProgress: (received, total) {
          if (mounted) {
            setState(() {
              _receivedBytes = received;
              _totalBytes = total;
            });
          }
        },
      );
      if (mounted) {
        setState(() {
          _downloading = false;
          if (err != null) {
            _error = '拉起安装器失败，请重试';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = '网络波动导致下载中断，请点击重试';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rel = widget.release;
    final lines = _changelogLines(rel.changelog);
    final pct = (_progress * 100).round().clamp(0, 100);
    final totalMbText = _totalBytes > 0
        ? _fmtMb(_totalBytes)
        : (rel.fileSizeMb != null ? rel.fileSizeMb!.toStringAsFixed(1) : '');

    return PopScope(
      canPop: !rel.isForce && !_downloading,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 简洁主流深靛紫渐变头部（不暴露更新源/仓库名称）
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF3C347A), Color(0xFF251F52)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.rocket_launch_rounded,
                        color: AppColors.gold,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rel.isForce ? '发现重要版本' : '发现新版本',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.gold,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'v${rel.versionName}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.goldInk,
                                  ),
                                ),
                              ),
                              if (rel.fileSizeMb != null) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '${rel.fileSizeMb!.toStringAsFixed(1)} MB',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 主体内容
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '更新亮点',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final line in lines)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 5,
                                      margin: const EdgeInsets.only(
                                        top: 7,
                                        right: 9,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: AppColors.indigo,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        line,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          height: 1.48,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    if (_downloading) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Text(
                            '正在下载更新包',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$pct%',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.indigo,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _progress > 0 ? _progress : null,
                          minHeight: 10,
                          backgroundColor: AppColors.surfaceAlt,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.indigo,
                          ),
                        ),
                      ),
                      if (totalMbText.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${_fmtMb(_receivedBytes)} / $totalMbText MB',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.badSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.bad,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: _downloading ? null : _startUpdate,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.indigo,
                          disabledBackgroundColor: AppColors.surfaceAlt,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          _downloading
                              ? '下载中 $pct%'
                              : (_error != null ? '重新下载' : '立即更新'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _downloading
                                ? AppColors.textSecondary
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (!rel.isForce && !_downloading) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text(
                              '稍后再说',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () async {
                              await UpdateService.instance
                                  .skipVersion(rel.versionName);
                              if (context.mounted) Navigator.of(context).pop();
                            },
                            child: const Text(
                              '跳过此版',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
